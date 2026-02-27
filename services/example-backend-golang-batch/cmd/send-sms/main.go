// Package main provides a CLI tool for sending SMS messages via Amazon SNS.
package main

import (
	"context"
	"log"
	"os"

	"github.com/aws/aws-sdk-go-v2/config"
	"github.com/project-a/example-backend-golang-batch/notification"
)

func main() {
	phoneNumber := os.Getenv("SNS_PHONE_NUMBER")

	if phoneNumber == "" {
		log.Fatal("SNS_PHONE_NUMBER environment variable is required (E.164 format, e.g. +81XXXXXXXXXX)")
	}

	ctx := context.Background()

	cfg, err := config.LoadDefaultConfig(ctx)
	if err != nil {
		log.Fatalf("Failed to load AWS config: %v", err)
	}

	smsSender := notification.NewSNSSMSSender(cfg)

	msgID, sendErr := smsSender.Send(ctx, notification.SMSInput{
		PhoneNumber: phoneNumber,
		Message:     "hoge",
		SenderID:    "",
	})
	if sendErr != nil {
		log.Fatalf("Failed to send SMS: %v", sendErr)
	}

	log.Printf("SMS sent successfully. MessageId: %s", msgID)
}
