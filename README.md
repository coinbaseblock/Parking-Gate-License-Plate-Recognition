# Parking-Gate-License-Plate-Recognition (ParkGate LPR)

ระบบควบคุมประตูจอดรถอัตโนมัติด้วย AI (Go + OpenVINO + RTSP + SQLite)

This repository currently contains the **build skeleton** — a runnable Go entry
point, the configuration loader, the pricing engine, plus complete
**Docker** and **multi-platform binary** build infrastructure. The vision
pipeline (gocv + OpenVINO) lands in Phase 2; until then the binary boots,
loads config, and idles on a signal so the build matrix can be exercised
end-to-end.

---

## Build matrix

| OS      | Architectures | Output                                             |
| ------- | ------------- | -------------------------------------------------- |
| linux   | amd64, arm64  | `dist/parkgate-<ver>-linux-<arch>`                 |
| windows | amd64, arm64  | `dist/parkgate-<ver>-windows-<arch>.exe`           |
| darwin  | amd64, arm64  | `dist/parkgate-<ver>-darwin-<arch>` (bonus)        |
| docker  | amd64, arm64  | OCI image via `docker buildx`                       |

All targets build with `CGO_ENABLED=0`, so any host can produce every binary
with no C toolchain. When gocv/OpenVINO are wired up later, add a CGO target
per platform — the rest of the pipeline does not need to change.

---

## Quick start (local Go)

```bash
# 1. Configure
cp .env.example .env                    # edit with real RTSP credentials
cp config.example.yaml config.yaml      # tweak pricing / gates / models

# 2. Build for the host
make build

# 3. Run (dry-run = never opens the relay)
./bin/parkgate --config config.yaml --dry-run
```

Print version info (the `Version`, `Commit`, `BuildDate` are injected via
`-ldflags`):

```bash
./bin/parkgate --version
```

---

## Build all release binaries

```bash
make dist
# -> dist/parkgate-<ver>-linux-amd64
#    dist/parkgate-<ver>-linux-arm64
#    dist/parkgate-<ver>-windows-amd64.exe
#    dist/parkgate-<ver>-windows-arm64.exe
#    dist/parkgate-<ver>-darwin-amd64
#    dist/parkgate-<ver>-darwin-arm64
#    dist/SHA256SUMS
```

Single-target shortcuts: `make dist-linux-arm64`, `make dist-windows-amd64`, etc.

Override version/commit metadata explicitly:

```bash
make dist VERSION=v0.1.0 COMMIT=$(git rev-parse --short HEAD)
```

---

## Docker

### Single-arch (host)

```bash
make docker                # tags parkgate-lpr:<version>
docker run --rm parkgate-lpr:<version> --version
```

### Multi-arch (linux/amd64 + linux/arm64)

Requires Docker Buildx and (for cross-arch on a single host) QEMU.

```bash
docker buildx create --use --name parkgate-builder        # one-time
make docker-buildx                                         # build, no push
make docker-push DOCKER_IMAGE=ghcr.io/yourorg/parkgate-lpr DOCKER_TAG=v0.1.0
```

### Run with docker-compose

```bash
cp .env.example .env
cp config.example.yaml config.yaml
mkdir -p data logs models
docker compose up -d
docker compose logs -f
```

The compose file mounts:

- `./config.yaml` -> `/app/config.yaml` (read-only)
- `./data`        -> `/data` (SQLite database)
- `./logs`        -> `/app/logs` (snapshots + logs)
- `./models`      -> `/app/models` (read-only model files)

It uses `network_mode: host` so the container can reach LAN cameras and
relay endpoints with zero NAT. Switch to bridge networking if you prefer.

---

## CI / Release

Two GitHub Actions workflows:

- `.github/workflows/ci.yml` — runs `go vet` + `go test -race` on every push/PR.
- `.github/workflows/release.yml` — on a `v*` tag, builds the full binary
  matrix, attaches everything to a GitHub Release with SHA256 sidecars, and
  pushes a multi-arch Docker image to `ghcr.io/<owner>/<repo>`.

Cut a release:

```bash
git tag v0.1.0
git push origin v0.1.0
```

---

## Repository layout

```
.
├── cmd/parkgate/           # entrypoint (main.go)
├── internal/
│   ├── runtime/            # config loader + version vars
│   └── pricing/            # parking fee engine (+ tests)
├── Dockerfile              # multi-stage, multi-arch
├── docker-compose.yml
├── Makefile                # build, dist, docker, docker-buildx, docker-push
├── .github/workflows/      # ci.yml, release.yml
├── config.example.yaml
├── .env.example
└── schema.sql              # SQLite bootstrap
```

---

## Roadmap

The full project plan (RTSP grabber, OpenVINO detector, Thai OCR, voting,
gate relay, dashboard) is tracked separately. This commit covers Phase 0
infrastructure: scaffold + Docker + cross-compile + CI.

## License

MIT.
