<h1 align="center">Layoffs Data Cleaning</h1>

<p align="center">
  <strong>PostgreSQL Data Cleaning &amp; Data Quality Pipeline</strong>
</p>

<p align="center">
  Transforming raw layoffs data into a clean, validated, analysis-ready dataset.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Database-PostgreSQL-336791?style=for-the-badge&logo=postgresql&logoColor=white" />
  <img src="https://img.shields.io/badge/Language-SQL-0F9D58?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Focus-Data%20Cleaning-6A5ACD?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Status-Complete-2EA44F?style=for-the-badge" />
</p>

<p align="center">
  <em>
    A portfolio-grade PostgreSQL project that transforms raw layoffs data into a
    clean, consistent, validated, analysis-ready dataset.
  </em>
</p>

---

## Executive Summary

> **Project Type:** Data Cleaning / Data Preparation  
> **Database:** PostgreSQL  
> **Dataset:** Layoffs 2022  
> **Primary Goal:** Convert messy source data into a reliable analytical dataset  
> **Core Techniques:** Window Functions, Self-Joins, Data Type Conversion, NULL Handling, Data Standardization, Quality Checks

---

## Overview

The **Layoffs Data Cleaning** project demonstrates a practical SQL workflow for preparing real-world data for downstream analytics.

The source dataset contains company layoff information collected from multiple records with inconsistencies such as duplicate observations, empty strings, inconsistent category labels, formatting differences, text-based dates, and incomplete records.

Rather than modifying the raw source directly, the project uses **staging tables** to isolate transformations and preserve the original data.

The final output is a cleaned dataset suitable for:

- Exploratory Data Analysis
- SQL analysis
- Business reporting
- Power BI / Tableau visualization
- Further analytical modeling

---

## Data Source

**Dataset:** Layoffs 2022  
**Source:** Kaggle  

🔗 https://www.kaggle.com/datasets/swaptr/layoffs-2022

### Dataset Fields

| Column | Description |
|---------|-------------|
| `company` | Company name |
| `location` | Company/location |
| `industry` | Company industry |
| `total_laid_off` | Number of employees laid off |
| `percentage_laid_off` | Percentage of workforce laid off |
| `date` | Layoff event date |
| `stage` | Company funding stage |
| `country` | Country |
| `funds_raised_millions` | Funds raised in millions |

---

## 🧹 Data Cleaning Workflow

### 1. Preserve the Raw Dataset

The original table is kept untouched.

A staging copy is created using PostgreSQL's `LIKE ... INCLUDING ALL` syntax:

```sql
CREATE TABLE world_layoffs.layoffs_staging
(LIKE world_layoffs.layoffs INCLUDING ALL);
```

This provides a safe working layer for transformations.

---

### 2. Duplicate Detection & Removal

Duplicate records are identified using the `ROW_NUMBER()` window function.

```sql
ROW_NUMBER() OVER (
    PARTITION BY
        company,
        location,
        industry,
        total_laid_off,
        percentage_laid_off,
        "date",
        stage,
        country,
        funds_raised_millions
)
```

The workflow keeps the first occurrence and removes subsequent duplicate records.

This is preferable to blindly applying `DISTINCT` because it makes the duplicate definition explicit and provides control over which record is retained.

---

### 3. Missing Value Normalization

Empty strings are converted into SQL `NULL` values:

```sql
UPDATE world_layoffs.layoffs_staging2
SET industry = NULL
WHERE TRIM(industry) = '';
```

This creates a consistent representation for missing categorical values.

---

### 4. Recover Missing Industry Values

Where a company has multiple records and at least one record contains a valid industry, a self-join is used to recover the missing value.

```sql
UPDATE world_layoffs.layoffs_staging2 AS t1
SET industry = t2.industry
FROM world_layoffs.layoffs_staging2 AS t2
WHERE t1.company = t2.company
  AND t1.industry IS NULL
  AND t2.industry IS NOT NULL;
```

This demonstrates how contextual information already present in the dataset can be used to improve data completeness.

---

### 5. Standardize Industry Values

Inconsistent category labels are normalized.

For example:

```text
Crypto Currency
CryptoCurrency
       ↓
     Crypto
```

This prevents the same business category from being treated as separate groups during analysis.

---

### 6. Standardize Country Values

Formatting inconsistencies are corrected.

For example:

```text
United States.
       ↓
United States
```

Trailing punctuation is removed using:

```sql
TRIM(TRAILING '.' FROM country)
```

---

### 7. Convert Dates to a Native SQL Type

The source date is initially stored as text.

It is converted into a PostgreSQL `DATE`:

```sql
ALTER TABLE world_layoffs.layoffs_staging2
ALTER COLUMN "date" TYPE DATE
USING TO_DATE("date", 'MM/DD/YYYY');
```

This makes the field reliable for:

- Filtering
- Sorting
- Date arithmetic
- Monthly analysis
- Yearly analysis
- Time-series reporting

---

### 8. Convert Percentage Values to Numeric

The `percentage_laid_off` column is converted from text to `NUMERIC`.

```sql
ALTER TABLE world_layoffs.layoffs_staging2
ALTER COLUMN percentage_laid_off TYPE NUMERIC
USING NULLIF(TRIM(percentage_laid_off), '')::NUMERIC;
```

This ensures the field can be used in quantitative analysis without repeated type casting.

---

### 9. Handle NULL Values Based on Context

Missing values are investigated rather than automatically deleted.

Rows are removed only when both:

```text
total_laid_off = NULL
AND
percentage_laid_off = NULL
```

This prevents the loss of partially useful observations.

---

### 10. Final Data Quality Validation

The script validates the cleaned table by checking:

