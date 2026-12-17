FROM golang:1.26-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -ldflags="-s -w" -o ziswaf-api ./cmd/api

FROM alpine:3.24
RUN apk add --no-cache ca-certificates tzdata
ENV TZ=Asia/Jakarta
WORKDIR /app
COPY --from=builder /app/ziswaf-api .
RUN mkdir -p /app/uploads
EXPOSE 3000
CMD ["./ziswaf-api"]