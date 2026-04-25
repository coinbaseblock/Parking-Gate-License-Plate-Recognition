package pricing

import "testing"

func TestCalculate(t *testing.T) {
	e := Engine{GraceMinutes: 10, HourlyRate: 40, MaxDailyCharge: 200}

	cases := []struct {
		name     string
		vehicle  string
		minutes  int
		expected float64
	}{
		{"employee free", VehicleEmployee, 600, 0},
		{"resident free", VehicleResident, 600, 0},
		{"customer grace", VehicleCustomer, 10, 0},
		{"customer 1h", VehicleCustomer, 60, 40},
		{"customer 2.5h", VehicleCustomer, 150, 100},
		{"customer cap", VehicleCustomer, 24 * 60, 200},
		{"unknown free", "OTHER", 600, 0},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got := e.Calculate(tc.vehicle, tc.minutes)
			if got != tc.expected {
				t.Fatalf("got %.2f want %.2f", got, tc.expected)
			}
		})
	}
}
