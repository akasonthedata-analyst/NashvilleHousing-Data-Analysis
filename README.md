<img width="1828" height="779" alt="Dashboard 1 (1)" src="https://github.com/user-attachments/assets/5796f29a-5a2e-416c-85e3-20c1a256d714" />
# 🏠 Nashville Housing Market: Data Cleaning & Real Estate Investment Analysis

**Tools Used:** SQL Server (T-SQL) • Microsoft Excel • Tableau Public  
**Author:** Akason | [Tableau Public Portfolio](https://tableau.com)  
**🔗 Live Interactive Dashboard:** [View Dashboard on Tableau Public](https://public.tableau.com/app/profile/praise.nwaibe/viz/NashvilleRealEstateMarketAnalysis20132016/Dashboard1)

---

## 📌 Project Overview
Raw real estate transaction records are rarely ready for business reporting out of the box. In this end-to-end data analysis project, I cleaned and transformed **56,374 raw property sales records** from Nashville, Tennessee (`2013–2016`) using **T-SQL**, then built an interactive **Tableau dashboard** to uncover pricing trends, undervalued neighborhoods, and property-flipping opportunities.

---

## 🎯 Business Questions Answered
1. **Market Trajectory:** How did sales volume and median property prices evolve across Nashville between 2013 and 2016?
2. **City Valuation:** Which cities and tax districts (e.g., Nashville, Madison, Goodlettsville, Old Hickory, Brentwood) commanded the highest prices vs. tax appraisals?
3. **Deal Hotspots:** Where are single-family homes and vacant land deals selling significantly above or below their tax-assessed `TotalValue` (`LandValue + BuildingValue`)?
4. **Property Mix:** How do single-family homes compare to condos, duplexes, and vacant residential land in transaction volume and median sale price?

---

## 🧹 Data Cleaning & Transformation (T-SQL)
Before analyzing the data, I audited the raw table and resolved **7 critical data-quality issues** in SQL Server:

1. **Standardized Date Formats:** Converted raw text date strings into a clean `DATE` data type (`SaleDateConverted`) and extracted `SaleYear` and `SaleMonth` for time-series filtering.
2. **Imputed Missing Property Addresses:** Used a `SELF JOIN` on `ParcelID` to populate `NULL` `PropertyAddress` fields from matching parcel transactions.
3. **Parsed & Normalized Addresses:** Split combined `PropertyAddress` and `OwnerAddress` strings into distinct **Street, City, and State** columns using `SUBSTRING`, `CHARINDEX`, and `PARSENAME`, while stripping irregular double spaces with `TRIM()` and `REPLACE()`.
4. **Standardized Categorical Flags:** Unified inconsistent `SoldAsVacant` entries (`"Y"`, `"N"`, `"Yes"`, `"No"`) into clean `"Yes"` / `"No"` labels using `CASE WHEN`.
5. **Cleaned `LandUse` Labels & Line Breaks:** Removed hidden carriage-return characters/typos (e.g., `GREENBELT/RES_x000D_GRRENBELT/RES`) and consolidated duplicate categories (`VACANT RES LAND` → `VACANT RESIDENTIAL LAND`, `CONDO` → `RESIDENTIAL CONDO`).
6. **Deduplicated Transaction Records:** Applied a CTE with `ROW_NUMBER()` partitioned by `ParcelID`, `PropertyAddress`, `SalePrice`, `SaleDate`, and `LegalReference` to remove exact duplicate rows while preserving genuine repeat sales over time.
7. **Flagged Multi-Parcel Bulk Deals:** Created a SQL view (`vw_NashvilleHousing_Cleaned`) using a `GROUP BY` on `LegalReference` and `SaleDate` to separate **Bulk / Multi-Parcel Sales** (such as multi-lot subdivision purchases sharing one total deed price) from **Single Property Sales**, preventing distorted average price calculations.

---

## 📊 Key Analytical Insights
* **Sustained Market Appreciation (2013–2016):** Median single-property sale prices climbed steadily from **~\$155K in 2013 to ~\$235K in 2016**, alongside consistent spring/summer seasonal transaction spikes.
* **Property Mix Dominance:** **Single-Family homes** (34,000+ sales, **\$209,000** median) and **Residential Condos** (14,000+ sales, **\$215,000** median) accounted for the overwhelming majority of market volume, while **Vacant Residential Land** traded at a **\$73,867** median entry price.
* **City Appraisal Markups:** Core Nashville (`~1.15x` ratio), Bellevue, and Nolensville consistently traded above tax-assessed values, whereas suburbs like Madison and Goodlettsville offered lower price-to-assessed ratios (`~0.95x–1.05x`) for value-oriented investors.

---

## 📁 Repository Structure
```text
├── Nashville Housing Estate Data.xlsx   # Raw dataset
├── Nashville_Data_Cleaning.sql          # Complete T-SQL cleaning & view creation script
└── README.md                            # Project documentation, live dashboard link & findings
```
