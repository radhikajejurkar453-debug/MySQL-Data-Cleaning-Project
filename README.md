Global Layoffs Data Cleaning (MySQL)
Project Overview
This project cleans a global layoffs dataset using MySQL. The workflow focuses on preparing raw data for analysis by identifying duplicate records, standardizing inconsistent values, handling missing data, converting date values, and removing a temporary helper column.
Tools Used
- MySQL
- MySQL Workbench (for running and inspecting SQL queries)
Dataset
The SQL script assumes that the raw dataset has already been imported into a database named world_layoffs, in a table named layoffs.

Expected source columns:
- company
- location
- industry
- total_laid_off
- percentage_laid_off
- date
- stage
- country
- funds_raised_millions
Data Cleaning Workflow
1. Create a staging table — make a working copy of the raw layoffs table.
2. Identify duplicates — use ROW_NUMBER() with PARTITION BY to number records with matching values.
3. Remove duplicates — keep the first row in each duplicate group and delete rows with row_num > 1.
4. Standardize text — trim company-name spaces, standardize Crypto industry labels, and remove trailing full stops from country names.
5. Convert dates — use STR_TO_DATE() to convert text dates into MySQL DATE values.
6. Handle missing industry values — convert blank strings to NULL, inspect possible replacements using a self join, and fill missing values when the company has a consistent industry.
7. Handle missing layoff measurements — review and remove rows where both total_laid_off and percentage_laid_off are NULL.
8. Remove the helper column — drop row_num after duplicate removal.
9. Validate the cleaned table — inspect the final records, row count, and table structure.
Files
- data_cleaning.sql — SQL script containing the cleaning workflow.
How to Run
1. Import the raw dataset into MySQL.
2. Make sure the database is named world_layoffs and the raw table is named layoffs.
3. Open data_cleaning.sql in MySQL Workbench.
4. Review the assumptions and validation queries in the script.
5. Execute the script in order.
Important Notes
- The script drops and recreates layoffs_staging and layoffs_cleaned. Do not use those names for tables containing work you need to preserve.
- The date conversion assumes the source text format is MM/DD/YYYY. Inspect the conversion preview and invalid-date check before running the update.
- The self-join industry update assumes that a company has a consistent industry. Review the conflicting-industry query before running that update.
- Rows with both layoff measurements missing are deleted in this workflow. Review the selected records and count before executing the DELETE.
- The script requires MySQL 8.0 or later for the ROW_NUMBER() window function and common table expressions.
Skills Demonstrated
- SQL data retrieval and filtering
- Table creation and staging
- Common Table Expressions (CTEs)
- Window functions (ROW_NUMBER)
- Duplicate detection and removal
- String functions (TRIM)
- Pattern matching (LIKE)
- Date conversion (STR_TO_DATE)
- UPDATE, DELETE, and ALTER TABLE
- Self joins
- Handling NULL and blank values
- Data validation
