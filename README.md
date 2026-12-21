# AutoBid Auctions: LookML Semantic Layer Project

A Looker (LookML) project for a dealer-to-dealer used-vehicle auction marketplace,
called AutoBid. It models auction listings, bids, vehicles and
dealers on Snowflake and publishes one governed **conversion (sell-through) rate**,
plus GMV, median sale price, fee revenue and days-to-sell, to an executive dashboard.

## Dashboard preview
Live Streamlit dashboard running inside Snowflake on the same tables (`streamlit/streamlit_app.py`).
It mirrors the LookML dashboard: one conversion definition, the KPIs, charts, and the fanout proof.

![KPIs and charts](images/dashboard_1.png)
![Fanout check and top sellers](images/dashboard_2.png)

## Why this project exists
At Citi, the same conversion rate showed three different values on three Domo cards,
because people had copied the Beast Mode instead of editing the main one (one copy
excluded cancelled offers). This project fixes that at the design level: the metric is
defined **once** in the semantic layer, version-controlled in Git, and every dashboard
reuses it.

## Architecture
```
Snowflake (ANALYTICS schema, built by dbt / sql/ scripts)
   │  dim_dealers, dim_vehicles, fct_auction_listings, fct_bids
   ▼
LookML semantic layer (this repo, Git-versioned)
   │  views → explore "listings" → measures
   ▼
Looker dashboard: AutoBid Auction Performance
```

## Repo structure
| Path | What it does |
|---|---|
| `manifest.lkml` | Project name + `SCHEMA` constant, so you change the schema in one place |
| `models/autobid.model.lkml` | Connection, datagroup (cache refresh), and the `listings` explore with all joins |
| `views/listings.view.lkml` | Fact view, one row per auction run. Owns the conversion definition |
| `views/bids.view.lkml` | Bid-level view: bid count, unique bidders, bids per listing |
| `views/vehicles.view.lkml` | Make, model, mileage tier, condition grade, vehicle age |
| `views/dealers.view.lkml` | Dealer attributes, reused as both seller and buyer |
| `views/dealer_monthly_facts.view.lkml` | PDT: 30-day seller rollup and seller segment |
| `dashboards/auction_performance.dashboard.lookml` | LookML dashboard: KPI tiles, weekly trend by channel, price by mileage |
| `sql/01_create_tables.sql` | Snowflake DDL |
| `sql/02_sample_data.sql` | Synthetic demo data |
| `sql/03_validation_checks.sql` | Reconciliation queries: Looker numbers vs raw SQL |
| `streamlit/streamlit_app.py` | Streamlit-in-Snowflake dashboard (KPIs, charts, fanout proof) |
| `docs/interview_walkthrough.md` | How to explain the project in an interview |

## Key metrics (defined once in `listings`)
| Measure | Definition |
|---|---|
| Conversion rate | sold listings ÷ non-cancelled listings |
| GMV | sum of sale_price where sold |
| Avg / Median sale price | average and median of sale_price where sold |
| Fee revenue | buyer_fee + seller_fee where sold |
| Avg days to sell | auction date − listed date, sold only |
| Bids per listing | bid count ÷ listing count |

## LookML concepts it shows
- **Semantic layer:** business logic lives in LookML, not in each dashboard.
- **Reusable, modular views:** `dealers` is joined twice using `from:` (sellers, buyers).
- **Fanout and symmetric aggregates:** `bids` is `one_to_many`. Since every view has a
  `primary_key`, Looker uses symmetric aggregates, so GMV doesn't inflate when bids are
  joined. `sql/03_validation_checks.sql` shows the inflated number a naive SQL join gives.
- **Median:** `type: median` alongside the average, so a few expensive exotic cars don't skew price.
- **Tiers and pivoting:** `mileage_tier` buckets, and channel pivoted on the weekly trend.
- **PDT + datagroup:** `dealer_monthly_facts` rebuilds only after the nightly ETL load.
- **Guardrails:** `always_filter` of 90 days keeps queries cheap.
- **Git version control:** every change goes through a dev branch and a pull request.

---

## Setup and deployment

### 1. Push to GitHub
```bash
cd autobid_lookml
git init
git add .
git commit -m "Initial LookML project: AutoBid auction semantic layer"
git branch -M main
# Create an empty repo named autobid-lookml on github.com first, then:
git remote add origin https://github.com/<your-username>/autobid-lookml.git
git push -u origin main
```
Or with the GitHub CLI: `gh repo create autobid-lookml --public --source=. --push`

### 2. Load data in Snowflake
Run, in order: `sql/01_create_tables.sql` → `sql/02_sample_data.sql`.

### 3. Connect Looker (optional, needs a Looker instance or trial)
1. **Admin → Connections → Add Connection**: name it `snowflake_prod`, dialect Snowflake,
   database `AUTOBID_DEMO`, schema `ANALYTICS`. Tick *Persistent Derived Tables* and give it a scratch schema.
2. **Develop → turn on Development Mode → Projects → New LookML Project**: name it
   `autobid_auctions`, choose *Blank Project*.
3. In the project, **Configure Git** → paste the GitHub repo URL → add the deploy key
   Looker shows you to GitHub (**Repo → Settings → Deploy keys**, tick *Allow write access*).
4. **Pull from remote** → **Validate LookML** → **Commit & Push** → **Deploy to Production**.
5. Open **Explore → Auction Performance**, or the dashboard *AutoBid Auction Performance*.

### 4. Validate
Run `sql/03_validation_checks.sql` and compare it with the dashboard tiles (same 90-day window).
Conversion, GMV and median should match exactly.

---

## Results (Snowflake run, Dec 2026, last 90 days)
Data generated with `sql/02_sample_data.sql` (random, so a re-run gives slightly different values).
Numbers from `sql/03_validation_checks.sql`:

| Check | Value |
|---|---|
| Units sold / eligible listings | 682 / 976 |
| Conversion rate | 69.9% |
| GMV (correct, listing grain) | $18,855,672 |
| Median / average sale price | $27,421 / $27,648 |
| **GMV from a naive join with bids** | **$85,589,507** |
| **Fanout multiplier** | **4.5x** |
| Orphan listings (no vehicle) | 0 |

**What this proves:** joining `fct_bids` (one-to-many) in plain SQL overstates GMV by about 4.5x.
In the LookML model, every view has a `primary_key` and the join is declared `one_to_many`,
so Looker applies symmetric aggregates and GMV stays at the correct listing-grain value.
