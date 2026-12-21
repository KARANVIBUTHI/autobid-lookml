# Magic ETL: "AutoBid - Listings Enriched"

```
fct_bids ─► Group By (LISTING_ID) ───────────────────────────────┐
                                                                  │
fct_auction_listings ─► Join 1 ─► Join 2 ─► Join 3 ◄─────────────┘
                          ▲          ▲         │
                   dim_vehicles  dim_dealers   ▼
                                          Add Formula ─► auction_listings_enriched
```

| Step | Tile | Setting |
|---|---|---|
| 1 | Group By on fct_bids | by LISTING_ID: BID_COUNT = Count, UNIQUE_BIDDERS = Count Distinct bidder, TOP_BID = Max bid amount |
| 2 | Join 1 | listings LEFT OUTER dim_vehicles on VIN (drop right VIN and batch columns) |
| 3 | Join 2 | LEFT OUTER dim_dealers on SELLER_DEALER_ID = DEALER_ID |
| 4 | Join 3 | LEFT OUTER Group By output on LISTING_ID (drop right LISTING_ID) |
| 5 | Add Formula | IS_SOLD, IS_ELIGIBLE, DAYS_TO_SELL, MILEAGE_TIER |
| 6 | Output | auction_listings_enriched (2,000 rows, 34 columns) |

Trigger: runs when **all input DataSets have updated**.

## Why Group By before the join
Joining raw bids to listings would repeat each listing once per bid, which
inflates GMV (4.5x in the Snowflake test). Aggregating bids to one row per
listing first keeps the grain safe.

## Add Formula
```
IS_SOLD      = CASE WHEN `STATUS` = 'sold' THEN 1 ELSE 0 END
IS_ELIGIBLE  = CASE WHEN `STATUS` <> 'cancelled' THEN 1 ELSE 0 END
DAYS_TO_SELL = DATEDIFF(`AUCTION_TS`, `LISTED_TS`)
MILEAGE_TIER = CASE WHEN `MILEAGE` < 30000  THEN '1. <30k'
                    WHEN `MILEAGE` < 60000  THEN '2. 30-60k'
                    WHEN `MILEAGE` < 100000 THEN '3. 60-100k'
                    WHEN `MILEAGE` < 150000 THEN '4. 100-150k'
                    ELSE '5. 150k+' END
```
