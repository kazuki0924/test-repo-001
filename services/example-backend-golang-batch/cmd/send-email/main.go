// Package main provides a CLI tool for sending emails via Amazon SES.
package main

import (
	"context"
	"log"
	"os"

	"github.com/aws/aws-sdk-go-v2/config"
	"github.com/project-a/example-backend-golang-batch/notification"
)

func main() {
	sender := os.Getenv("SES_SENDER")
	recipient := os.Getenv("SES_RECIPIENT")

	if sender == "" || recipient == "" {
		log.Fatal("SES_SENDER and SES_RECIPIENT environment variables are required")
	}

	ctx := context.Background()

	cfg, err := config.LoadDefaultConfig(ctx)
	if err != nil {
		log.Fatalf("Failed to load AWS config: %v", err)
	}

	emailSender := notification.NewSESEmailSender(cfg, sender)

	msgID, sendErr := emailSender.Send(ctx, notification.EmailInput{
		To:      []string{recipient},
		Subject: "hoge",
		Body:    "hoge",
		IsHTML:  false,
	})
	if sendErr != nil {
		log.Fatalf("Failed to send email: %v", sendErr)
	}

	log.Printf("Email sent successfully. MessageId: %s", msgID)
}
