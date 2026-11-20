/* ============================================================================
   NASHVILLE HOUSING DATA CLEANING SCRIPT (T-SQL / SQL Server)
   Author: Akason (GitHub: akasonthedata-analyst)
   Purpose: Clean raw housing transaction records and create a Tableau-ready view
   ============================================================================ */

-- 0. Quick check of raw data before cleaning
SELECT TOP 20 * 
FROM NashvilleHousingEstate;


/* ----------------------------------------------------------------------------
   1. STANDARDIZE SALEDATE FORMAT
   Ensures SaleDate is stored cleanly as a DATE type without timestamps.
   ---------------------------------------------------------------------------- */
ALTER TABLE NashvilleHousing
ADD SaleDateConverted DATE;

UPDATE NashvilleHousingEstate
SET SaleDateConverted = CONVERT(DATE, SaleDate);


/* ----------------------------------------------------------------------------
   2. POPULATE MISSING PROPERTY ADDRESSES
   Uses a SELF JOIN on ParcelID to fill NULL PropertyAddress values where the 
   same parcel appears in another transaction row.
   ---------------------------------------------------------------------------- */
UPDATE a
SET PropertyAddress = ISNULL(a.PropertyAddress, b.PropertyAddress)
FROM NashvilleHousing a
JOIN NashvilleHousing b
    ON a.ParcelID = b.ParcelID
    AND a.[UniqueID ] <> b.[UniqueID ] -- Note: check if your column has a trailing space
WHERE a.PropertyAddress IS NULL;


/* ----------------------------------------------------------------------------
   3. SPLIT PROPERTYADDRESS & OWNERADDRESS + CLEAN EXTRA SPACES
   Breaks combined strings into Street, City, and State, and removes double spaces.
   ---------------------------------------------------------------------------- */
-- Add new split columns
ALTER TABLE NashvilleHousingEstate
ADD PropertySplitAddress NVARCHAR(255),
    PropertySplitCity    NVARCHAR(255),
    OwnerSplitAddress    NVARCHAR(255),
    OwnerSplitCity       NVARCHAR(255),
    OwnerSplitState      NVARCHAR(50);

-- Populate Property Address & City (cleaning double spaces with REPLACE)
UPDATE NashvilleHousingEstate
SET PropertySplitAddress = TRIM(REPLACE(SUBSTRING(PropertyAddress, 1, CHARINDEX(',', PropertyAddress) - 1), '  ', ' ')),
    PropertySplitCity    = TRIM(REPLACE(SUBSTRING(PropertyAddress, CHARINDEX(',', PropertyAddress) + 1, LEN(PropertyAddress)), '  ', ' '))
WHERE PropertyAddress IS NOT NULL 
  AND CHARINDEX(',', PropertyAddress) > 0;

-- Populate Owner Address, City, and State using PARSENAME
UPDATE NashvilleHousingEstate
SET OwnerSplitAddress = TRIM(REPLACE(PARSENAME(REPLACE(OwnerAddress, ',', '.'), 3), '  ', ' ')),
    OwnerSplitCity    = TRIM(REPLACE(PARSENAME(REPLACE(OwnerAddress, ',', '.'), 2), '  ', ' ')),
    OwnerSplitState   = TRIM(REPLACE(PARSENAME(REPLACE(OwnerAddress, ',', '.'), 1), '  ', ' '))
WHERE OwnerAddress IS NOT NULL;


/* ----------------------------------------------------------------------------
   4. STANDARDIZE 'SOLDASVACANT' ('Y'/'N' -> 'Yes'/'No')
   ---------------------------------------------------------------------------- */
UPDATE NashvilleHousingEstate
SET SoldAsVacant = CASE 
    WHEN UPPER(TRIM(SoldAsVacant)) = 'Y' THEN 'Yes'
    WHEN UPPER(TRIM(SoldAsVacant)) = 'N' THEN 'No'
    ELSE TRIM(SoldAsVacant)
END;


