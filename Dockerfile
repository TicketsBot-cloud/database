# Build container
FROM golang:1.26-alpine AS builder

# Build against go.mod only; go.work points at sibling checkouts that are not in the build context.
ENV GOWORK=off CGO_ENABLED=0

WORKDIR /src

COPY go.mod go.sum ./
RUN go mod download && go mod verify

COPY . .
RUN go build -trimpath -o /migrate ./cmd/migrate

# Prod container
FROM gcr.io/distroless/static-debian12:nonroot

COPY --from=builder /migrate /migrate

USER nonroot:nonroot

ENTRYPOINT ["/migrate"]
