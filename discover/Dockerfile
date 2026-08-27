# Stage 1: Build
FROM golang:1.27.0-alpine@sha256:4c9fe60190a2a3350ddc51de80d0224b8a6698d12bdfc999fee45ea9d6c46dbc AS builder

RUN apk add --no-cache git ca-certificates

WORKDIR /app

COPY shared/go.mod shared/go.sum ./shared/
COPY discover/go.mod discover/go.sum ./discover/

# Download dependencies
RUN cd discover && GOWORK=off go mod download

# Copy source (only what discover needs)
COPY shared/ ./shared/
COPY discover/ ./discover/

# Build
RUN cd discover && GOWORK=off CGO_ENABLED=0 GOOS=linux go build -o /discover ./cmd/

# Stage 2: Runtime
FROM gcr.io/distroless/static-debian12:nonroot@sha256:afa5c872c891853ca7fcf1f12c3edb23f7eeef36189728842dd51042ff57f7ab

COPY --from=builder /discover /discover

USER nonroot:nonroot

ENTRYPOINT ["/discover"]
