package pricing

const (
	VehicleCustomer = "CUSTOMER"
	VehicleEmployee = "EMPLOYEE"
	VehicleResident = "RESIDENT"
)

// Calculate returns the parking fee for the given vehicle type and duration.
type Engine struct {
	GraceMinutes   int
	HourlyRate     float64
	MaxDailyCharge float64
}

func (e Engine) Calculate(vehicleType string, durationMinutes int) float64 {
	switch vehicleType {
	case VehicleEmployee, VehicleResident:
		return 0
	case VehicleCustomer:
		if durationMinutes <= e.GraceMinutes {
			return 0
		}
		hours := float64(durationMinutes) / 60.0
		charge := hours * e.HourlyRate
		if e.MaxDailyCharge > 0 && charge > e.MaxDailyCharge {
			charge = e.MaxDailyCharge
		}
		return charge
	default:
		return 0
	}
}
