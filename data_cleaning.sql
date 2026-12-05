-- ============================================================
-- DATA CLEANING PROJECT: GLOBAL LAYOFFS DATASET
-- Database: world_layoffs
-- Purpose:
--   1. Create a staging copy of the raw layoffs table
--   2. Identify and remove duplicate records
--   3. Standardize text and date values
--   4. Handle missing industry and layoff values
--   5. Remove the temporary row-number column
--
-- IMPORTANT:
--   - This script assumes the raw table is named `layoffs`.
--   - It assumes `date` values are stored as text in MM/DD/YYYY format.
--   - Review the validation queries before running UPDATE or DELETE steps.
--   - DROP TABLE statements below recreate the two working tables.
-- ============================================================

USE world_layoffs;

-- ------------------------------------------------------------
-- 1. CREATE A STAGING TABLE
-- ------------------------------------------------------------

DROP TABLE IF EXISTS layoffs_staging;

CREATE TABLE layoffs_staging
LIKE layoffs;

INSERT INTO layoffs_staging
SELECT *
FROM layoffs;

-- Optional: inspect the copied data
SELECT *
FROM layoffs_staging;


-- ------------------------------------------------------------
-- 2. IDENTIFY DUPLICATES
-- ------------------------------------------------------------

WITH duplicate_cte AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY
                company,
                location,
                industry,
                total_laid_off,
                percentage_laid_off,
                `date`,
                stage,
                country,
                funds_raised_millions
        ) AS row_num
    FROM layoffs_staging
)
SELECT *
FROM duplicate_cte
WHERE row_num > 1;


-- ------------------------------------------------------------
-- 3. CREATE A CLEANING TABLE WITH A TEMPORARY ROW NUMBER
-- ------------------------------------------------------------

DROP TABLE IF EXISTS layoffs_cleaned;

CREATE TABLE layoffs_cleaned
LIKE layoffs_staging;

ALTER TABLE layoffs_cleaned
ADD COLUMN row_num INT;

INSERT INTO layoffs_cleaned (
    company,
    location,
    industry,
    total_laid_off,
    percentage_laid_off,
    `date`,
    stage,
    country,
    funds_raised_millions,
    row_num
)
SELECT
    company,
    location,
    industry,
    total_laid_off,
    percentage_laid_off,
    `date`,
    stage,
    country,
    funds_raised_millions,
    ROW_NUMBER() OVER (
        PARTITION BY
            company,
            location,
            industry,
            total_laid_off,
            percentage_laid_off,
            `date`,
            stage,
            country,
            funds_raised_millions
    ) AS row_num
FROM layoffs_staging;

-- Inspect the row numbers
SELECT *
FROM layoffs_cleaned
ORDER BY company, row_num;

-- Delete duplicate rows; row_num = 1 keeps one copy
DELETE FROM layoffs_cleaned
WHERE row_num > 1;

-- Verify that no duplicate-numbered rows remain
SELECT *
FROM layoffs_cleaned
WHERE row_num > 1;


-- ------------------------------------------------------------
-- 4. STANDARDIZE TEXT VALUES
-- ------------------------------------------------------------

-- Remove leading and trailing spaces from company names
SELECT DISTINCT TRIM(company)
FROM layoffs_cleaned;

SELECT
    company AS original_company,
    TRIM(company) AS cleaned_company
FROM layoffs_cleaned;

UPDATE layoffs_cleaned
SET company = TRIM(company);

-- Inspect distinct industry values
SELECT DISTINCT industry
FROM layoffs_cleaned
ORDER BY industry;

-- Standardize industry values beginning with "Crypto"
SELECT *
FROM layoffs_cleaned
WHERE industry LIKE 'Crypto%';

UPDATE layoffs_cleaned
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';

-- Inspect distinct locations
SELECT DISTINCT location
FROM layoffs_cleaned
ORDER BY location;

-- Remove trailing full stops from country names
SELECT
    country AS original_country,
    TRIM(TRAILING '.' FROM country) AS cleaned_country
FROM layoffs_cleaned;

UPDATE layoffs_cleaned
SET country = TRIM(TRAILING '.' FROM country);


