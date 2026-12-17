# markovcea: Markov Cohort Models for Cost-Effectiveness Analysis in R

**A small, dependency-free R package for Markov cohort
cost-effectiveness analysis: half-cycle-corrected simulation,
discounting, ICERs, the efficiency frontier, net monetary benefit,
cost-effectiveness acceptability curves (CEAC) and expected value of
perfect information (EVPI).**

[English](#english) \| [中文](#%E4%B8%AD%E6%96%87)

[![R-CMD-check](https://github.com/renguangxi202-glitch/markovcea/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/renguangxi202-glitch/markovcea/actions/workflows/R-CMD-check.yaml)
![R](https://img.shields.io/badge/R-%3E%3D%204.1-276DC3?logo=r&logoColor=white)![License:
MIT](https://img.shields.io/badge/License-MIT-green.svg)![Version](https://img.shields.io/badge/version-1.1.0-1b3a5c)![Dependencies](https://img.shields.io/badge/dependencies-base%20R%20only-2a9d8f)![Tests](https://img.shields.io/badge/tests-107%20passing-e9c46a)

📖 **Documentation site / 在线文档**:
<https://renguangxi202-glitch.github.io/markovcea/>

------------------------------------------------------------------------

## English

### What it does

`markovcea` implements the core building blocks of a Markov cohort model
for cost-effectiveness analysis in **base R only** (no Imports beyond
`stats`). It is meant to be small enough to read end-to-end, and to
serve as a teaching and prototyping companion to full modelling
frameworks.

| Function | Purpose |
|----|----|
| [`run_markov()`](https://renguangxi202-glitch.github.io/markovcea/reference/run_markov.md) | Run a Markov cohort model: transition matrix (constant, per-cycle list, or 3-D array), state costs and utilities, half-cycle correction, discounting, optional dead state for life-years. Returns state occupancy trace and per-cycle rewards. |
| [`discount_factor()`](https://renguangxi202-glitch.github.io/markovcea/reference/discount_factor.md) | Discount factors `(1 + r)^(-(t - 1) * cycle_length)` with the first cycle undiscounted. |
| [`rate_to_prob()`](https://renguangxi202-glitch.github.io/markovcea/reference/rate_to_prob.md) | Convert a rate (constant hazard) to a per-cycle probability: `1 - exp(-rate * cycle_length)`. |
| [`nmb()`](https://renguangxi202-glitch.github.io/markovcea/reference/nmb.md) | Net monetary benefit `effect * wtp - cost`. |
| [`cea_table()`](https://renguangxi202-glitch.github.io/markovcea/reference/cea_table.md) | Incremental cost, incremental effect, ICER and NMB versus a comparator; classifies each strategy as reference, dominant, dominated, trade-off or equal. |
| [`efficiency_frontier()`](https://renguangxi202-glitch.github.io/markovcea/reference/efficiency_frontier.md) | Removes strictly dominated and extended-dominated strategies; returns the cost-effectiveness acceptability frontier and ICERs between consecutive frontier points. |
| [`ceac()`](https://renguangxi202-glitch.github.io/markovcea/reference/ceac.md) | Cost-effectiveness acceptability curve from PSA draws: probability that each strategy has the highest NMB at each willingness-to-pay threshold (ties split equally). |
| [`evpi()`](https://renguangxi202-glitch.github.io/markovcea/reference/evpi.md) | Expected value of perfect information from PSA draws, per person and for a decision population. |
| `psa_demo` | 1,000 illustrative PSA draws for three strategies from a three-state model (simulated; not real data). |

### Installation

``` r

# from GitHub (requires remotes)
remotes::install_github("renguangxi202-glitch/markovcea")

# or from a local clone
# R CMD INSTALL markovcea
```

### Quick start: a three-state model

``` r

library(markovcea)

# States: Stable, Progressed, Dead (row = from, column = to)
P <- matrix(c(0.84, 0.11, 0.05,
              0.00, 0.80, 0.20,
              0.00, 0.00, 1.00), nrow = 3, byrow = TRUE)

res <- run_markov(P, init = c(1, 0, 0),
                  costs = c(2000, 8000, 0),
                  utilities = c(0.85, 0.65, 0),
                  n_cycles = 30, discount_rate = 0.03,
                  state_names = c("Stable", "Progressed", "Dead"),
                  dead_state = "Dead")
res
#> Markov cohort model (markov_cea)
#>   states:      Stable, Progressed, Dead
#>   cycles:      30 x 1 year(s)
#>   discount:    3% per year (first cycle undiscounted)
#>   half-cycle:  yes (average occupancy)
#>   total cost:  30808.66
#>   total QALYs: 5.9245
#>   life-years:  9.0875 (undiscounted)

head(res$trace, 4)        # occupancy at cycles 0, 1, 2, 3
#>   cycle Stable Progressed   Dead
#> 1     0 1.0000     0.0000 0.0000
#> 2     1 0.8400     0.1100 0.0500
#> 3     2 0.7056     0.1804 0.1140
#> 4     3 0.5927     0.2219 0.1854
```

With a 3% annual discount rate and half-cycle correction the cohort
accrues **30,808.66 in costs and 5.9245 QALYs** (undiscounted 38,384 and
7.051); undiscounted life-years are 9.09 (7.58 discounted).

- **Half-cycle correction** is on by default: rewards in cycle *t* use
  `0.5 * (s_t + s_{t+1})`. Set `half_cycle_correction = FALSE` for
  start-of-cycle accounting.
- **Cycle-dependent models**: pass a list of `n_cycles` matrices, or a K
  × K × `n_cycles` array, as `P`.
- **Life-years**: supplied `dead_state` (index or name) is excluded from
  life-years; without it, life-years equal total cohort time in the
  model.
- Inputs are validated: rows of `P` must sum to 1, `init` must sum to 1,
  costs/utilities must match the number of states, and so on.

### Incremental analysis and the efficiency frontier

``` r

cea_table(cost = c(1000, 5000, 3000), effect = c(1, 1.5, 0.9),
          strategy = c("Standard", "New", "Cheap"), comparator = 1, wtp = 50000)
#>   strategy cost effect inc_cost inc_effect  icer interpretation    nmb favorable
#> 1 Standard 1000    1.0        0        0.0    NA      reference  49000     FALSE
#> 2      New 5000    1.5     4000        0.5  8000      trade-off  70000      TRUE
#> 3    Cheap 3000    0.9     2000       -0.2 -10000      dominated  37000     FALSE

# B is extended-dominated by a mix of A and C
efficiency_frontier(cost = c(0, 3000, 5000), effect = c(0, 0.1, 0.4),
                    strategy = c("A", "B", "C"))
#>   strategy cost effect on_frontier icer_vs_prev
#> 1        A    0    0.0        TRUE           NA
#> 2        B 3000    0.1       FALSE           NA
#> 3        C 5000    0.4        TRUE        12500
```

[`efficiency_frontier()`](https://renguangxi202-glitch.github.io/markovcea/reference/efficiency_frontier.md)
first removes **strictly dominated** strategies (another strategy is at
least as effective at lower cost), then applies the ICER monotonicity
rule to remove **extended-dominated** ones (a strategy whose ICER
exceeds that of the next strategy along the frontier, so a linear mix of
neighbours achieves the same effect at lower cost).

### Probabilistic sensitivity analysis: CEAC and EVPI

`psa_demo` holds 1,000 simulated draws of total cost and QALYs for three
illustrative strategies — standard care, a new drug, and the new drug
plus monitoring — from a three-state Markov model with Beta-distributed
transition probabilities and utilities and Gamma-distributed costs (see
`data-raw/psa_demo.R`; the parameters are illustrative, not real data).

``` r

cost   <- as.matrix(psa_demo[, c("cost_standard", "cost_newdrug", "cost_combo")])
effect <- as.matrix(psa_demo[, c("qaly_standard", "qaly_newdrug", "qaly_combo")])
strategies <- c("Standard", "New drug", "New drug + monitoring")

# Mean cost and QALYs, ICERs vs standard care at WTP = 50,000/QALY
colMeans(cost); colMeans(effect)
#> Standard 27,097 | New drug 97,150 | Combo 134,627   (cost)
#> Standard 7.490  | New drug 9.400  | Combo 9.806    (QALYs)
# ICER vs Standard: New drug 36,664/QALY; Combo 46,428/QALY
# Frontier ICERs: Standard -> New drug 36,664; New drug -> Combo 92,444

ceac(cost, effect, wtp = 50000, strategy = strategies)
#> at WTP 50,000: Standard 0.175, New drug 0.552, Combo 0.273
#> at WTP 20,000: Standard 0.962, New drug 0.038, Combo 0.000
#> at WTP 100,000: Standard 0.024, New drug 0.477, Combo 0.499

evpi(cost, effect, wtp = 50000, population = 1000, strategy = strategies)
#> EVPI at WTP 50,000: 14,298 per person; 14.30 million for a population of 1,000
```

- At a WTP of 20,000 the standard-care strategy is optimal with 96.2%
  probability; the optimal strategy switches to the new drug around
  40,000–50,000 and the combination approaches parity with the new drug
  at 100,000.
- EVPI rises from 311 per person at WTP 20,000 to 33,865 at WTP 100,000:
  the more valuable the health gains, the more is lost by choosing the
  wrong strategy.
- [`ceac()`](https://renguangxi202-glitch.github.io/markovcea/reference/ceac.md)
  accepts any `n_sim x n_strategy` cost and effect matrices, so it works
  with draws from any model, not only
  [`run_markov()`](https://renguangxi202-glitch.github.io/markovcea/reference/run_markov.md).

### Repository layout

    markovcea/
    ├── R/
    │   ├── run_markov.R          # run_markov(), discount_factor(), print/summary methods
    │   ├── cea.R                 # rate_to_prob(), nmb(), cea_table(), efficiency_frontier()
    │   ├── psa.R                 # ceac(), evpi()
    │   ├── data.R                # psa_demo documentation
    │   └── markovcea-package.R   # package-level documentation
    ├── data/psa_demo.rda         # 1,000 illustrative PSA draws
    ├── data-raw/psa_demo.R       # script that generates psa_demo (fixed seed)
    ├── man/                      # Rd documentation (generated by roxygen2)
    ├── tests/testthat/           # 107 testthat assertions
    ├── NAMESPACE, DESCRIPTION, LICENSE, NEWS.md
    └── .github/workflows/R-CMD-check.yaml

### Testing and checks

``` r

# from the package root
testthat::test_local()          # or: R CMD check .
```

`R CMD check --no-manual --as-cran` passes on Windows with R 4.6.0
(testthat 107/107). The GitHub Actions workflow runs `R CMD check` on
every push and pull request.

### Limitations

- **Discrete-time cohort model only.** No microsimulation, no
  state-space / matrix-exponential solution, no time-to-event memory
  beyond what the cycle states encode.
- **Costs and utilities are constant per state** over time (no
  cycle-specific rewards, no age-dependent costs); for differential time
  preference inside a cycle only the standard discount factor is
  applied.
- **Half-cycle correction** is the simple average-of-occupancy variant;
  no trapezoidal correction within a cycle.
- **Efficiency frontier** assumes independent strategies on the
  cost-effectiveness plane; it does not account for budget constraints
  or the cost-effectiveness acceptability frontier (CEAF) over WTP.
- **CEAC and EVPI** treat the supplied draws as the joint distribution
  of cost and effect;
  [`evpi()`](https://renguangxi202-glitch.github.io/markovcea/reference/evpi.md)
  reports per-person and population EVPI but does not discount future
  research value over time.
- **`psa_demo` is simulated** with illustrative parameters for
  demonstrating the functions, not for empirical claims.

### References

1.  Sonnenberg FA, Beck JR. Markov models in medical decision making: a
    practical guide. *Med Decis Making*. 1993;13(4):322–338.
2.  Briggs A, Sculpher M. An introduction to Markov modelling for
    economic evaluation. *Pharmacoeconomics*. 1998;13(4):397–409.
3.  Briggs AH, Weinstein MC, Fenwick EAL, et al. Model parameter
    estimation and uncertainty: a report of the ISPOR-SMDM Modeling Good
    Research Practices Task Force–6. *Value Health*. 2012;15(6):835–842.
4.  Fenwick E, O’Brien BJ, Briggs A. Cost-effectiveness acceptability
    curves — facts, fallacies and frequently asked questions. *Health
    Econ*. 2004;13(5):405–415.
5.  Hoch JS, Briggs AH, Willan AR. Something old, something new,
    something borrowed, something blue: a framework for the marriage of
    health econometrics and cost-effectiveness analysis. *Health Econ*.
    2002;11(5):415–430.
6.  Alcaraz A, et al. Cost-effectiveness acceptability frontiers: a
    primer. *Value Health*. 2019;22(11):1294–1300.

------------------------------------------------------------------------

## 中文

### 功能概览

`markovcea` 仅用**基础 R**（除 `stats`
外无任何依赖）实现了卫生经济学中马尔可夫队列成本效果分析的核心组件，代码量小、可通读，适合作为教学、原型搭建与完整建模框架的配套工具。

| 函数 | 作用 |
|----|----|
| [`run_markov()`](https://renguangxi202-glitch.github.io/markovcea/reference/run_markov.md) | 运行马尔可夫队列模型：转移矩阵（固定、逐周期列表或三维数组）、各状态成本与效用、半周期校正、贴现、可选死亡状态以计算生命年；返回状态占用轨迹与每周期回报。 |
| [`discount_factor()`](https://renguangxi202-glitch.github.io/markovcea/reference/discount_factor.md) | 贴现因子 `(1 + r)^(-(t - 1) * cycle_length)`，第一个周期不贴现。 |
| [`rate_to_prob()`](https://renguangxi202-glitch.github.io/markovcea/reference/rate_to_prob.md) | 把率（恒定风险率）换算为周期概率：`1 - exp(-rate * cycle_length)`。 |
| [`nmb()`](https://renguangxi202-glitch.github.io/markovcea/reference/nmb.md) | 净货币收益 `effect * wtp - cost`。 |
| [`cea_table()`](https://renguangxi202-glitch.github.io/markovcea/reference/cea_table.md) | 相对对照策略的增量成本、增量效果、ICER 与 NMB，并分类为 reference / dominant / dominated / trade-off / equal。 |
| [`efficiency_frontier()`](https://renguangxi202-glitch.github.io/markovcea/reference/efficiency_frontier.md) | 剔除严格被支配与扩展被支配策略，返回成本效果可接受前沿及相邻前沿点之间的 ICER。 |
| [`ceac()`](https://renguangxi202-glitch.github.io/markovcea/reference/ceac.md) | 基于概率敏感性分析（PSA）抽样的成本效果可接受曲线：各 WTP 阈值下各策略 NMB 最高的概率（并列时平分）。 |
| [`evpi()`](https://renguangxi202-glitch.github.io/markovcea/reference/evpi.md) | 基于 PSA 抽样的完全信息期望价值（人均与决策人群总量）。 |
| `psa_demo` | 三状态模型三种策略的 1000 次示意性 PSA 抽样（模拟数据，非真实数据）。 |

### 安装

``` r

# 从 GitHub 安装（需要 remotes）
remotes::install_github("renguangxi202-glitch/markovcea")

# 或从本地克隆安装
# R CMD INSTALL markovcea
```

### 快速上手：三状态模型

``` r

library(markovcea)

# 状态：Stable、Progressed、Dead（行 = 出发状态，列 = 到达状态）
P <- matrix(c(0.84, 0.11, 0.05,
              0.00, 0.80, 0.20,
              0.00, 0.00, 1.00), nrow = 3, byrow = TRUE)

res <- run_markov(P, init = c(1, 0, 0),
                  costs = c(2000, 8000, 0),
                  utilities = c(0.85, 0.65, 0),
                  n_cycles = 30, discount_rate = 0.03,
                  state_names = c("Stable", "Progressed", "Dead"),
                  dead_state = "Dead")
res
#> Markov cohort model (markov_cea)
#>   states:      Stable, Progressed, Dead
#>   cycles:      30 x 1 year(s)
#>   discount:    3% per year (first cycle undiscounted)
#>   half-cycle:  yes (average occupancy)
#>   total cost:  30808.66
#>   total QALYs: 5.9245
#>   life-years:  9.0875 (undiscounted)
```

在 3% 年贴现与半周期校正下，该队列累计成本 **30,808.66**、QALY
**5.9245**（不贴现为 38,384 与 7.051）；不贴现生命年 9.09（贴现后
7.58）。

- **半周期校正**默认开启：第 *t* 个周期的回报按 `0.5 * (s_t + s_{t+1})`
  计；`half_cycle_correction = FALSE` 时按周期初占用计。
- **时变模型**：`P` 可传入长度为 `n_cycles` 的矩阵列表，或 K × K ×
  `n_cycles` 的三维数组。
- **生命年**：给定
  `dead_state`（索引或名称）时，该状态的占用不计入生命年；未给定时生命年等于队列在模型中的总时间。
- 输入有校验：`P` 的行和、`init` 的和须为
  1，成本/效用长度须与状态数一致等。

### 增量分析与效率前沿

``` r

cea_table(cost = c(1000, 5000, 3000), effect = c(1, 1.5, 0.9),
          strategy = c("Standard", "New", "Cheap"), comparator = 1, wtp = 50000)
#>   strategy cost effect inc_cost inc_effect  icer interpretation    nmb favorable
#> 1 Standard 1000    1.0        0        0.0    NA      reference  49000     FALSE
#> 2      New 5000    1.5     4000        0.5  8000      trade-off  70000      TRUE
#> 3    Cheap 3000    0.9     2000       -0.2 -10000      dominated  37000     FALSE

# B 被 A 与 C 的线性组合扩展支配
efficiency_frontier(cost = c(0, 3000, 5000), effect = c(0, 0.1, 0.4),
                    strategy = c("A", "B", "C"))
#>   strategy cost effect on_frontier icer_vs_prev
#> 1        A    0    0.0        TRUE           NA
#> 2        B 3000    0.1       FALSE           NA
#> 3        C 5000    0.4        TRUE        12500
```

[`efficiency_frontier()`](https://renguangxi202-glitch.github.io/markovcea/reference/efficiency_frontier.md)
先剔除**严格被支配**策略（另一策略效果不低于它且成本更低），再按 ICER
递增规则剔除**扩展被支配**策略（其 ICER 高于后面相邻点的
ICER，即相邻策略的线性组合以更低成本达到同样效果）。

### 概率敏感性分析：CEAC 与 EVPI

`psa_demo` 包含三种示意性策略（标准治疗、新药、新药 + 监测）各 1000
次模拟的总成本与 QALY：三状态马尔可夫模型，转移概率与效用服从 Beta
分布、成本服从 Gamma 分布（见
`data-raw/psa_demo.R`；参数为示意，并非真实数据）。

``` r

cost   <- as.matrix(psa_demo[, c("cost_standard", "cost_newdrug", "cost_combo")])
effect <- as.matrix(psa_demo[, c("qaly_standard", "qaly_newdrug", "qaly_combo")])
strategies <- c("Standard", "New drug", "New drug + monitoring")

ceac(cost, effect, wtp = 50000, strategy = strategies)
#> WTP 50,000 时：Standard 0.175，New drug 0.552，Combo 0.273
#> WTP 20,000 时：Standard 0.962，New drug 0.038，Combo 0.000
#> WTP 100,000 时：Standard 0.024，New drug 0.477，Combo 0.499

evpi(cost, effect, wtp = 50000, population = 1000, strategy = strategies)
#> WTP 50,000 时人均 EVPI 14,298；1000 人决策人群合计 1,430 万
```

- 平均成本/QALY：标准治疗 27,097 / 7.490，新药 97,150 / 9.400，联合
  134,627 / 9.806；相对标准治疗 ICER 分别为 **36,664/QALY** 与
  **46,428/QALY**；前沿上「新药 → 联合」的 ICER 为 92,444/QALY。
- WTP 20,000 时标准治疗最优概率 96.2%；40,000–50,000
  附近最优策略转为新药，100,000 时联合方案与新药接近平分秋色。
- 人均 EVPI 从 WTP 20,000 的 311 升至 WTP 100,000 的
  33,865：健康收益越值钱，选错策略的期望损失越大。
- [`ceac()`](https://renguangxi202-glitch.github.io/markovcea/reference/ceac.md)
  接受任意 `n_sim x n_strategy`
  的成本与效果矩阵，可配合任何模型的抽样结果使用。

### 目录结构

    markovcea/
    ├── R/
    │   ├── run_markov.R          # run_markov()、discount_factor()、print/summary 方法
    │   ├── cea.R                 # rate_to_prob()、nmb()、cea_table()、efficiency_frontier()
    │   ├── psa.R                 # ceac()、evpi()
    │   ├── data.R                # psa_demo 文档
    │   └── markovcea-package.R   # 包级文档
    ├── data/psa_demo.rda         # 1000 次示意性 PSA 抽样
    ├── data-raw/psa_demo.R       # 生成 psa_demo 的脚本（固定随机种子）
    ├── man/                      # roxygen2 生成的 Rd 文档
    ├── tests/testthat/           # 107 条 testthat 断言
    ├── NAMESPACE、DESCRIPTION、LICENSE、NEWS.md
    └── .github/workflows/R-CMD-check.yaml

### 测试与检查

``` r

# 在包根目录
testthat::test_local()          # 或：R CMD check .
```

在 Windows + R 4.6.0 上 `R CMD check --no-manual --as-cran`
通过（testthat 107/107）。GitHub Actions 在每次 push 与 pull request
时运行 `R CMD check`。

### 局限性

- **仅离散时间队列模型。**
  不含微观模拟、矩阵指数类状态空间解法；周期状态之外无记忆结构。
- **状态成本与效用不随时间变化**（不支持逐周期不同回报或年龄相关成本）；周期内部仅使用标准贴现因子。
- **半周期校正**为简单的占用平均法，未做周期内梯形校正。
- **效率前沿**假设各策略在成本效果平面上相互独立；未考虑预算约束，也未实现随
  WTP 变化的成本效果可接受前沿（CEAF）。
- **CEAC 与 EVPI**
  把输入的抽样视为成本与效果的联合分布；[`evpi()`](https://renguangxi202-glitch.github.io/markovcea/reference/evpi.md)
  只报告人均与人群 EVPI，不贴现未来研究价值的时间维度。
- **`psa_demo` 为模拟数据**，参数仅用于演示函数，不代表任何实证结论。

### 参考文献

1.  Sonnenberg FA, Beck JR. Markov models in medical decision making: a
    practical guide. *Med Decis Making*. 1993;13(4):322–338.
2.  Briggs A, Sculpher M. An introduction to Markov modelling for
    economic evaluation. *Pharmacoeconomics*. 1998;13(4):397–409.
3.  Briggs AH, Weinstein MC, Fenwick EAL, et al. Model parameter
    estimation and uncertainty: a report of the ISPOR-SMDM Modeling Good
    Research Practices Task Force–6. *Value Health*. 2012;15(6):835–842.
4.  Fenwick E, O’Brien BJ, Briggs A. Cost-effectiveness acceptability
    curves — facts, fallacies and frequently asked questions. *Health
    Econ*. 2004;13(5):405–415.
5.  Hoch JS, Briggs AH, Willan AR. Something old, something new,
    something borrowed, something blue: a framework for the marriage of
    health econometrics and cost-effectiveness analysis. *Health Econ*.
    2002;11(5):415–430.
6.  Alcaraz A, et al. Cost-effectiveness acceptability frontiers: a
    primer. *Value Health*. 2019;22(11):1294–1300.

------------------------------------------------------------------------

### Related projects

- [`ldct-lung-screening-cea`](https://github.com/renguangxi202-glitch/ldct-lung-screening-cea)
  — cost-effectiveness of annual low-dose CT lung-cancer screening.
- [`partitioned-survival-cea`](https://github.com/renguangxi202-glitch/partitioned-survival-cea)
  — partitioned survival model for adjuvant colon-cancer therapy.
- [`daly-burden-analysis`](https://github.com/renguangxi202-glitch/daly-burden-analysis)
  — DALY burden of disease: life tables, HALE gap, air-pollution DALYs.
- [`seir-vaccination-sim`](https://github.com/renguangxi202-glitch/seir-vaccination-sim)
  — SEIR infectious-disease dynamics with vaccination scenarios.
- [`nhefs-smoking-cessation-causal`](https://github.com/renguangxi202-glitch/nhefs-smoking-cessation-causal)
  — target-trial emulation with nine causal estimators.
- [`nhanes-sleep-hypertension`](https://github.com/renguangxi202-glitch/nhanes-sleep-hypertension)
  — survey-weighted NHANES epidemiology.
- [`bcg-meta-analysis`](https://github.com/renguangxi202-glitch/bcg-meta-analysis)
  — meta-analysis of BCG vaccine efficacy.