- Total cleaned record count
- Remaining duplicate groups
- Final column structure
- Final PostgreSQL data types

The cleaning helper column `row_num` is also removed after duplicate processing.

---

## Data Cleaning Architecture

```text
                        RAW DATA
                           │
                           ▼
               world_layoffs.layoffs
                           │
                           │  Preserve source
                           ▼
             ┌─────────────────────────┐
             │     layoffs_staging     │
             │     Working Copy        │
             └────────────┬────────────┘
                          │
                          ▼
             ┌─────────────────────────┐
             │    layoffs_staging2     │
             │    Cleaning Layer       │
             └────────────┬────────────┘
                          │
        ┌─────────────────┼──────────────────┐
        │                 │                  │
        ▼                 ▼                  ▼
   Duplicates       Standardization     Type Conversion
        │                 │                  │
        └─────────────────┼──────────────────┘
                          ▼
                 Data Quality Checks
                          │
                          ▼
                CLEAN DATASET
                          │
                          ▼
                ANALYSIS / BI
```

---

## 🛠️ Technology Stack

### Database

- PostgreSQL
- SQL

### SQL Techniques

- Window Functions
- `ROW_NUMBER()`
- `PARTITION BY`
- Self-Joins
- `GROUP BY`
- `HAVING`
- `UPDATE`
- `DELETE`
- `ALTER TABLE`
- Type Casting
- `TO_DATE()`
- `TRIM()`
- `NULL` Handling
- `information_schema`

### Development Tools

- pgAdmin 4 / DBeaver
- Git
- GitHub

---

## 📂 Project Structure

```text
sql-data-cleaning-layoffs/
│
├── README.md
│
└── layoffs_data_cleaning_postgresql.sql
```

---

## ⚙️ Setup & Installation

### Prerequisites

- PostgreSQL 14+
- pgAdmin 4, DBeaver, or another PostgreSQL client
- Layoffs 2022 CSV dataset

### 1. Create a Database

```sql
CREATE DATABASE layoffs_project;
```

Connect to the database before running the cleaning script.

### 2. Import the Raw Dataset

Import the Kaggle CSV into:

```text
world_layoffs.layoffs
```

The raw table should contain:

```text
company
location
industry
total_laid_off
percentage_laid_off
date
stage
country
funds_raised_millions
```

### 3. Run the Cleaning Script

Open:

```text
layoffs_data_cleaning_postgresql.sql
```

Execute it using pgAdmin, DBeaver, or another PostgreSQL SQL client.

### 4. Query the Final Dataset

```sql
SELECT *
FROM world_layoffs.layoffs_staging2;
```

---

## ✅ Output

The final table is:

```text
world_layoffs.layoffs_staging2
```

It contains the cleaned dataset after:

- Duplicate removal
- Missing-value normalization
- Missing industry recovery
- Industry standardization
- Country standardization
- Date conversion
- Numeric type conversion
- Removal of records with no usable layoff measurement
- Final quality validation

---

## 🧪 Data Quality Checks

The project includes SQL checks for:

```sql
-- Row count
SELECT COUNT(*)
FROM world_layoffs.layoffs_staging2;
```

```sql
-- Detect remaining duplicates
SELECT
    company,
    location,
    industry,
    total_laid_off,
    percentage_laid_off,
    "date",
    stage,
    country,
    funds_raised_millions,
    COUNT(*) AS duplicate_count
FROM world_layoffs.layoffs_staging2
GROUP BY
    company,
    location,
    industry,
    total_laid_off,
    percentage_laid_off,
    "date",
    stage,
    country,
    funds_raised_millions
HAVING COUNT(*) > 1;
```

```sql
-- Inspect final schema
SELECT
    column_name,
    data_type
FROM information_schema.columns
WHERE table_schema = 'world_layoffs'
  AND table_name = 'layoffs_staging2';
```

An empty result from the duplicate validation query indicates that no duplicate groups remain.

---

## 🎯 Skills Demonstrated

This project demonstrates practical ability in:

- Relational data preparation
- SQL-based data cleaning
- PostgreSQL
- Data quality analysis
- Duplicate identification
- Window functions
- Self-joins
- Missing-value handling
- Categorical normalization
- Date transformation
- Numeric type conversion
- Staging-table architecture
- Data validation

---

## 📈 Next Steps

The cleaned dataset can be used as the foundation for a second-stage analytics project.

Potential extensions include:

| Extension | Goal |
|-----------|------|
| SQL EDA | Identify the major drivers and trends in layoffs |
| Time-series analysis | Analyze layoffs by month and year |
| Industry analysis | Compare layoffs across industries |
| Country analysis | Identify geographic patterns |
| Company analysis | Rank companies by layoffs |
| Power BI / Tableau | Build an interactive executive dashboard |

This repository intentionally focuses on **data cleaning and preparation**, keeping exploratory analysis as a separate downstream stage.

---

## 👤 Author

**Soham Shukla**

B.Tech Computer Engineering  
K. J. Somaiya School of Engineering

---

## 📄 License & Attribution

This repository is intended for educational and portfolio purposes.

The underlying dataset is provided by its original publisher on Kaggle:

https://www.kaggle.com/datasets/swaptr/layoffs-2022

Refer to the original dataset page for applicable terms and attribution requirements.

---

<p align="center">
  <em>
    Built to demonstrate practical SQL data-cleaning, data-quality,
    and PostgreSQL skills.
  </em>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Portfolio-Data%20Analytics-6A5ACD?style=flat-square" />
  <img src="https://img.shields.io/badge/PostgreSQL-Data%20Cleaning-336791?style=flat-square&logo=postgresql&logoColor=white" />
</p>
