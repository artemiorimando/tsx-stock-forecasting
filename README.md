# TSX Stock Price Forecasting

Time series forecasting of TSX composite stock prices using STL seasonal decomposition and ARIMA modeling in R.

## Methodology

```
Raw Monthly Data ──▶ STL Decomposition ──▶ ARIMA(5,0,0) ──▶ 9-Month Forecast
  (2005–2015)         Trend + Season +       on remainder       with 95% CI
                       Remainder              component
```

### Pipeline

1. **Data Preparation** — Monthly adjusted closing prices (Jan 2005 – Sep 2016) split into training (132 months) and test (9 months) sets

2. **STL Decomposition** — Seasonal-Trend decomposition using Loess extracts three components:
   - **Trend** — long-term direction of the series
   - **Seasonal** — repeating monthly patterns
   - **Remainder** — residual signal after removing trend and seasonality

3. **Stationarity Validation** — Box plots of the remainder by month confirm the stationary property required for ARIMA modeling

4. **ARIMA Fitting** — `auto.arima()` performs exhaustive search (no stepwise approximation) and selects ARIMA(5,0,0) as the optimal model

5. **Model Diagnostics** — Box-Ljung test on residuals validates that the model adequately captures the autocorrelation structure

6. **Forecasting** — 9-month ahead predictions with 95% confidence intervals, overlaid against actual values

## Key Results

| Metric | Value |
|--------|-------|
| Model Selected | ARIMA(5,0,0) |
| Validation | Box-Ljung test (lag=21) |
| Forecast Horizon | 9 months (Jan–Sep 2016) |
| Confidence Level | 95% |

## Tech Stack

| Tool | Purpose |
|------|---------|
| R | Statistical computing |
| `forecast` | ARIMA modeling and forecasting |
| `ggplot2` | Publication-quality visualizations |
| `dplyr` | Data manipulation |
| `reshape` | Data restructuring for plotting |
| `Cairo` | Enhanced PNG rendering |

## Prerequisites

```r
install.packages(c("forecast", "ggplot2", "dplyr", "reshape", "Cairo", "here"))
```

## Setup

1. Clone the repository
2. Place your stock data CSV in `data/` with columns including `Adj.Close`
3. Run the analysis:

```r
source("R/forecast_model.R")
```

Output plots are saved to `plots/`.

## Project Structure

```
tsx-stock-forecasting/
├── R/
│   └── forecast_model.R    # Main analysis script
├── data/
│   └── .gitkeep            # Add your CSV here
├── plots/
│   └── .gitkeep            # Generated plots
├── .gitignore
└── README.md
```

## References

- Hyndman, R.J., & Athanasopoulos, G. (2021). *Forecasting: Principles and Practice*, 3rd ed.
- Cleveland, R.B. et al. (1990). STL: A Seasonal-Trend Decomposition Procedure Based on Loess.

## License

MIT