/* ----------------------------------------------------------------------------
   5. FIX FORMATTING ERRORS & MERGE DUPLICATE CATEGORIES IN 'LANDUSE'
   Fixes hidden line breaks/typos (GREENBELT/RES) and merges vacant land labels.
   ---------------------------------------------------------------------------- */
UPDATE NashvilleHousingEstate
SET LandUse = CASE
    WHEN LandUse LIKE '%GREENBELT%' OR LandUse LIKE '%GRRENBELT%' THEN 'GREENBELT/RES'
    WHEN UPPER(TRIM(LandUse)) = 'VACANT RES LAND' THEN 'VACANT RESIDENTIAL LAND'
    WHEN UPPER(TRIM(LandUse)) = 'CONDO' THEN 'RESIDENTIAL CONDO'
    ELSE TRIM(LandUse)
END;


/* ----------------------------------------------------------------------------
   6. REMOVE TRUE DUPLICATE TRANSACTION ROWS
   Removes duplicate entries sharing the same ParcelID, Address, Price, Date, 
   and LegalReference while keeping legitimate property resales over time.
   ---------------------------------------------------------------------------- */
WITH RowNumCTE AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY ParcelID,
                         PropertyAddress,
                         SalePrice,
                         SaleDateConverted,
                         LegalReference
            ORDER BY [UniqueID ]
        ) AS row_num
    FROM NashvilleHousingEstate
)
DELETE
FROM RowNumCTE
WHERE row_num > 1;


/* ----------------------------------------------------------------------------
   7. CREATE CLEAN TABLEAU-READY VIEW (WITH BULK-SALE & RESALE FLAGS)
   - Flags bulk multi-parcel deals (same LegalReference + SaleDate) so they don't 
     distort single-home average prices in Tableau.
   - Calculates price-to-assessed-value ratio for investment analysis.
   ---------------------------------------------------------------------------- */
GO
CREATE OR ALTER VIEW vw_NashvilleHousingEstate_Cleaned AS
WITH BulkCheck AS (
    SELECT 
        LegalReference,
        SaleDateConverted,
        COUNT(*) AS ParcelsInTransaction
    FROM NashvilleHousingEstate
    GROUP BY LegalReference, SaleDateConverted
)
SELECT 
    h.[UniqueID ] AS UniqueID,
    h.ParcelID,
    h.LandUse,
    h.PropertySplitAddress AS PropertyAddress,
    h.PropertySplitCity    AS PropertyCity,
    h.SaleDateConverted    AS SaleDate,
    YEAR(h.SaleDateConverted)  AS SaleYear,
    MONTH(h.SaleDateConverted) AS SaleMonth,
    h.SalePrice,
    h.LegalReference,
    h.SoldAsVacant,
    -- Flag multi-parcel bulk deals (Issue #6)
    CASE 
        WHEN b.ParcelsInTransaction > 1 THEN 'Bulk / Multi-Parcel Sale'
        ELSE 'Single Property Sale'
    END AS TransactionType,
    b.ParcelsInTransaction,
    -- Property & Valuation Metrics
    h.OwnerName,
    h.OwnerSplitAddress AS OwnerAddress,
    h.OwnerSplitCity    AS OwnerCity,
    h.OwnerSplitState   AS OwnerState,
    h.Acreage,
    h.TaxDistrict,
    h.LandValue,
    h.BuildingValue,
    h.TotalValue AS AssessedTotalValue,
    -- Deal Valuation Ratio (>1 means sold above tax appraisal; <1 means potential discount)
    CASE 
        WHEN h.TotalValue > 0 AND b.ParcelsInTransaction = 1 
        THEN ROUND(CAST(h.SalePrice AS FLOAT) / h.TotalValue, 2)
        ELSE NULL 
    END AS PriceToAssessedRatio,
    h.YearBuilt,
    h.Bedrooms,
    h.FullBath,
    h.HalfBath
FROM NashvilleHousingEstate h
LEFT JOIN BulkCheck b
    ON h.LegalReference = b.LegalReference
    AND h.SaleDateConverted = b.SaleDateConverted;
GO

-- Verify final clean output
SELECT TOP 50 * 
FROM vw_NashvilleHousingEstate_Cleaned;
