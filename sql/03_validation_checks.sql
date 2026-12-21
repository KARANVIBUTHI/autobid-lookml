-- Reconcile: Looker numbers vs raw SQL
-- Same 90-day window as dashboard
USE WAREHOUSE COMPUTE_WH;
USE SCHEMA AUTOBID_DEMO.ANALYTICS;

WITH l AS (
  SELECT *
  FROM fct_auction_listings
  WHERE auction_ts >= DATEADD(day, -90, CURRENT_DATE)
),
-- Correct numbers, listing grain
truth AS (
  SELECT COUNT_IF(status = 'sold')                                   AS units_sold,
         COUNT_IF(status <> 'cancelled')                             AS eligible_listings,
         ROUND(COUNT_IF(status = 'sold')
               / NULLIF(COUNT_IF(status <> 'cancelled'), 0) * 100, 1) AS conversion_pct,
         ROUND(SUM(IFF(status = 'sold', sale_price, 0)), 0)          AS gmv,
         ROUND(MEDIAN(IFF(status = 'sold', sale_price, NULL)), 0)    AS median_sale_price,
         ROUND(AVG(IFF(status = 'sold', sale_price, NULL)), 0)       AS avg_sale_price
  FROM l
),
-- Naive join: GMV fans out
fanout AS (
  SELECT ROUND(SUM(l.sale_price), 0) AS inflated_gmv
  FROM l
  JOIN fct_bids b ON b.listing_id = l.listing_id
  WHERE l.status = 'sold'
),
-- Orphans: listings missing vehicle
orphans AS (
  SELECT COUNT(*) AS orphan_listings
  FROM fct_auction_listings f
  LEFT JOIN dim_vehicles v ON v.vin = f.vin
  WHERE v.vin IS NULL
)
SELECT t.*,
       f.inflated_gmv,
       ROUND(f.inflated_gmv / NULLIF(t.gmv, 0), 1) AS fanout_multiplier,
       o.orphan_listings
FROM truth t, fanout f, orphans o;
