# AutoBid — Domo Version

The same AutoBid auction analytics project, rebuilt in **Domo**:
Snowflake data → Domo DataSets → Magic ETL → Beast Modes → Cards → Dashboard.

![Dashboard top](images/domo_dashboard_1.png)
![Top sellers](images/domo_dashboard_2.png)

## 1. Data flow

```
Snowflake (AUTOBID_DEMO.ANALYTICS)
   └─ CSV export (4 tables)
        └─ Domo DataSets: fct_auction_listings, fct_bids, dim_vehicles, dim_dealers
             └─ Magic ETL "AutoBid - Listings Enriched"
                  └─ auction_listings_enriched (2,000 rows x 34 cols, one row per listing)
                       └─ Beast Modes + 6 cards → AutoBid Auction Performance
```

| DataSet | Rows | Grain |
|---|---|---|
| fct_auction_listings | 2,000 | one row per listing |
| fct_bids | 8,691 | one row per bid |
| dim_vehicles | 2,000 | one row per VIN |
| dim_dealers | 50 | one row per dealer |

## 2. Magic ETL design

See [magic_etl_design.md](magic_etl_design.md). Key idea: **bids are grouped
by LISTING_ID before the join**, so the output stays at one row per listing.
This is the Domo version of the LookML fanout fix (symmetric aggregates).

## 3. Beast Modes

See [beast_modes.md](beast_modes.md). All 5 are saved **to the DataSet**, so every
card uses one shared definition instead of copies on each card.

## 4. Dashboard cards

| # | Card | Type | Setup |
|---|---|---|---|
| 1 | Conversion Rate (Last 90 Days) | Single value | Conversion Rate, Last 90 days |
| 2 | GMV (Last 90 Days) | Single value | GMV, Last 90 days |
| 3 | Median Sale Price | Single value | Median Sale Price |
| 4 | Conversion by Channel (Weekly) | Multi-line | X = AUCTION_TS by week, Series = CHANNEL |
| 5 | Median Sale Price by Mileage Tier | Bar | X = MILEAGE_TIER, sorted by tier |
| 6 | Top 10 Sellers by GMV | Mega Table | Dealer, Region, Units, GMV, Conversion; sort GMV desc, limit 10 |

## 5. Reconciliation with Snowflake

| Metric | Snowflake (Dec 20) | Domo (Dec 21) |
|---|---|---|
| Conversion rate, last 90 days | 69.9% | 69.6% |
| GMV, last 90 days | $18.86M | $18.44M |
| Median sale price | $27,421 | $27.42K |

The small gaps come from the **rolling 90-day window**: it moved one day
between runs, so a few listings dropped out. Same logic, same data.

## 6. Notes worth explaining

- **Grain matters for Beast Modes.** A dimension in the label slot of a
  single-value card changes the grain and gives wrong numbers.
- **Last weekly point spikes to 100%** because the current week is partial
  with very few auctions.
- **Mileage tiers look flat** because the data is synthetic.
