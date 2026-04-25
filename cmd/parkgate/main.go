package main

import (
	"context"
	"flag"
	"fmt"
	"os"
	"os/signal"
	"runtime"
	"syscall"

	"go.uber.org/zap"

	"github.com/joho/godotenv"

	rt "github.com/coinbaseblock/parkgate-lpr/internal/runtime"
)

func main() {
	var (
		configPath  = flag.String("config", "config.yaml", "path to config.yaml")
		envPath     = flag.String("env", ".env", "path to .env file (optional)")
		dryRun      = flag.Bool("dry-run", false, "do not actually open gates")
		showVersion = flag.Bool("version", false, "print version and exit")
	)
	flag.Parse()

	if *showVersion {
		fmt.Printf("parkgate-lpr %s (commit %s, built %s, %s/%s)\n",
			rt.Version, rt.Commit, rt.BuildDate, runtime.GOOS, runtime.GOARCH)
		return
	}

	// Load .env if present (silently ignore missing file).
	_ = godotenv.Load(*envPath)

	logger, err := zap.NewProduction()
	if err != nil {
		fmt.Fprintln(os.Stderr, "logger init failed:", err)
		os.Exit(1)
	}
	defer func() { _ = logger.Sync() }()

	cfg, err := rt.LoadConfig(*configPath)
	if err != nil {
		logger.Fatal("load config", zap.String("path", *configPath), zap.Error(err))
	}

	if *dryRun {
		cfg.Decision.DryRun = true
	}

	logger.Info("parkgate-lpr starting",
		zap.String("version", rt.Version),
		zap.String("commit", rt.Commit),
		zap.String("platform", fmt.Sprintf("%s/%s", runtime.GOOS, runtime.GOARCH)),
		zap.Bool("dry_run", cfg.Decision.DryRun),
		zap.String("db", cfg.Database.Path),
		zap.Strings("preferred_devices", cfg.Runtime.PreferredDevices),
	)

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	if err := run(ctx, logger, cfg); err != nil {
		logger.Fatal("runtime error", zap.Error(err))
	}
	logger.Info("parkgate-lpr stopped")
}

func run(ctx context.Context, logger *zap.Logger, cfg *rt.Config) error {
	logger.Info("entry gate configured",
		zap.String("rtsp_set", maskRTSP(cfg.Camera.Entry.RTSP)),
		zap.String("relay", cfg.Gate.Entry.RelayURL),
	)
	logger.Info("exit gate configured",
		zap.String("rtsp_set", maskRTSP(cfg.Camera.Exit.RTSP)),
		zap.String("relay", cfg.Gate.Exit.RelayURL),
	)

	// Vision/RTSP/relay wiring lands in Phase 1-4. For now block on signal so
	// the binary is a usable scaffold runnable in Docker and CI.
	<-ctx.Done()
	return nil
}

// maskRTSP returns "set" or "unset" without ever leaking credentials to logs.
func maskRTSP(url string) string {
	if url == "" {
		return "unset"
	}
	return "set"
}
