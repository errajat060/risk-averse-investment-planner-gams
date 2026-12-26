$ontext
===========================================================================
 Energy Systems Modelling (WS 2026/27) - Project, Topic 3
 The case of a risk averse and a risk neutral investment planner

 Author        : Rajat Kumar

 Setting: a newly discovered island needs three power plants (Base, Mid,
 Peak). The future demand is uncertain and is described by five discrete
 scenarios with probabilities. The planner decides the capacities first
 (here-and-now) and the dispatch later, when the demand is known
 (wait-and-see). This is a two-stage stochastic linear program.

 Risk attitude: objective = (1-lambda) * expected cost + lambda * CVaR_alpha
   lambda = 0   risk neutral planner (minimises expected cost)
   lambda = 1   fully risk averse planner (minimises the mean of the
                (1-alpha) worst cost outcomes)
 CVaR is written as an LP (Rockafellar and Uryasev, 2000):
   CVaR = VaR + 1/(1-alpha) * sum(s, prob(s) * U(s)),  U(s) >= COST(s) - VaR

 Extra results: expected value of perfect information (EVPI) and value of
 the stochastic solution (VSS) for the risk neutral planner.

 Input : Topic3_Input.xlsx (same folder as this file)
 Output: results_topic3.gdx, results_topic3.xlsx, CSV files for charts

 References
 [1] F. Muesgens, Energy Systems Modelling, lecture slides and tutorials,
     BTU Cottbus-Senftenberg, WS 2026/27.
 [2] F. D. Munoz, A. H. van der Weijde, B. F. Hobbs, J.-P. Watson (2017),
     Does risk aversion affect transmission and generation planning?
     A Western North America case study, Energy Economics 64, 213-225.
 [3] R. T. Rockafellar, S. Uryasev (2000), Optimization of conditional
     value-at-risk, Journal of Risk 2(3), 21-41.
 [4] J. R. Birge, F. Louveaux (2011), Introduction to Stochastic
     Programming, 2nd ed., Springer (EVPI, VSS).
 [5] A. Schroeder, F. Kunz, J. Meiss, R. Mendelevitch, C. von Hirschhausen
     (2013), Current and prospective costs of electricity generation until
     2050, DIW Data Documentation 68: Tables 31, 33, 34, 35 and p. 80
     (capex, O&M, efficiency, lifetime, fuel prices, CO2 price, 9 % rate).
 [6] IPCC (2006), Guidelines for National GHG Inventories, Vol. 2, Ch. 2,
     Table 2.2 (CO2 emission factors coal 94.6, gas 56.1 t/TJ).
 [7] ENTSO-E (2024), Statistical Factsheet 2023 (German peak, minimum load
     and consumption 2023, used to calibrate the load duration curve).
 [8] ACER (2026), Security of EU electricity supply 2026, Annex p. 46
     (single VOLL Germany 12,240 EUR/MWh).
 [9] I. Riepin, T. Moebius, F. Muesgens (2021), Modelling uncertainty in
     coupled electricity and gas systems - is it worth the effort?
     Applied Energy 285, 116363 (EV, EEV, EVPI, ECIU).
 All data and their sources are also listed in Topic3_Input.xlsx, sheet 'sources'.
===========================================================================
$offtext

*############################## Sets #####################################
SETS
   p        power plants      (read from Excel)
   t        load blocks       (read from Excel)
   s        demand scenarios  / VeryLow, Low, Medium, High, VeryHigh, EV /
   sr(s)    real scenarios    / VeryLow, Low, Medium, High, VeryHigh /
   sa(s)    scenarios active in the current solve
   lv       risk levels       / L00, L25, L50, L75, L90, L100 /
   av       CVaR confidence   / A80, A90, A95 /
;
alias (s,ss);

PARAMETERS
   plant(p,*)     plant data (capex fom vom eff life fuel ef)
   sc(*)          scalar data (rate co2 voll)
   ldc(t,*)       load duration curve
   scen(s,*)      scenario data
;

*----------------------------- Read Excel ----------------------------------
$ifThen not exist "%system.fp%Topic3_Input.xlsx"
$abort Topic3_Input.xlsx not found. Put it in the same folder as this .gms file.
$endIf

$onEmbeddedCode Connect:
- ExcelReader:
    file: "%system.fp%Topic3_Input.xlsx"
    symbols:
      - name: p
        type: set
        range: plants!A2:A4
        rowDimension: 1
        columnDimension: 0
      - name: plant
        range: plants!A1:I4
        rowDimension: 1
        columnDimension: 1
        ignoreColumns: [B]
      - name: sc
        range: scalars!A2:B4
        rowDimension: 1
        columnDimension: 0
      - name: t
        type: set
        range: ldc!A2:A7
        rowDimension: 1
        columnDimension: 0
      - name: ldc
        range: ldc!A1:C7
        rowDimension: 1
        columnDimension: 1
      - name: scen
        range: scenarios!A1:C6
        rowDimension: 1
        columnDimension: 1
