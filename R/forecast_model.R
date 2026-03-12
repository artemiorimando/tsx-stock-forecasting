# ============================================================================
# TSX Stock Price Forecasting with STL Decomposition and ARIMA
#
# Methodology:
#   1. Load monthly stock price data (2005–2016)
#   2. Decompose via STL to extract trend, seasonality, and remainder
#   3. Fit ARIMA model on the stationary remainder component
#   4. Validate model with Box-Ljung test
#   5. Forecast 9 months ahead with 95% confidence intervals
#   6. Visualize actual vs. predicted with publication-quality plots
# ============================================================================

library(forecast)
library(ggplot2)
library(dplyr)
library(reshape)
library(Cairo)


# ---- Configuration --------------------------------------------------------

DATA_FILE    <- here::here("data", "stocks_2009_2016.csv")
OUTPUT_DIR   <- here::here("plots")
TRAIN_END    <- 132   # months 1–132 = Jan 2005 – Dec 2015
FORECAST_H   <- 9     # forecast horizon: 9 months (Jan–Sep 2016)


# ---- Data Loading ---------------------------------------------------------

load_stock_data <- function(filepath) {
  data <- read.csv(filepath, header = TRUE)

  training <- data[1:TRAIN_END, ]
  testing  <- data[(TRAIN_END + 1):(TRAIN_END + FORECAST_H), ]

  ts_full     <- ts(data$Adj.Close, frequency = 12, start = c(2005, 1), end = c(2016, 9))
  ts_training <- ts(training$Adj.Close, frequency = 12, start = c(2005, 1), end = c(2015, 12))
  ts_testing  <- ts(testing$Adj.Close, frequency = 12, start = c(2016, 1), end = c(2016, 9))

  list(
    raw      = data,
    training = training,
    testing  = testing,
    ts_full     = ts_full,
    ts_training = ts_training,
    ts_testing  = ts_testing
  )
}


# ---- STL Decomposition ---------------------------------------------------

decompose_series <- function(ts_data) {
  stl_result <- stl(ts_data, s.window = "periodic")
  remainder  <- as.data.frame(stl_result$time.series[, 3])[1:TRAIN_END, ]

  list(stl = stl_result, remainder = remainder)
}


# ---- Stationarity Check --------------------------------------------------

check_stationarity <- function(remainder) {
  df <- data.frame(
    Time      = seq_along(remainder),
    Month     = rep(1:12, length.out = length(remainder)),
    Remainder = remainder
  )

  ggplot(df, aes(x = as.factor(Month), y = Remainder)) +
    geom_boxplot(fill = "#63b3ed", alpha = 0.7, outlier.colour = "#e14318") +
    labs(
      title = "Stationarity Check: Remainder by Month",
      x     = "Month",
      y     = "Remainder"
    ) +
    theme_minimal(base_size = 14) +
    theme(plot.title = element_text(face = "bold"))
}


# ---- ARIMA Model ----------------------------------------------------------

fit_arima <- function(remainder) {
  model <- auto.arima(remainder, stepwise = FALSE, approximation = FALSE)
  cat("\n--- ARIMA Model Summary ---\n")
  print(summary(model))

  # Box-Ljung test for lack of fit
  # H0: residuals are independently distributed (model fits well)
  ljung_test <- Box.test(model$residuals, lag = 21, type = "Ljung", fitdf = 5)
  cat("\n--- Box-Ljung Test ---\n")
  print(ljung_test)

  model
}


# ---- Forecast -------------------------------------------------------------

generate_forecast <- function(model, stl_result) {
  prediction <- predict(model, n.ahead = FORECAST_H, prediction.interval = TRUE, level = 0.95)
  ahead      <- forecast(model, h = FORECAST_H, level = 0.95)

  # Build datasets for visualization
  actual <- data.frame(
    Time   = round(time(stl_result$time.series[, 3]), 3),
    Actual = as.data.frame(stl_result$time.series)[, 3]
  )

  fitted <- data.frame(
    Time   = round(time(stl_result$time.series[, 3])[1:TRAIN_END], 3),
    Fitted = model$x - model$residuals
  )

  fc <- data.frame(
    Time     = round(time(stl_result$time.series[, 3])[(TRAIN_END + 1):(TRAIN_END + FORECAST_H)], 3),
    Forecast = prediction$pred,
    Lower    = as.data.frame(ahead)[, 2],
    Upper    = as.data.frame(ahead)[, 3]
  )

  # Merge for plotting
  plot_data <- merge(actual, fitted, by = "Time", all = TRUE)
  plot_data <- merge(plot_data, fc, by = "Time", all = TRUE)

  plot_data$Fitted[is.na(plot_data$Fitted)]     <- 0
  plot_data$Forecast[is.na(plot_data$Forecast)]  <- 0
  plot_data$Fitted <- plot_data$Fitted + plot_data$Forecast

  list(plot_data = plot_data, forecast_data = fc)
}


# ---- Visualization -------------------------------------------------------

plot_forecast <- function(plot_data, forecast_data) {
  melted <- melt(plot_data[, c("Time", "Actual", "Fitted")], id = "Time")

  ggplot(melted, aes(x = Time, y = value, colour = variable)) +
    geom_line(linewidth = 1.1) +
    geom_ribbon(
      data = plot_data,
      aes(x = Time, y = Fitted, ymin = Lower, ymax = Upper),
      fill = "#fdce10", alpha = 0.2, inherit.aes = FALSE
    ) +
    geom_vline(
      xintercept = min(forecast_data$Time),
      linetype = "dashed", linewidth = 0.5, colour = "grey40"
    ) +
    annotate(
      "text", x = min(forecast_data$Time) + 0.2, y = Inf,
      label = "Forecast →", vjust = 2, hjust = 0, size = 3.5, colour = "grey40"
    ) +
    scale_x_continuous(breaks = seq(2005, 2016, 1)) +
    scale_y_continuous(breaks = seq(-2000, 2000, 400)) +
    scale_colour_manual(values = c("Actual" = "#e14318", "Fitted" = "#207394")) +
    labs(
      title = "TSX Stock Price Forecast: ARIMA(5,0,0) with STL Decomposition",
      x     = "Year",
      y     = "Seasonally Adjusted Stock Price"
    ) +
    theme_minimal(base_size = 14) +
    theme(
      legend.title    = element_blank(),
      legend.position = "bottom",
      plot.title      = element_text(face = "bold", size = 15),
      axis.title      = element_text(face = "bold"),
      panel.grid.minor = element_blank()
    )
}


# ---- Main Execution -------------------------------------------------------

main <- function() {
  # Load data
  stocks <- load_stock_data(DATA_FILE)

  # Decompose
  decomp <- decompose_series(stocks$ts_full)

  # Stationarity check
  p_stationary <- check_stationarity(decomp$remainder)
  ggsave(file.path(OUTPUT_DIR, "stationarity_check.png"),
         plot = p_stationary, type = "cairo-png", height = 7, width = 10)

  # Fit ARIMA
  arima_model <- fit_arima(decomp$remainder)

  # Forecast
  results <- generate_forecast(arima_model, decomp$stl)

  # Plot
  p_forecast <- plot_forecast(results$plot_data, results$forecast_data)
  ggsave(file.path(OUTPUT_DIR, "stock_price_forecast.png"),
         plot = p_forecast, type = "cairo-png", height = 7, width = 10)

  cat("\nPlots saved to:", OUTPUT_DIR, "\n")
}

# Run
main()
