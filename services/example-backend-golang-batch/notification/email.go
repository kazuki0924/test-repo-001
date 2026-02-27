// Package notification provides email and SMS sending capabilities using AWS services.
package notification

import (
	"context"
	"errors"
	"fmt"

	"github.com/aws/aws-sdk-go-v2/aws"
	"github.com/aws/aws-sdk-go-v2/service/ses"
	"github.com/aws/aws-sdk-go-v2/service/ses/types"
)

type (
	// SESEmailSender sends emails using Amazon SES.
	SESEmailSender struct {
		client     *ses.Client
		senderAddr string
	}

	// EmailInput represents the input for sending an email.
	EmailInput struct {
		To      []string
		Subject string
		Body    string
		IsHTML  bool
	}
)

// ErrNoRecipient is returned when no email recipients are provided.
var ErrNoRecipient = errors.New("at least one recipient is required") //nolint:grouper // single var in file

// NewSESEmailSender creates a new SESEmailSender.
func NewSESEmailSender(cfg aws.Config, senderAddr string) *SESEmailSender {
	return &SESEmailSender{
		client:     ses.NewFromConfig(cfg),
		senderAddr: senderAddr,
	}
}

// Send sends an email via Amazon SES.
func (s *SESEmailSender) Send(ctx context.Context, input EmailInput) (string, error) {
	if len(input.To) == 0 {
		return "", ErrNoRecipient
	}

	body := &types.Body{
		Html: nil,
		Text: nil,
	}

	if input.IsHTML {
		body.Html = &types.Content{
			Data:    aws.String(input.Body),
			Charset: aws.String("UTF-8"),
		}
	} else {
		body.Text = &types.Content{
			Data:    aws.String(input.Body),
			Charset: aws.String("UTF-8"),
		}
	}

	result, err := s.client.SendEmail(ctx, &ses.SendEmailInput{ //nolint:exhaustruct // AWS SDK optional fields
		Source: aws.String(s.senderAddr),
		Destination: &types.Destination{ //nolint:exhaustruct // AWS SDK optional fields
			ToAddresses: input.To,
		},
		Message: &types.Message{
			Subject: &types.Content{
				Data:    aws.String(input.Subject),
				Charset: aws.String("UTF-8"),
			},
			Body: body,
		},
	})
	if err != nil {
		return "", fmt.Errorf("failed to send email via SES: %w", err)
	}

	return aws.ToString(result.MessageId), nil
}
