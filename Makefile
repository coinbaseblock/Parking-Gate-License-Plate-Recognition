# ParkGate LPR — build & release
# All cross-compile targets are CGO_ENABLED=0 by design so they build from any
# host without a C toolchain. If gocv / OpenVINO are wired in later, add a
# dedicated CGO target per platform.

BINARY      := parkgate
PKG         := ./cmd/parkgate
DIST        := dist

VERSION     ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo dev)
COMMIT      ?= $(shell git rev-parse --short HEAD 2>/dev/null || echo none)
BUILD_DATE  ?= $(shell date -u +%Y-%m-%dT%H:%M:%SZ)

LDFLAGS := -s -w \
  -X github.com/coinbaseblock/parkgate-lpr/internal/runtime.Version=$(VERSION) \
  -X github.com/coinbaseblock/parkgate-lpr/internal/runtime.Commit=$(COMMIT) \
  -X github.com/coinbaseblock/parkgate-lpr/internal/runtime.BuildDate=$(BUILD_DATE)

GO_BUILD := CGO_ENABLED=0 go build -trimpath -ldflags '$(LDFLAGS)'

# (os, arch, ext) tuples we ship.
PLATFORMS := \
  linux/amd64 \
  linux/arm64 \
  windows/amd64 \
  windows/arm64 \
  darwin/amd64 \
  darwin/arm64

.PHONY: all
all: build

.PHONY: build
build: ## Build for the host platform into ./bin
	mkdir -p bin
	$(GO_BUILD) -o bin/$(BINARY) $(PKG)

.PHONY: run
run: build
	./bin/$(BINARY) --config config.yaml --dry-run

.PHONY: test
test:
	go test ./...

.PHONY: vet
vet:
	go vet ./...

.PHONY: tidy
tidy:
	go mod tidy

.PHONY: clean
clean:
	rm -rf bin $(DIST)

# ---------------- cross-compile ----------------

.PHONY: dist
dist: clean ## Build all release binaries into ./dist
	@mkdir -p $(DIST)
	@set -e; for p in $(PLATFORMS); do \
	  os=$${p%/*}; arch=$${p#*/}; \
	  ext=""; [ "$$os" = "windows" ] && ext=".exe"; \
	  out="$(DIST)/$(BINARY)-$(VERSION)-$$os-$$arch$$ext"; \
	  echo ">> $$out"; \
	  GOOS=$$os GOARCH=$$arch $(GO_BUILD) -o $$out $(PKG); \
	done
	@cd $(DIST) && sha256sum * > SHA256SUMS
	@ls -lh $(DIST)

.PHONY: dist-linux-amd64 dist-linux-arm64 dist-windows-amd64 dist-windows-arm64 dist-darwin-amd64 dist-darwin-arm64

dist-linux-amd64:
	@mkdir -p $(DIST)
	GOOS=linux  GOARCH=amd64 $(GO_BUILD) -o $(DIST)/$(BINARY)-$(VERSION)-linux-amd64 $(PKG)

dist-linux-arm64:
	@mkdir -p $(DIST)
	GOOS=linux  GOARCH=arm64 $(GO_BUILD) -o $(DIST)/$(BINARY)-$(VERSION)-linux-arm64 $(PKG)

dist-windows-amd64:
	@mkdir -p $(DIST)
	GOOS=windows GOARCH=amd64 $(GO_BUILD) -o $(DIST)/$(BINARY)-$(VERSION)-windows-amd64.exe $(PKG)

dist-windows-arm64:
	@mkdir -p $(DIST)
	GOOS=windows GOARCH=arm64 $(GO_BUILD) -o $(DIST)/$(BINARY)-$(VERSION)-windows-arm64.exe $(PKG)

dist-darwin-amd64:
	@mkdir -p $(DIST)
	GOOS=darwin GOARCH=amd64 $(GO_BUILD) -o $(DIST)/$(BINARY)-$(VERSION)-darwin-amd64 $(PKG)

dist-darwin-arm64:
	@mkdir -p $(DIST)
	GOOS=darwin GOARCH=arm64 $(GO_BUILD) -o $(DIST)/$(BINARY)-$(VERSION)-darwin-arm64 $(PKG)

# ---------------- docker ----------------

DOCKER_IMAGE   ?= parkgate-lpr
DOCKER_TAG     ?= $(VERSION)
DOCKER_PLATFORMS ?= linux/amd64,linux/arm64

.PHONY: docker
docker: ## Build a single-arch image for the host
	docker build \
	  --build-arg VERSION=$(VERSION) \
	  --build-arg COMMIT=$(COMMIT) \
	  --build-arg BUILD_DATE=$(BUILD_DATE) \
	  -t $(DOCKER_IMAGE):$(DOCKER_TAG) .

.PHONY: docker-buildx
docker-buildx: ## Build multi-arch image with buildx (load=local, no push)
	docker buildx build \
	  --platform $(DOCKER_PLATFORMS) \
	  --build-arg VERSION=$(VERSION) \
	  --build-arg COMMIT=$(COMMIT) \
	  --build-arg BUILD_DATE=$(BUILD_DATE) \
	  -t $(DOCKER_IMAGE):$(DOCKER_TAG) \
	  .

.PHONY: docker-push
docker-push: ## Build and push multi-arch image (requires buildx + login)
	docker buildx build \
	  --platform $(DOCKER_PLATFORMS) \
	  --build-arg VERSION=$(VERSION) \
	  --build-arg COMMIT=$(COMMIT) \
	  --build-arg BUILD_DATE=$(BUILD_DATE) \
	  -t $(DOCKER_IMAGE):$(DOCKER_TAG) \
	  --push \
	  .

.PHONY: help
help:
	@grep -E '^[a-zA-Z0-9_-]+:.*?## ' $(MAKEFILE_LIST) | \
	  awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-22s\033[0m %s\n", $$1, $$2}'
