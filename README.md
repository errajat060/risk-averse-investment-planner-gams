# Risk averse and risk neutral investment planner (GAMS)

Which power plants should a new island build when nobody knows the future demand? This project compares a planner who only looks at the expected cost with a planner who also wants to avoid the worst case.

- **Author:** Rajat Kumar, M.Sc. student in Power Engineering, BTU Cottbus-Senftenberg
- **Course:** Energy Systems Modelling (Prof. Dr. Felix Müsgens), winter semester 2026/27
- **Status:** course project, presentation on 18 January 2027, not graded yet
- **Portfolio and contact:** [Energy modelling projects](https://github.com/errajat060/energy-modelling-projects) · [LinkedIn](https://www.linkedin.com/in/rajat-k-914028201/) · [ResearchGate](https://www.researchgate.net/profile/Rajat-Kumar-88)

## The model

- Two-stage stochastic linear program: capacities first, dispatch later when the demand is known
- Three technologies: hard coal (base), CCGT (mid) and OCGT (peak)
- Five demand scenarios (an own assumption) and six load blocks
- Risk aversion with the Conditional Value-at-Risk (CVaR), written as a linear program after Rockafellar and Uryasev (2000)
- 19 linear programs, solved to optimality with CPLEX

## Main results (alpha = 0.9)

| | Risk neutral | Risk averse |
|---|---|---|
| Base / mid / peak capacity [MW] | 610 / 220 / 570 | 854 / 308 / 238 |
| Expected cost [M EUR/a] | 401.7 | 414.7 |
| Worst-case cost [M EUR/a] | 540.9 | 521.0 |

- Risk aversion works like an insurance: 3.2 % higher expected cost, 3.7 % lower worst-case cost.
- Both planners build 1400 MW. The mix of plants changes, not the total capacity.
- Planning with scenarios instead of the average demand is worth 875.4 M EUR/a (VSS). Perfect information would be worth 25.8 M EUR/a (EVPI).

## Every parameter explained

**Power plants**

| Name | Meaning | Unit | Base (hard coal) | Mid (CCGT) | Peak (OCGT) |
|---|---|---|---:|---:|---:|
| `capex` | Cost of building the plant, paid once | EUR/kW | 1300 | 800 | 400 |
| `fom` | Fixed cost per year, also when the plant stands still | EUR/kW and year | 25 | 20 | 15 |
| `vom` | Operating cost per unit of electricity | EUR/MWh | 6 | 4 | 3 |
| `eff` | Efficiency: share of the fuel heat that becomes electricity | - | 0.462 | 0.605 | 0.392 |
| `life` | Lifetime | years | 40 | 30 | 30 |
| `fuel` | Fuel price per unit of heat | EUR/MWh thermal | 8.4 | 21.6 | 21.6 |
| `ef` | CO2 released per unit of heat | t/MWh thermal | 0.3406 | 0.202 | 0.202 |

**Calculated from these values**

| Name | Meaning | Unit | Base | Mid | Peak |
|---|---|---|---:|---:|---:|
| `annf` | Annuity factor: turns the building cost into equal yearly payments | 1/year | 0.0930 | 0.0973 | 0.0973 |
| `ic` | Cost of owning 1 MW for one year | EUR/MW and year | 145 847 | 97 869 | 53 935 |
| `vc` | Cost of 1 MWh of electricity | EUR/MWh | 38.9 | 46.4 | 68.4 |

A base plant is expensive to own and cheap to run. A peak plant is the opposite. This is why the mix matters.

**General values**

| Name | Meaning | Value |
|---|---|---:|
| `rate` | Interest rate | 9 % |
| `co2` | CO2 price | 20 EUR/t |
| `voll` | Value of lost load: cost of 1 MWh that cannot be supplied | 12 240 EUR/MWh |
| `lambda` | Weight of the risk: 0 = only expected cost, 1 = only the worst cases | 0 to 1 |
| `alpha` | Which cases count as worst: 0.9 = the worst 10 % | 0.8, 0.9, 0.95 |

**Demand**

| Scenario | VeryLow | Low | Medium | High | VeryHigh |
|---|---:|---:|---:|---:|---:|
| Probability | 0.1 | 0.2 | 0.4 | 0.2 | 0.1 |
| Peak demand [MW] | 700 | 850 | 1000 | 1150 | 1400 |

One year is split into six load blocks. In each block the demand is a fixed share of the peak:

| Block | t1 | t2 | t3 | t4 | t5 | t6 |
|---|---:|---:|---:|---:|---:|---:|
| Hours | 200 | 800 | 1800 | 2500 | 2460 | 1000 |
| Share of the peak | 1.00 | 0.93 | 0.83 | 0.72 | 0.61 | 0.49 |

## Words used here

- **CVaR:** the average cost of the worst cases. With `alpha` = 0.9 these are the worst 10 %.
- **VSS:** what it saves to plan with all scenarios instead of only the average demand.
- **EVPI:** what it would be worth to know the future demand in advance.

## Files

| File | Content |
|---|---|
| `Risk_Averse_Investment_Planner.gms` | GAMS model |
| `Topic3_Input.xlsx` | Input data, rebuilt from Tables I to III of the paper |
| `Rajat_Kumar_ESM_Project_Report_and_GAMS_Code.pdf` | Paper with the code in the appendix |
| `CITATION.cff` | How to cite this project |

## How to run

1. Put the `.gms` file and `Topic3_Input.xlsx` in the same folder.
2. Run `Risk_Averse_Investment_Planner.gms` in GAMS with an LP solver such as CPLEX.
3. The results are written to `results_topic3.gdx`, `results_topic3.xlsx` and CSV files.

## Data sources

DIW Data Documentation 68 (costs, efficiencies, fuel and CO2 prices, in 2010 prices), IPCC 2006 Guidelines (emission factors), ENTSO-E Statistical Factsheet 2023 (load), ACER 2026 (value of lost load). The full references are in the paper.

## Limits

This is a small model: one node, three technologies, one representative year, and only the demand is uncertain. The results show the mechanism, not exact numbers for a real power system.

## License

The code is under the MIT License. The paper text and figures are not covered by it.
