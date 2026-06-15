# ERA5 China Seas SST Analysis

This project analyzes the spatiotemporal variability of sea surface temperature over the China Seas based on ERA5 reanalysis data from 1996 to 2025.

## Study Area

- Longitude: 105°E-130°E
- Latitude: 0°N-45°N

## Dataset

- Dataset: ERA5 reanalysis data
- Variable: Sea surface temperature
- Time range: 1996-2025
- Temporal resolution: daily 00:00 UTC
- Spatial resolution: 0.25° × 0.25°
- Unit: Kelvin, converted to Celsius in MATLAB

The original NetCDF file is not included in this repository due to its large file size.

## Methods

The MATLAB workflow includes:

1. Reading ERA5 SST data from NetCDF files
2. Converting SST from Kelvin to Celsius
3. Calculating multi-year mean SST
4. Calculating seasonal mean SST
5. Calculating monthly SST anomalies
6. Calculating regional annual mean SST
7. Estimating linear SST trends
8. Plotting spatial trend maps

## Main Results

### Multi-year Mean SST

![Mean SST](figures/Fig01_mean_sst_1996_2025.png)

### Seasonal SST

![Seasonal SST](figures/Fig02_seasonal_sst_1996_2025.png)

### Monthly SST Anomaly

![Monthly SST Anomaly](figures/Fig03_monthly_sst_anomaly_1996_2025.png)

### Annual Mean SST Trend

![Annual SST Trend](figures/Fig04_annual_sst_trend_1996_2025.png)

### Spatial SST Trend

![Spatial SST Trend](figures/Fig05_spatial_sst_trend_1996_2025.png)

## How to Run

1. Download ERA5 SST data from the Copernicus Climate Data Store.
2. Place the NetCDF file on your local computer.
3. Open MATLAB.
4. Modify the file path in the script:

```matlab
ncfile = 'your_path/era5_1996_2025_sst.nc';