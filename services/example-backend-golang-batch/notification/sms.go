package notification

import (
	"context"
	"errors"
	"fmt"

	"github.com/aws/aws-sdk-go-v2/aws"
	"github.com/aws/aws-sdk-go-v2/service/sns"
	snstypes "github.com/aws/aws-sdk-go-v2/service/sns/types"
)

type (
	// SNSSMSSender sends SMS messages using Amazon SNS.
	SNSSMSSender struct {
		client *sns.Client
	}

	// SMSInput represents the input for sending an SMS message.
	SMSInput struct {
		PhoneNumber string
		Message     string
		SenderID    string
	}
)

const (
	snsDataTypeString = "String" //nolint:usestdlibvars // AWS SNS data type, not Go constant kind
)

var (
	// ErrNoPhoneNumber is returned when no phone number is provided.
	ErrNoPhoneNumber = errors.New("phone number is required")

	// ErrNoMessage is returned when no message is provided.
	ErrNoMessage = errors.New("message is required")
)

// NewSNSSMSSender creates a new SNSSMSSender.
func NewSNSSMSSender(cfg aws.Config) *SNSSMSSender {
	return &SNSSMSSender{
		client: sns.NewFromConfig(cfg),
	}
}

// Send sends an SMS message via Amazon SNS.
func (s *SNSSMSSender) Send(ctx context.Context, input SMSInput) (string, error) {
	if input.PhoneNumber == "" {
		return "", ErrNoPhoneNumber
	}

	if input.Message == "" {
		return "", ErrNoMessage
	}

	publishInput := &sns.PublishInput{ //nolint:exhaustruct // AWS SDK optional fields
		PhoneNumber: aws.String(input.PhoneNumber),
		Message:     aws.String(input.Message),
		MessageAttributes: map[string]snstypes.MessageAttributeValue{
			"AWS.SNS.SMS.SMSType": {
				DataType:    aws.String(snsDataTypeString),
				StringValue: aws.String("Transactional"),
				BinaryValue: nil,
			},
		},
	}

	if input.SenderID != "" {
		publishInput.MessageAttributes["AWS.SNS.SMS.SenderID"] = snstypes.MessageAttributeValue{
			DataType:    aws.String(snsDataTypeString),
			StringValue: aws.String(input.SenderID),
			BinaryValue: nil,
		}
	}

	result, err := s.client.Publish(ctx, publishInput)
	if err != nil {
		return "", fmt.Errorf("failed to send SMS via SNS: %w", err)
	}

	return aws.ToString(result.MessageId), nil
}
