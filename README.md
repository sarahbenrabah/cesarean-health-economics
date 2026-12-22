# Cesarean Section Analysis | Health Economics

## Project Overview

Academic project conducted as part of the Master's degree
in Econometrics and Statistics at Université Paris 1 Panthéon-Sorbonne.

This study investigates whether cesarean delivery rates in the
United States are associated with the day of birth and health
insurance coverage, controlling for maternal health characteristics.

## Research Questions

- H1: Are cesarean deliveries more frequent on weekdays than weekends?
- H2: Are privately insured patients more likely to undergo a cesarean
  delivery than Medicaid patients?

## Dataset

Source: National Center for Health Statistics (NCHS)

Dataset: Natality Public Use File 2025

- Initial dataset: 3.6 million birth records
- Final sample: 1,156,725 low-risk births

The sample includes hospital births, first live births,
singleton pregnancies, gestational age of at least 37 weeks,
and cephalic presentation.

## Methodology

The analysis was conducted using SAS.

Main steps:

1. Data import and cleaning
2. Missing data management
3. Construction of a low-risk sample
4. Descriptive statistical analysis
5. Data visualization
6. Logistic regression
7. Robustness checks

Four logistic regression models were estimated, progressively
including medical and sociodemographic controls.

## Key Results

### Descriptive Statistics

| Indicator | Cesarean Rate |
|---|---|
| Overall | 27.2% |
| Weekdays | 28.0% |
| Weekends | 24.9% |
| Private insurance | 28.4% |
| Medicaid | 25.4% |

### Econometric Results

**H1: Supported by the results**

After controlling for medical and sociodemographic characteristics,
the odds of cesarean delivery remain approximately 15% lower
on weekends than on weekdays.

**H2: Not supported by the results**

Although privately insured patients have higher unadjusted
cesarean rates, the association reverses after adjustment.

Medicaid patients exhibit slightly higher adjusted odds of
cesarean delivery compared with privately insured patients.

These findings highlight the importance of controlling
for differences in patient characteristics.

## Tools & Skills

- SAS
- Data Cleaning
- Statistical Analysis
- Data Visualization
- Logistic Regression
- Econometrics
- Health Economics

## Limitations

The results identify statistical associations rather than
causal effects.

Unobserved medical characteristics, hospital selection,
and differences in care organization may influence the results.

## Data Source

National Center for Health Statistics (NCHS)

https://www.cdc.gov/nchs/data_access/vitalstatsonline.htm

The raw dataset is not included in this repository.

## Authors

Academic group project (2026–2027)

Sarah Benrabah, Withney and Francis

Université Paris 1 Panthéon-Sorbonne
Master 1 Econometrics and Statistics
