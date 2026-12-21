-- Reconcile Looker vs raw SQL
-- Numbers must match the dashboard
USE SCHEMA AUTOBID_DEMO.ANALYTICS;

-- Conversion: sold / non-cancelled
SELECT COUNT_IF(status = 'sold') / NULLIF(COUNT_IF(status <> 'cancelled'), 0) AS conversion_rate,
       SUM(IFF(status = 'sold', sale_price, 0))  AS gmv,
       MEDIAN(IFF(status = 'sold', sale_price, NULL)) AS median_sale_price
FROM fct_auction_listings
WHERE auction_ts >= DATEADD(day, -90, CURRENT_DATE);

-- Fanout proof: naive join inflates GMV
SELECT SUM(l.sale_price) AS inflated_gmv
FROM fct_auction_listings l
JOIN fct_bids b ON b.listing_id = l.listing_id
WHERE l.status = 'sold';

-- Orphan check: listings without vehicle
SELECT COUNT(*) AS orphan_listings
FROM fct_auction_listings l
LEFT JOIN dim_vehicles v ON v.vin = l.vin
WHERE v.vin IS NULL;
