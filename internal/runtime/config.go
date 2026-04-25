package runtime

import (
	"fmt"
	"os"
	"regexp"

	"gopkg.in/yaml.v3"
)

type Config struct {
	Camera   CameraConfig   `yaml:"camera"`
	Vision   VisionConfig   `yaml:"vision"`
	Decision DecisionConfig `yaml:"decision"`
	Pricing  PricingConfig  `yaml:"pricing"`
	Gate     GateConfig     `yaml:"gate"`
	Runtime  RuntimeConfig  `yaml:"runtime"`
	Database DatabaseConfig `yaml:"database"`
	Logging  LoggingConfig  `yaml:"logging"`
}

type CameraConfig struct {
	Entry                    CameraStream `yaml:"entry"`
	Exit                     CameraStream `yaml:"exit"`
	ReconnectIntervalSeconds int          `yaml:"reconnect_interval_seconds"`
	ReconnectTimeoutSeconds  int          `yaml:"reconnect_timeout_seconds"`
	FrameDropStrategy        string       `yaml:"frame_drop_strategy"`
}

type CameraStream struct {
	RTSP   string `yaml:"rtsp"`
	Width  int    `yaml:"width"`
	Height int    `yaml:"height"`
	AIFPS  int    `yaml:"ai_fps"`
}

type VisionConfig struct {
	Detector DetectorConfig `yaml:"detector"`
	OCR      OCRConfig      `yaml:"ocr"`
	ROI      ROIConfig      `yaml:"roi"`
}

type DetectorConfig struct {
	ModelPath           string  `yaml:"model_path"`
	ConfidenceThreshold float64 `yaml:"confidence_threshold"`
	IOUThreshold        float64 `yaml:"iou_threshold"`
}

type OCRConfig struct {
	ModelPath           string  `yaml:"model_path"`
	ConfidenceThreshold float64 `yaml:"confidence_threshold"`
	SupportedChars      string  `yaml:"supported_chars"`
}

type ROIConfig struct {
	Enabled bool `yaml:"enabled"`
	X       int  `yaml:"x"`
	Y       int  `yaml:"y"`
	Width   int  `yaml:"width"`
	Height  int  `yaml:"height"`
}

type DecisionConfig struct {
	MinVotes             int     `yaml:"min_votes"`
	VoteWindowMS         int     `yaml:"vote_window_ms"`
	MinAverageConfidence float64 `yaml:"min_average_confidence"`
	CooldownSeconds      int     `yaml:"cooldown_seconds"`
	DryRun               bool    `yaml:"dry_run"`
}

type PricingConfig struct {
	FreeGracePeriodMinutes int     `yaml:"free_grace_period_minutes"`
	Currency               string  `yaml:"currency"`
	HourlyRate             float64 `yaml:"hourly_rate"`
	MaxDailyCharge         float64 `yaml:"max_daily_charge"`
}

type GateConfig struct {
	Entry GateEndpoint `yaml:"entry"`
	Exit  GateEndpoint `yaml:"exit"`
}

type GateEndpoint struct {
	RelayURL    string `yaml:"relay_url"`
	RelayHoldMS int    `yaml:"relay_hold_ms"`
}

type RuntimeConfig struct {
	PreferredDevices []string `yaml:"preferred_devices"`
	AllowFallback    bool     `yaml:"allow_fallback"`
}

type DatabaseConfig struct {
	Path string `yaml:"path"`
}

type LoggingConfig struct {
	Level       string `yaml:"level"`
	SnapshotDir string `yaml:"snapshot_dir"`
	LogFile     string `yaml:"log_file"`
}

var envRefRe = regexp.MustCompile(`\$\{([A-Z0-9_]+)\}`)

// LoadConfig reads a YAML config file and expands ${ENV} references.
func LoadConfig(path string) (*Config, error) {
	raw, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("read config: %w", err)
	}

	expanded := envRefRe.ReplaceAllStringFunc(string(raw), func(match string) string {
		key := envRefRe.FindStringSubmatch(match)[1]
		return os.Getenv(key)
	})

	var cfg Config
	if err := yaml.Unmarshal([]byte(expanded), &cfg); err != nil {
		return nil, fmt.Errorf("parse config: %w", err)
	}
	return &cfg, nil
}
