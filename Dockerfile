# syntax=docker/dockerfile:1.7
#
# Multi-stage, multi-arch (linux/amd64, linux/arm64) build for parkgate-lpr.
# Use with `docker buildx build --platform linux/amd64,linux/arm64 ...`.

ARG GO_VERSION=1.23

# ---------- builder ----------
FROM --platform=$BUILDPLATFORM golang:${GO_VERSION}-alpine AS builder

ARG TARGETOS
ARG TARGETARCH
ARG VERSION=dev
ARG COMMIT=none
ARG BUILD_DATE=unknown

WORKDIR /src

# Cache modules independently of source.
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    go mod download

COPY . .

ENV CGO_ENABLED=0
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    GOOS=${TARGETOS} GOARCH=${TARGETARCH} \
    go build \
      -trimpath \
      -ldflags "-s -w \
        -X github.com/coinbaseblock/parkgate-lpr/internal/runtime.Version=${VERSION} \
        -X github.com/coinbaseblock/parkgate-lpr/internal/runtime.Commit=${COMMIT} \
        -X github.com/coinbaseblock/parkgate-lpr/internal/runtime.BuildDate=${BUILD_DATE}" \
      -o /out/parkgate \
      ./cmd/parkgate

# ---------- runtime ----------
FROM alpine:3.20 AS runtime

RUN apk add --no-cache ca-certificates tzdata && \
    addgroup -S parkgate && adduser -S -G parkgate parkgate && \
    mkdir -p /app /data /app/logs/snapshots /app/models && \
    chown -R parkgate:parkgate /app /data

WORKDIR /app
COPY --from=builder /out/parkgate /usr/local/bin/parkgate
COPY config.example.yaml /app/config.example.yaml

USER parkgate
ENV TZ=Asia/Bangkok

VOLUME ["/data", "/app/logs", "/app/models"]

ENTRYPOINT ["/usr/local/bin/parkgate"]
CMD ["--config", "/app/config.yaml"]
