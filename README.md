# Cryptocurrency Quant Trading Signal Research in EMA and MACD

This repository presents a quant trading project centered on **signal research** in cryptocurrency markets. It studies **EMA** and **MACD** crossover signals, evaluates performance on daily and hourly data, and provides a complete pipeline from data collection to backtesting analysis.

## Contents

- `data_fetch.ipynb` — Python notebook to download OHLCV data from Binance via CCXT.
- `crypto_daily.csv` — Daily OHLCV data (BTCUSDT, ETHUSDT).
- `crypto_hourly.csv` — Hourly OHLCV data (BTCUSDT, ETHUSDT).
- `Computational Project(modified).q` — q script with indicator, signal, and backtest logic.
- `Computational Project(modified).md` — q code and example outputs.
- `report.md` / `report_cn.md` — Full written report in English / Chinese.
- `report.pdf` — PDF export of the report.
- `FTEC5530 Project1.pdf` — reference document for this study.

## Project Highlights

- **Indicators:** EMA and MACD are implemented in q, with standard and optimized parameters.
- **Signal logic:** Crossovers generate long (+1) / short (-1) signals; only regime transitions trigger trades.
- **Bias control:** Entry uses the *next* bar’s open to prevent look-ahead bias; warm-up periods are applied.
- **Evaluation:** Baseline performance plus walk-forward optimization on rolling windows.

## Application Context

The project is designed around a realistic **quant trading workflow**:

- **Objective:** Identify medium-term momentum trends in BTC and ETH markets.
- **Use case:** Signal generation for systematic trading or as a feature input to larger multi-factor models.
- **Timeframes:** Daily and hourly bars to contrast macro trends vs. intraday noise.
- **Risk awareness:** Backtesting avoids look-ahead bias and enforces warm-up periods for stable indicators.

## Requirements

- **kdb+/q** to run the strategy and backtest code.
- **Python 3** if you want to reproduce data fetching:
  - `ccxt`
  - `pandas`
  - `matplotlib`

## How to Reproduce

### 1) Use the provided CSV data (recommended)

Open kdb+/q and run the script:

```q
\l "Computational Project(modified).q"
```

The script reads `crypto_daily.csv` / `crypto_hourly.csv`, constructs indicators, generates signals, and computes backtest statistics.

### 2) Fetch data yourself (optional)

Run the notebook:

```powershell
jupyter notebook data_fetch.ipynb
```

This uses **CCXT** to download Binance OHLCV data and saves daily/hourly CSVs.

## Results Summary

Detailed results are in `report.md` / `report.pdf`. In short:

- EMA crossover consistently outperforms MACD for BTC and ETH.
- Daily timeframes outperform hourly timeframes.
- Optimized EMA parameters are significantly slower than the textbook defaults.

## Notes

- All results are for academic purposes only.
- Performance does **not** account for fees, slippage, or live execution constraints.

---

# Cryptocurrency EMA 与 MACD 量化交易信号研究

本仓库展示了一个以加密货币市场**信号研究**为核心的量化交易项目。项目深入研究了 **EMA**（指数移动平均线）和 **MACD**（平滑异同移动平均线）的交叉信号，评估了其在日线和小时线数据上的表现，并提供从数据采集到回测分析的完整流程。

## 目录内容

* `data_fetch.ipynb` — 用于通过 CCXT 从币安（Binance）下载 OHLCV 数据的 Python Notebook。
* `crypto_daily.csv` — 日线 OHLCV 数据（BTCUSDT, ETHUSDT）。
* `crypto_hourly.csv` — 小时线 OHLCV 数据（BTCUSDT, ETHUSDT）。
* `Computational Project(modified).q` — 包含指标、信号和回测逻辑的 q 脚本。
* `Computational Project(modified).md` — q 代码及示例输出。
* `report.md` / `report_cn.md` — 英文/中文完整书面报告。
* `report.pdf` — 报告的 PDF 导出文件。
* `FTEC5530 Project1.pdf` — 本研究的参考文档。

## 项目亮点

* **技术指标：** 在 q 语言中实现 EMA 和 MACD，包含标准参数和优化参数。
* **信号逻辑：** 交叉产生多头 (+1) / 空头 (-1) 信号；仅在状态切换（Regime Transition）时触发交易。
* **偏差控制：** 进场使用*下一根* K 线的开盘价以防止前瞻偏差（Look-ahead bias）；应用预热期（Warm-up periods）。
* **绩效评估：** 基础表现分析以及滚动窗口下的走步向前优化（Walk-forward optimization）。

## 应用场景

该项目围绕真实的**量化交易工作流**设计：

* **目标：** 识别 BTC 和 ETH 市场的中期动量趋势。
* **用途：** 为系统化交易生成信号，或作为大型多因子模型的特征输入。
* **时间框架：** 通过日线和小时线对比宏观趋势与日内噪声。
* **风险意识：** 回测过程严格规避前瞻偏差，并为指标稳定性强制执行预热期。

## 环境要求

* **kdb+/q**：用于运行策略和回测代码。
* **Python 3**（若需重新获取数据）：
* `ccxt`
* `pandas`
* `matplotlib`



## 复现步骤

### 1) 使用提供的 CSV 数据（推荐）

打开 kdb+/q 并运行脚本：

```q
\l "Computational Project(modified).q"

```

该脚本将读取 `crypto_daily.csv` / `crypto_hourly.csv`，构建指标，生成信号并计算回测统计数据。

### 2) 自行获取数据（可选）

运行 Notebook：

```powershell
jupyter notebook data_fetch.ipynb

```

这将使用 **CCXT** 下载币安 OHLCV 数据并保存为日线/小时线 CSV 文件。

## 结果摘要

详细结果请参阅 `report.md` / `report.pdf`。简而言之：

* 在 BTC 和 ETH 表现上，EMA 交叉信号持续优于 MACD。
* 日线时间框架的表现优于小时线时间框架。
* 优化后的 EMA 参数显著慢于教科书式的默认参数。

## 注意事项

* 所有结果仅用于学术目的。
* 绩效结果**未**考虑手续费、滑点或实盘执行限制。