- GAMSWriter:
    symbols: all
$offEmbeddedCode

*----------------------------- Derived data --------------------------------
SCALARS
   voll     value of lost load - ACER 2026 Germany     [EUR per MWh]
   rate     discount rate - DIW DD68 p 80               [-]
   co2      CO2 price - DIW DD68 p 80                   [EUR per t]
   lambda   weight of CVaR in the objective            [-]           / 0 /
   alpha    CVaR confidence level                      [-]           / 0.9 /
;
voll = sc('voll');  rate = sc('rate');  co2 = sc('co2');
PARAMETERS
   annf(p)     annuity factor of investment (lecture 6) [-]
   ic(p)       annualised investment + fixed O&M  [EUR per MW and year]
   vc(p)       variable cost                     [EUR per MWh]
   dur(t)      duration of load block            [h]
   prob(s)     scenario probability              [-]
   pw(s)       probability used in current solve [-]
   dem(s,t)    demand                            [MW]
   lam_val(lv) / L00 0, L25 0.25, L50 0.5, L75 0.75, L90 0.9, L100 1 /
   alp_val(av) / A80 0.8, A90 0.9, A95 0.95 /
;
* annuity of the overnight investment + fixed O&M (EUR/kW -> EUR/MW: x 1000)
annf(p) = rate/(1-(1+rate)**(-plant(p,'life')));
ic(p)   = 1000*plant(p,'capex')*annf(p) + 1000*plant(p,'fom');
* fuel + CO2 per MWh_el + variable O&M
vc(p)   = plant(p,'fuel')/plant(p,'eff') + co2*plant(p,'ef')/plant(p,'eff') + plant(p,'vom');
dur(t) = ldc(t,'hours');
prob(sr) = scen(sr,'prob');
* expected value scenario: mean peak demand
scen('EV','peak') = sum(sr, prob(sr)*scen(sr,'peak'));
dem(s,t) = scen(s,'peak')*ldc(t,'load');

display annf, ic, vc, dur, prob, dem;

*############################## Model ####################################
VARIABLES
   OBJ            objective value                        [EUR]
   VAR_           value at risk (alpha quantile of cost) [EUR]
   COST(s)        total annual cost in scenario s        [EUR]
;
POSITIVE VARIABLES
   CAP(p)         installed capacity (first stage)       [MW]
   G(p,s,t)       generation (second stage)              [MW]
   SHED(s,t)      unserved demand                        [MW]
   U(s)           cost above VaR in scenario s           [EUR]
;

EQUATIONS
   OBJECTIVE           weighted expected cost and CVaR
   COST_DEF(s)         annual cost in each scenario
   BALANCE(s,t)        demand met in each scenario and block
   CAP_LIMIT(p,s,t)    generation below installed capacity
   CVAR_EXCESS(s)      cost above VaR
;

* the small weight 1e-4 on the expected cost only breaks ties when lambda = 1
OBJECTIVE..   OBJ =e= (1-lambda+1e-4)*sum(sa, pw(sa)*COST(sa))
                    + lambda*( VAR_ + 1/(1-alpha)*sum(sa, pw(sa)*U(sa)) );

COST_DEF(sa)..  COST(sa) =e= sum(p, ic(p)*CAP(p))
                           + sum((p,t), vc(p)*dur(t)*G(p,sa,t))
                           + sum(t, voll*dur(t)*SHED(sa,t));

BALANCE(sa,t)..        sum(p, G(p,sa,t)) + SHED(sa,t) =e= dem(sa,t);
CAP_LIMIT(p,sa,t)..    G(p,sa,t) =l= CAP(p);
CVAR_EXCESS(sa)..      U(sa) =g= COST(sa) - VAR_;

MODEL ISLAND / all /;
option limrow = 0, limcol = 0, solprint = off;

*############################## Runs #####################################
PARAMETERS
   r_cap(lv,p)        capacity by risk level                [MW]
   r_cost(lv,s)       annual cost by risk level and scenario [M EUR]
   r_kpi(lv,*)        key figures by risk level
   r_shed(lv,s)       unserved energy                        [MWh]
   r_alpha(av,lv,*)   sensitivity to alpha
   r_det(s,*)         deterministic plans per scenario
   r_value(*)         EVPI and VSS                           [M EUR]
   r_stat(*)          worst model status over all solves
;
r_stat('modelstat') = 1;

