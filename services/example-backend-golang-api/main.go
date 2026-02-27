// Package main implements the example backend Go API server.
package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	_ "github.com/lib/pq"
)

// healthResponse represents the JSON response for the health endpoint.
type (
	healthResponse struct {
		Status string   `json:"status"`
		API    string   `json:"api"`
		DB     string   `json:"db"`
		DBData []string `json:"db_data,omitempty"`
	}
)

const (
	dbQueryTimeoutSeconds  = 5
	dbMaxOpenConns         = 10
	dbMaxIdleConns         = 5
	dbConnMaxLifetimeMin   = 5
	dbPingTimeoutSeconds   = 30
	serverAddr             = ":8080"
	shutdownTimeoutSeconds = 5
	defaultDBPort          = "5432"
)

func corsMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Access-Control-Allow-Origin", "*")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type, Authorization")

		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}

		next.ServeHTTP(w, r)
	})
}

func queryDBData(ctx context.Context, database *sql.DB) ([]string, error) {
	rows, err := database.QueryContext(ctx, "SELECT name FROM hoge")
	if err != nil {
		return nil, fmt.Errorf("query failed: %w", err)
	}
	defer rows.Close()

	var data []string

	for rows.Next() {
		var name string

		scanErr := rows.Scan(&name)
		if scanErr != nil {
			return nil, fmt.Errorf("scan failed: %w", scanErr)
		}

		data = append(data, name)
	}

	rowsErr := rows.Err()
	if rowsErr != nil {
		return nil, fmt.Errorf("rows iteration failed: %w", rowsErr)
	}

	return data, nil
}

func writeJSON(w http.ResponseWriter, resp healthResponse) {
	encodeErr := json.NewEncoder(w).Encode(resp)
	if encodeErr != nil {
		http.Error(w, "failed to encode response", http.StatusInternalServerError)
	}
}

func makeHealthHandler(database *sql.DB) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")

		resp := healthResponse{
			Status: "healthy",
			API:    "healthy",
			DB:     "",
			DBData: nil,
		}

		if database == nil {
			resp.DB = "not healthy"
			writeJSON(w, resp)

			return
		}

		ctx, cancel := context.WithTimeout(r.Context(), dbQueryTimeoutSeconds*time.Second)
		defer cancel()

		data, err := queryDBData(ctx, database)
		if err != nil {
			resp.DB = fmt.Sprintf("not healthy: %v", err)
			writeJSON(w, resp)

			return
		}

		resp.DB = "healthy"
		resp.DBData = data
		writeJSON(w, resp)
	}
}

func initDB() *sql.DB {
	dbHost := os.Getenv("DB_HOST")

	if dbHost == "" {
		log.Println("DB_HOST not set, running without database")

		return nil
	}

	dbPort := os.Getenv("DB_PORT")
	dbName := os.Getenv("DB_NAME")
	dbUser := os.Getenv("DB_USER")
	dbPassword := os.Getenv("DB_PASSWORD")

	if dbPort == "" {
		dbPort = defaultDBPort
	}

	dsn := fmt.Sprintf("host=%s port=%s user=%s password=%s dbname=%s sslmode=require",
		dbHost, dbPort, dbUser, dbPassword, dbName)

	database, openErr := sql.Open("postgres", dsn)
	if openErr != nil {
		log.Printf("Warning: failed to open database connection: %v", openErr)

		return nil
	}

	database.SetMaxOpenConns(dbMaxOpenConns)
	database.SetMaxIdleConns(dbMaxIdleConns)
	database.SetConnMaxLifetime(dbConnMaxLifetimeMin * time.Minute)

	ctx, cancel := context.WithTimeout(context.Background(), dbPingTimeoutSeconds*time.Second)
	defer cancel()

	pingErr := database.PingContext(ctx)
	if pingErr != nil {
		log.Printf("Warning: initial database ping failed: %v", pingErr)
	} else {
		log.Println("Database connection established")
	}

	return database
}

func closeDB(database *sql.DB) {
	if database != nil {
		database.Close()
	}
}

func main() {
	database := initDB()

	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/health", makeHealthHandler(database))

	server := &http.Server{
		Addr:    serverAddr,
		Handler: corsMiddleware(mux),
	}

	errCh := make(chan error, 1)
	quit := make(chan os.Signal, 1)

	signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)

	go func() {
		log.Println("Server starting on " + serverAddr)

		listenErr := server.ListenAndServe()
		if listenErr != nil && !errors.Is(listenErr, http.ErrServerClosed) {
			errCh <- listenErr
		}
	}()

	select {
	case listenErr := <-errCh:
		closeDB(database)
		log.Fatalf("Server failed: %v", listenErr)
	case <-quit:
	}

	log.Println("Shutting down server...")

	shutdownCtx, shutdownCancel := context.WithTimeout(context.Background(), shutdownTimeoutSeconds*time.Second)

	shutdownErr := server.Shutdown(shutdownCtx)

	shutdownCancel()

	if shutdownErr != nil {
		closeDB(database)
		log.Fatalf("Server forced to shutdown: %v", shutdownErr)
	}

	closeDB(database)
	log.Println("Server stopped")
}
