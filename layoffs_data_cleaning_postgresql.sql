-- SQL DATA CLEANING PROJECT
-- Layoffs 2022 Dataset
-- PostgreSQL Version
-- Source: https://www.kaggle.com/datasets/swaptr/layoffs-2022

CREATE SCHEMA IF NOT EXISTS world_layoffs;
SET search_path TO world_layoffs;

-- 1. RAW DATA
-- Import the Kaggle CSV into: world_layoffs.layoffs
SELECT * FROM world_layoffs.layoffs;

-- 2. CREATE STAGING TABLE
DROP TABLE IF EXISTS world_layoffs.layoffs_staging2;
DROP TABLE IF EXISTS world_layoffs.layoffs_staging;

CREATE TABLE world_layoffs.layoffs_staging
(LIKE world_layoffs.layoffs INCLUDING ALL);

INSERT INTO world_layoffs.layoffs_staging
SELECT * FROM world_layoffs.layoffs;

-- 3. IDENTIFY DUPLICATES
SELECT *
FROM (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY company, location, industry,
                            total_laid_off, percentage_laid_off,
                            "date", stage, country,
                            funds_raised_millions
               ORDER BY company
           ) AS row_num
    FROM world_layoffs.layoffs_staging
) duplicates
WHERE row_num > 1;

-- 4. CREATE CLEANING TABLE
CREATE TABLE world_layoffs.layoffs_staging2 (
    company TEXT,
    location TEXT,
    industry TEXT,
    total_laid_off INTEGER,
    percentage_laid_off TEXT,
    "date" TEXT,
    stage TEXT,
    country TEXT,
    funds_raised_millions INTEGER,
    row_num INTEGER
);

INSERT INTO world_layoffs.layoffs_staging2
SELECT company, location, industry, total_laid_off,
       percentage_laid_off, "date", stage, country,
       funds_raised_millions,
       ROW_NUMBER() OVER (
           PARTITION BY company, location, industry,
                        total_laid_off, percentage_laid_off,
                        "date", stage, country,
                        funds_raised_millions
           ORDER BY company
       )
FROM world_layoffs.layoffs_staging;

-- Keep the first occurrence of each duplicate
DELETE FROM world_layoffs.layoffs_staging2
WHERE row_num > 1;

-- 5. STANDARDIZE INDUSTRY
SELECT DISTINCT industry
FROM world_layoffs.layoffs_staging2
ORDER BY industry;

UPDATE world_layoffs.layoffs_staging2
SET industry = NULL
WHERE TRIM(industry) = '';

-- Fill missing industry from another record for the same company
UPDATE world_layoffs.layoffs_staging2 AS t1
SET industry = t2.industry
FROM world_layoffs.layoffs_staging2 AS t2
WHERE t1.company = t2.company
  AND t1.industry IS NULL
  AND t2.industry IS NOT NULL;

-- Standardize crypto industry names
UPDATE world_layoffs.layoffs_staging2
SET industry = 'Crypto'
WHERE industry IN ('Crypto Currency', 'CryptoCurrency');

-- 6. STANDARDIZE COUNTRY
SELECT DISTINCT country
FROM world_layoffs.layoffs_staging2
ORDER BY country;

UPDATE world_layoffs.layoffs_staging2
SET country = TRIM(TRAILING '.' FROM country);

-- 7. CLEAN DATE
-- Convert MM/DD/YYYY text into PostgreSQL DATE
ALTER TABLE world_layoffs.layoffs_staging2
ALTER COLUMN "date" TYPE DATE
USING TO_DATE("date", 'MM/DD/YYYY');

-- 8. CLEAN PERCENTAGE DATA TYPE
ALTER TABLE world_layoffs.layoffs_staging2
ALTER COLUMN percentage_laid_off TYPE NUMERIC
USING NULLIF(TRIM(percentage_laid_off), '')::NUMERIC;

-- 9. CHECK NULL VALUES
SELECT *
FROM world_layoffs.layoffs_staging2
WHERE total_laid_off IS NULL;

SELECT *
FROM world_layoffs.layoffs_staging2
WHERE percentage_laid_off IS NULL;

-- 10. REMOVE UNUSABLE ROWS
-- Rows with neither total layoffs nor layoff percentage
-- contain no usable layoff measurement.
DELETE FROM world_layoffs.layoffs_staging2
WHERE total_laid_off IS NULL
  AND percentage_laid_off IS NULL;

-- 11. REMOVE TEMPORARY COLUMN
ALTER TABLE world_layoffs.layoffs_staging2
DROP COLUMN row_num;

-- 12. FINAL CLEAN DATASET
SELECT *
FROM world_layoffs.layoffs_staging2;

-- 13. FINAL QUALITY CHECKS
SELECT COUNT(*) AS cleaned_rows
FROM world_layoffs.layoffs_staging2;

SELECT
    company, location, industry, total_laid_off,
    percentage_laid_off, "date", stage, country,
    funds_raised_millions, COUNT(*) AS duplicate_count
FROM world_layoffs.layoffs_staging2
GROUP BY company, location, industry, total_laid_off,
         percentage_laid_off, "date", stage, country,
         funds_raised_millions
HAVING COUNT(*) > 1;

SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'world_layoffs'
  AND table_name = 'layoffs_staging2'
ORDER BY ordinal_position;