*---------- 1) stochastic plans for different risk levels (alpha = 0.9) -----
sa(s) = sr(s);  pw(s) = prob(s);
loop(lv,
   lambda = lam_val(lv);
   solve ISLAND using LP minimizing OBJ;
   r_stat('modelstat') = max(r_stat('modelstat'), ISLAND.modelstat);
   r_cap(lv,p)  = CAP.l(p) + eps;
   r_cost(lv,sr) = COST.l(sr)/1e6;
   r_shed(lv,sr) = sum(t, dur(t)*SHED.l(sr,t)) + eps;
   r_kpi(lv,'Expected cost [M EUR]') = sum(sr, prob(sr)*COST.l(sr))/1e6;
   r_kpi(lv,'CVaR90 [M EUR]')        = (VAR_.l + 1/(1-alpha)*sum(sr, prob(sr)*max(0, COST.l(sr)-VAR_.l)))/1e6;
   r_kpi(lv,'Worst case cost [M EUR]') = smax(sr, COST.l(sr))/1e6;
   r_kpi(lv,'Best case cost [M EUR]')  = smin(sr, COST.l(sr))/1e6;
   r_kpi(lv,'Total capacity [MW]')     = sum(p, CAP.l(p));
   r_kpi(lv,'Investment cost [M EUR]') = sum(p, ic(p)*CAP.l(p))/1e6;
   r_kpi(lv,'Expected unserved [MWh]') = sum(sr, prob(sr)*r_shed(lv,sr));
);

*---------- 2) sensitivity: alpha = 0.8, 0.9, 0.95 --------------------------
loop(av,
   alpha = alp_val(av);
   loop(lv$(sameas(lv,'L50') or sameas(lv,'L100')),
      lambda = lam_val(lv);
      solve ISLAND using LP minimizing OBJ;
      r_stat('modelstat') = max(r_stat('modelstat'), ISLAND.modelstat);
      r_alpha(av,lv,p) = CAP.l(p) + eps;
      r_alpha(av,lv,'Expected cost [M EUR]')   = sum(sr, prob(sr)*COST.l(sr))/1e6;
      r_alpha(av,lv,'Worst case cost [M EUR]') = smax(sr, COST.l(sr))/1e6;
   );
);
alpha = 0.9;  lambda = 0;

*---------- 3) perfect information (wait-and-see) ---------------------------
loop(ss,
   sa(s) = no;  sa(ss) = yes;  pw(s) = 0;  pw(ss) = 1;
   solve ISLAND using LP minimizing OBJ;
   r_stat('modelstat') = max(r_stat('modelstat'), ISLAND.modelstat);
   r_det(ss,p) = CAP.l(p) + eps;
   r_det(ss,'Cost [M EUR]') = COST.l(ss)/1e6;
);
r_value('WS: perfect information') = sum(sr, prob(sr)*r_det(sr,'Cost [M EUR]'));
r_value('RP: stochastic (neutral)')  = r_kpi('L00','Expected cost [M EUR]');
r_value('EVPI') = r_value('RP: stochastic (neutral)') - r_value('WS: perfect information');

*---------- 4) expected value plan evaluated under uncertainty (EEV) -------
* capacities from the deterministic mean-demand plan are fixed
CAP.fx(p) = r_det('EV',p);
sa(s) = sr(s);  pw(s) = prob(s);  lambda = 0;
solve ISLAND using LP minimizing OBJ;
r_stat('modelstat') = max(r_stat('modelstat'), ISLAND.modelstat);
r_value('EEV: mean-value plan') = sum(sr, prob(sr)*COST.l(sr))/1e6;
r_value('VSS') = r_value('EEV: mean-value plan') - r_value('RP: stochastic (neutral)');
r_value('EEV worst case [M EUR]') = smax(sr, COST.l(sr))/1e6;
CAP.lo(p) = 0;  CAP.up(p) = inf;

display r_stat, r_cap, r_kpi, r_cost, r_shed, r_alpha, r_det, r_value;

execute_unload 'results_topic3.gdx';

*-------------------------- Export to Excel and CSV --------------------------
embeddedCode Connect:
- GAMSReader:
    symbols:
      - name: r_cap
      - name: r_kpi
      - name: r_cost
      - name: r_shed
      - name: r_alpha
      - name: r_det
      - name: r_value
- ExcelWriter:
    file: results_topic3.xlsx
    symbols:
      - name: r_cap
        range: capacity!A1
      - name: r_kpi
        range: kpi!A1
      - name: r_cost
        range: cost_by_scenario!A1
      - name: r_shed
        range: unserved!A1
      - name: r_alpha
        range: alpha_sensitivity!A1
      - name: r_det
        range: perfect_information!A1
      - name: r_value
        range: evpi_vss!A1
- CSVWriter:
    file: r_cap.csv
    name: r_cap
- CSVWriter:
    file: r_kpi.csv
    name: r_kpi
- CSVWriter:
    file: r_cost.csv
    name: r_cost
- CSVWriter:
    file: r_det.csv
    name: r_det
- CSVWriter:
    file: r_value.csv
    name: r_value
- CSVWriter:
    file: r_alpha.csv
    name: r_alpha
endEmbeddedCode
