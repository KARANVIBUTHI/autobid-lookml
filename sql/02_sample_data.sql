-- Synthetic demo data generator
-- 50 dealers, 2000 vehicles/listings
USE WAREHOUSE COMPUTE_WH;
USE SCHEMA AUTOBID_DEMO.ANALYTICS;

-- Dealers
INSERT INTO dim_dealers
SELECT 'D' || LPAD(SEQ4(), 3, '0'),
       'Dealer ' || SEQ4(),
       ARRAY_CONSTRUCT('franchise','independent','commercial')[UNIFORM(0,2,RANDOM())]::STRING,
       ARRAY_CONSTRUCT('Midwest','South','West','Northeast')[UNIFORM(0,3,RANDOM())]::STRING,
       ARRAY_CONSTRUCT('OH','TN','TX','CA','NY','IL')[UNIFORM(0,5,RANDOM())]::STRING
FROM TABLE(GENERATOR(ROWCOUNT => 50));

-- Vehicles
INSERT INTO dim_vehicles
SELECT 'VIN' || LPAD(SEQ4(), 6, '0'),
       ARRAY_CONSTRUCT('Toyota','Ford','Honda','Chevrolet','Lexus')[UNIFORM(0,4,RANDOM())]::STRING,
       ARRAY_CONSTRUCT('Sedan','SUV','Truck','Coupe')[UNIFORM(0,3,RANDOM())]::STRING,
       UNIFORM(2012, 2025, RANDOM()),
       UNIFORM(5000, 180000, RANDOM()),
       UNIFORM(10, 50, RANDOM()) / 10
FROM TABLE(GENERATOR(ROWCOUNT => 2000));

-- Listings: ~65% sold, ~5% cancelled
INSERT INTO fct_auction_listings
  (listing_id, vin, seller_dealer_id, buyer_dealer_id, listed_ts, auction_ts,
   channel, status, floor_price, sale_price, buyer_fee, seller_fee)
WITH base AS (
  SELECT SEQ4() AS n,
         UNIFORM(1,100,RANDOM()) AS r,
         DATEADD(day, -UNIFORM(0,180,RANDOM()), CURRENT_DATE) AS a_ts,
         UNIFORM(5000, 45000, RANDOM()) AS floor_p
  FROM TABLE(GENERATOR(ROWCOUNT => 2000))
)
SELECT 'L' || LPAD(n, 6, '0'),
       'VIN' || LPAD(n, 6, '0'),
       'D' || LPAD(UNIFORM(0,49,RANDOM()), 3, '0'),
       IFF(r <= 65, 'D' || LPAD(UNIFORM(0,49,RANDOM()), 3, '0'), NULL),
       DATEADD(day, -UNIFORM(1,20,RANDOM()), a_ts),
       a_ts,
       ARRAY_CONSTRUCT('online','simulcast','physical')[UNIFORM(0,2,RANDOM())]::STRING,
       CASE WHEN r <= 65 THEN 'sold' WHEN r <= 95 THEN 'no_sale' ELSE 'cancelled' END,
       floor_p,
       IFF(r <= 65, floor_p * UNIFORM(100,120,RANDOM()) / 100, NULL),
       IFF(r <= 65, 250, 0),
       IFF(r <= 65, 150, 0)
FROM base;

-- Bids: 1 to 8 per non-cancelled listing
INSERT INTO fct_bids
WITH l AS (
  SELECT listing_id, floor_price, auction_ts,
         UNIFORM(1, 8, RANDOM()) AS n_bids
  FROM fct_auction_listings
  WHERE status <> 'cancelled'
),
g AS (
  SELECT SEQ4() + 1 AS k
  FROM TABLE(GENERATOR(ROWCOUNT => 8))
)
SELECT 'B' || l.listing_id || '_' || g.k,
       l.listing_id,
       'D' || LPAD(UNIFORM(0,49,RANDOM()), 3, '0'),
       l.floor_price * (0.9 + g.k * 0.02),
       DATEADD(minute, g.k, l.auction_ts)
FROM l
JOIN g ON g.k <= l.n_bids;

-- Quick check
SELECT status, COUNT(*) AS listings
FROM fct_auction_listings
GROUP BY 1
ORDER BY 2 DESC;
