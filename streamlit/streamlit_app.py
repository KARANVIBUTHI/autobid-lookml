# AutoBid Auction Performance dashboard
# Same KPIs as LookML dashboard
import os
import streamlit as st

st.set_page_config(page_title="AutoBid Auction Performance", layout="wide")

# Connect same way as template
conn = st.connection("snowflake", ttl=os.getenv("SNOWFLAKE_CONNECTION_TTL"))
session = conn.session()

st.title("AutoBid Auction Performance")
st.caption("Last 90 days · one conversion definition: sold / non-cancelled")

def q(sql):
    # Run SQL, return pandas
    return session.sql(sql).to_pandas()

BASE = """
FROM AUTOBID_DEMO.ANALYTICS.fct_auction_listings l
WHERE l.auction_ts >= DATEADD(day, -90, CURRENT_DATE)
"""

# ---- KPI tiles ----
kpi = q(f"""
SELECT COUNT_IF(status='sold') / NULLIF(COUNT_IF(status<>'cancelled'),0) AS conv,
       SUM(IFF(status='sold', sale_price, 0))                          AS gmv,
       MEDIAN(IFF(status='sold', sale_price, NULL))                    AS median_price,
       SUM(IFF(status='sold', buyer_fee + seller_fee, 0))              AS fees,
       COUNT_IF(status='sold')                                         AS units
{BASE}
""").iloc[0]

c1, c2, c3, c4, c5 = st.columns(5)
c1.metric("Conversion rate", f"{float(kpi.CONV):.1%}")
c2.metric("GMV", f"${float(kpi.GMV):,.0f}")
c3.metric("Median sale price", f"${float(kpi.MEDIAN_PRICE):,.0f}")
c4.metric("Fee revenue", f"${float(kpi.FEES):,.0f}")
c5.metric("Units sold", f"{int(kpi.UNITS):,}")

st.divider()
left, right = st.columns(2)

# ---- Weekly conversion by channel ----
with left:
    st.subheader("Conversion by channel, weekly")
    wk = q(f"""
    SELECT DATE_TRUNC('week', auction_ts) AS week, channel,
           COUNT_IF(status='sold') / NULLIF(COUNT_IF(status<>'cancelled'),0) AS conversion
    {BASE}
    GROUP BY 1, 2 ORDER BY 1
    """)
    wk["CONVERSION"] = wk["CONVERSION"].astype(float)
    # Pivot channels into columns
    st.line_chart(wk.pivot(index="WEEK", columns="CHANNEL", values="CONVERSION"))

# ---- Median price by mileage tier ----
with right:
    st.subheader("Median sale price by mileage tier")
    mt = q("""
    SELECT CASE WHEN v.mileage < 30000  THEN '1. <30k'
                WHEN v.mileage < 60000  THEN '2. 30-60k'
                WHEN v.mileage < 100000 THEN '3. 60-100k'
                WHEN v.mileage < 150000 THEN '4. 100-150k'
                ELSE '5. 150k+' END AS mileage_tier,
           MEDIAN(l.sale_price) AS median_price
    FROM AUTOBID_DEMO.ANALYTICS.fct_auction_listings l
    JOIN AUTOBID_DEMO.ANALYTICS.dim_vehicles v ON v.vin = l.vin
    WHERE l.status='sold' AND l.auction_ts >= DATEADD(day, -90, CURRENT_DATE)
    GROUP BY 1 ORDER BY 1
    """)
    mt["MEDIAN_PRICE"] = mt["MEDIAN_PRICE"].astype(float)
    st.bar_chart(mt.set_index("MILEAGE_TIER"))

st.divider()

# ---- Fanout proof ----
st.subheader("Why the semantic layer matters: fanout check")
fo = q(f"""
SELECT (SELECT SUM(IFF(status='sold', sale_price, 0)) {BASE}) AS correct_gmv,
       (SELECT SUM(l.sale_price)
        FROM AUTOBID_DEMO.ANALYTICS.fct_auction_listings l
        JOIN AUTOBID_DEMO.ANALYTICS.fct_bids b ON b.listing_id = l.listing_id
        WHERE l.status='sold'
          AND l.auction_ts >= DATEADD(day, -90, CURRENT_DATE)) AS naive_join_gmv
""").iloc[0]
correct, naive = float(fo.CORRECT_GMV), float(fo.NAIVE_JOIN_GMV)
f1, f2, f3 = st.columns(3)
f1.metric("Correct GMV (listing grain)", f"${correct:,.0f}")
f2.metric("GMV after naive join to bids", f"${naive:,.0f}")
f3.metric("Overstated by", f"{naive / correct:.1f}x")
st.caption("LookML fixes this with primary keys + relationship: one_to_many → symmetric aggregates.")

# ---- Top sellers ----
st.subheader("Top 10 sellers by GMV")
top = q("""
SELECT d.dealer_name, d.region,
       COUNT_IF(l.status='sold') AS units_sold,
       ROUND(COUNT_IF(l.status='sold') / NULLIF(COUNT_IF(l.status<>'cancelled'),0) * 100, 1) AS conversion_pct,
       SUM(IFF(l.status='sold', l.sale_price, 0)) AS gmv
FROM AUTOBID_DEMO.ANALYTICS.fct_auction_listings l
JOIN AUTOBID_DEMO.ANALYTICS.dim_dealers d ON d.dealer_id = l.seller_dealer_id
WHERE l.auction_ts >= DATEADD(day, -90, CURRENT_DATE)
GROUP BY 1, 2 ORDER BY gmv DESC LIMIT 10
""")
st.dataframe(top, width="stretch", hide_index=True)
