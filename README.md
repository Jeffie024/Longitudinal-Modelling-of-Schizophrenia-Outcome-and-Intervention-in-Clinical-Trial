# Longitudinal & Multilevel Modelling of a Psychiatric Clinical Trial (SOCRATES)

![Stata](https://img.shields.io/badge/Software-Stata-1A5F91?style=flat-square)
![Domain](https://img.shields.io/badge/Domain-Biostatistics%20%26%20Clinical%20Trials-2E7D32?style=flat-square)
![Methods](https://img.shields.io/badge/Methods-Mixed%20Models%20%7C%20GEE%20%7C%20Joint%20Modelling-6A1B9A?style=flat-square)

## Project Overview

This repository contains the statistical analysis and full technical report for my MSc coursework in **Multi-level and Longitudinal Modelling**. Using data from an 18-month randomized clinical trial ($N = 309$), this project evaluates the short- and long-term efficacy of a clinical intervention versus a control condition on psychiatric symptom severity—measured via the **Positive and Negative Syndrome Scale (PANSS)**—and clinical remission.

Real-world longitudinal clinical trials rarely behave neatly. This analysis directly addresses four major methodological challenges:
1. **Substantial Attrition:** Missingness peaked at 35.6% at the 9-month follow-up, featuring both early permanent dropout and intermittent missed visits.
2. **Non-Linear Recovery & Heterogeneity:** Patients exhibited non-linear symptom trajectories and high between-subject variability ($\text{ICC} = 0.58$ to $0.65$).
3. **Multi-Tier Hierarchical Clustering:** Repeated measures nested within patients, therapists (partial nesting in the intervention arm), and clinical centres.
4. **Informative Dropout (MNAR):** Patients with worse baseline symptoms dropped out earlier, violating standard Missing At Random (MAR) assumptions.

---

## Analytical Pipeline & Key Findings

| Stage | Analytical Focus | Statistical Method | Key Quantitative Finding |
| :--- | :--- | :--- | :--- |
| **1. Data Audit & EDA** | Missingness patterns & raw trajectories | `misstable`, wide-to-long reshaping, 95% CI trajectory plots | 11% immediate post-baseline dropout; raw 18-month remission was 74.0% (Intervention) vs. 61.4% (Control). |
| **2. Continuous Outcome** | PANSS symptom severity over 18 months | Linear Mixed-Effects Model (LMM) with random slopes, quadratic time & cluster-robust SEs | **$-6.11$ PANSS points** in the intervention arm at 18 months ($p = 0.008$, 95% CI: $-10.61$ to $-1.61$). |
| **3. Binary Outcome (Subject-Specific)** | Clinical remission odds | Mixed-Effects Logistic Regression (MELR, 30-pt Gauss-Hermite quadrature) | $\text{OR} = 3.56$ at 9 months ($p = 0.087$, 95% CI: $0.83$ to $15.22$); strong within-patient clustering ($\text{ICC} = 0.65$). |
| **4. Binary Outcome (Marginal)** | Population-averaged remission odds | Generalized Estimating Equations (GEE) with correlation sensitivity analysis | $\text{OR} = 1.42$ ($p = 0.116$, 95% CI: $0.92$ to $2.18$); parsimonious exchangeable correlation selected ($r = 0.42$). |
| **5. Complex Hierarchy** | Upper-level centre & therapist effects | 4-level nested LMM with partial nesting (`therapis:interven, nocons`) | Formally specified, but critically excluded from final inference due to low cluster counts ($3$ centres, $5$ therapists). |
| **6. Attrition Survival** | Time-to-dropout comparison ($n = 222$) | Kaplan-Meier survival curves & Log-Rank test | Intervention significantly improved participant retention over 18 months ($\chi^2(1) = 4.48, p = 0.0343$). |
| **7. Informative Dropout** | Joint longitudinal-survival modelling | Weibull Joint Model (`stjm`) linked via shared random intercepts | Confirmed **MNAR dropout** ($\text{assoc.} = 0.026, p = 0.041$). Adjusted for dropout, intervention accelerated recovery by **$-2.03$ points/unit time** ($p = 0.023$). |

---

## Methodological Highlights

* **Model Selection & Assumption Diagnostics:** Random-slope specifications were rigorously justified over random-intercept models via Likelihood Ratio Tests (LMM: $\chi^2(2) = 11.26, p = 0.0036$; MELR: $\chi^2(1) = 21.06, p < 0.001$). Residual-versus-fitted diagnostics uncovered Level-1 heteroscedasticity, which was remediated using cluster-robust sandwich standard errors (`vce(robust)`).
* **GEE vs. Mixed-Effects Critique:** Demonstrated the **non-collapsibility** of odds ratios under high between-patient heterogeneity, contrasted GEE's restrictive MCAR assumption against MELR's MAR validity under Maximum Likelihood, and quantified the statistical power loss from dichotomizing continuous clinical scales.
* **Correcting MNAR Bias via Joint Modelling:** By engineering start-stop survival panel data and jointly estimating the longitudinal PANSS trajectory with a Weibull dropout hazard submodel, this analysis proved that standalone mixed models can yield biased treatment estimates when attrition is driven by underlying symptom severity.

---
