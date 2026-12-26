# Risk averse and risk neutral investment planner (GAMS)

Which power plants should a new island build when nobody knows the future demand? This project compares a planner who only looks at the expected cost with a planner who also wants to avoid the worst case.

- **Author:** Rajat Kumar, M.Sc. student in Power Engineering, BTU Cottbus-Senftenberg
- **Course:** Energy Systems Modelling (Prof. Dr. Felix Müsgens), winter semester 2026/27
- **Status:** course project, presentation on 18 January 2027, not graded yet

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
