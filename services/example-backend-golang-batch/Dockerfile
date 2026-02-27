FROM golang:1.22-alpine AS builder

WORKDIR /app

COPY go.mod go.sum ./
RUN go mod download

COPY . .

RUN CGO_ENABLED=0 go build -o send-email ./cmd/send-email
RUN CGO_ENABLED=0 go build -o send-sms ./cmd/send-sms

FROM alpine:latest

WORKDIR /app

COPY --from=builder /app/send-email .
COPY --from=builder /app/send-sms .
