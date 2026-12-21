# How to explain this project (2-minute version)

**What it is**
"I built a LookML project on Snowflake for a used-car auction marketplace called AutoBid.
The grain is one row per auction run, with bids, vehicles and dealers joined around it."

**Why I built it this way**
"At Citi I saw conversion rate show three different numbers on three Domo cards, because the
Beast Mode had been duplicated. So here, conversion is defined once in the listings view,
sold over non-cancelled, and every tile reuses that same measure. It's in Git, so any change
goes through a branch and a review."

**The technical part they will probe**
- *Fanout:* "Bids is one-to-many with listings. If you join that in plain SQL, GMV gets
  multiplied by the bid count. Because every view has a primary key, Looker applies symmetric
  aggregates and the sum stays correct. I kept a SQL check that shows the inflated number."
- *Median:* "Sale price is skewed by a few high-end units, so I show median next to average."
- *PDT:* "The dealer 30-day rollup is a persistent derived table tied to a datagroup, so it
  rebuilds only after the nightly load, not on every query."
- *Reuse:* "Dealers is one view joined twice, as seller and as buyer, using `from:`."
- *Validation:* "Before I trust a dashboard, I reconcile it against raw SQL for the same window."

**If asked what you'd add next**
"Row-level access filters per region, a dbt layer upstream with tests on status and VIN,
and LookML data tests for the conversion measure."

## Likely questions
| Question | Point to make |
|---|---|
| Why LookML over plain SQL? | One definition, reusable, versioned, no copy-paste metrics |
| What's a symmetric aggregate? | Looker uses primary keys to sum each row only once across a fanout join |
| What does `relationship` do? | Tells Looker the join cardinality so it knows when fanout can happen |
| How do you deploy? | Dev mode → validate → commit → PR on GitHub → deploy to production |
| How do you keep it fast? | `always_filter`, PDTs, datagroup caching |