-- ------------------------------------------------------------
-- 5. CONVERT THE DATE COLUMN
-- ------------------------------------------------------------

-- Preview the text-to-date conversion
SELECT
    `date` AS original_date,
    STR_TO_DATE(`date`, '%m/%d/%Y') AS converted_date
FROM layoffs_cleaned;

-- Check values that do not match the expected date format
SELECT `date`
FROM layoffs_cleaned
WHERE `date` IS NOT NULL
  AND STR_TO_DATE(`date`, '%m/%d/%Y') IS NULL;

-- Convert the text values to MySQL date values
UPDATE layoffs_cleaned
SET `date` = STR_TO_DATE(`date`, '%m/%d/%Y');

-- Change the column's data type from its original type to DATE
ALTER TABLE layoffs_cleaned
MODIFY COLUMN `date` DATE;


-- ------------------------------------------------------------
-- 6. HANDLE MISSING INDUSTRY VALUES
-- ------------------------------------------------------------

-- Inspect missing or blank industry values
SELECT *
FROM layoffs_cleaned
WHERE industry IS NULL
   OR TRIM(industry) = '';

-- Convert empty strings and whitespace-only values to NULL
UPDATE layoffs_cleaned
SET industry = NULL
WHERE TRIM(industry) = '';

-- Inspect records for a company that may have another industry value
SELECT *
FROM layoffs_cleaned
WHERE company = 'Airbnb';

-- Find possible industry values from another row for the same company
SELECT
    t1.company,
    t1.industry AS missing_industry,
    t2.industry AS possible_replacement
FROM layoffs_cleaned AS t1
JOIN layoffs_cleaned AS t2
    ON t1.company = t2.company
WHERE t1.industry IS NULL
  AND t2.industry IS NOT NULL
  AND TRIM(t2.industry) <> '';

-- IMPORTANT:
-- Before the UPDATE below, check that each company has only one
-- distinct non-NULL industry. If a company has conflicting industries,
-- decide the correct value before filling its missing records.

SELECT
    company,
    COUNT(DISTINCT industry) AS industry_count
FROM layoffs_cleaned
WHERE industry IS NOT NULL
  AND TRIM(industry) <> ''
GROUP BY company
HAVING COUNT(DISTINCT industry) > 1;

-- Fill missing industry values from another row for the same company.
-- Run this only after reviewing the conflicting-industry check above.
UPDATE layoffs_cleaned AS t1
JOIN layoffs_cleaned AS t2
    ON t1.company = t2.company
SET t1.industry = t2.industry
WHERE t1.industry IS NULL
  AND t2.industry IS NOT NULL
  AND TRIM(t2.industry) <> '';

-- Check industry values that remain missing
SELECT *
FROM layoffs_cleaned
WHERE industry IS NULL;


-- ------------------------------------------------------------
-- 7. HANDLE RECORDS WITH BOTH LAYOFF MEASUREMENTS MISSING
-- ------------------------------------------------------------

-- Review records where both values are missing
SELECT *
FROM layoffs_cleaned
WHERE total_laid_off IS NULL
  AND percentage_laid_off IS NULL;

-- Count the records before deleting them
SELECT COUNT(*) AS records_to_delete
FROM layoffs_cleaned
WHERE total_laid_off IS NULL
  AND percentage_laid_off IS NULL;

-- Delete records where both layoff measurements are missing
DELETE FROM layoffs_cleaned
WHERE total_laid_off IS NULL
  AND percentage_laid_off IS NULL;


-- ------------------------------------------------------------
-- 8. REMOVE THE TEMPORARY ROW NUMBER COLUMN
-- ------------------------------------------------------------

ALTER TABLE layoffs_cleaned
DROP COLUMN row_num;


-- ------------------------------------------------------------
-- 9. FINAL VALIDATION
-- ------------------------------------------------------------

SELECT *
FROM layoffs_cleaned;

-- Check final row count
SELECT COUNT(*) AS final_row_count
FROM layoffs_cleaned;

-- Check final table structure
DESCRIBE layoffs_cleaned;
