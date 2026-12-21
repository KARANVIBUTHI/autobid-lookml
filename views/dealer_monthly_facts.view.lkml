# PDT: seller dealer monthly rollup
# Rebuilds after nightly ETL
view: dealer_monthly_facts {
  derived_table: {
    sql:
      SELECT seller_dealer_id AS dealer_id,
             COUNT_IF(status = 'sold') AS units_sold_30d,
             COUNT_IF(status <> 'cancelled') AS eligible_30d
      FROM @{SCHEMA}.fct_auction_listings
      WHERE auction_ts >= DATEADD(day, -30, CURRENT_DATE)
      GROUP BY 1 ;;
    datagroup_trigger: nightly_etl
  }
  dimension: dealer_id { primary_key: yes hidden: yes sql: ${TABLE}.dealer_id ;; }
  dimension: units_sold_30d { type: number sql: ${TABLE}.units_sold_30d ;; }
  dimension: seller_conversion_30d {
    type: number
    sql: ${units_sold_30d} / NULLIF(${TABLE}.eligible_30d, 0) ;;
    value_format_name: percent_1
  }
  # Segment sellers for targeting
  dimension: seller_segment {
    type: string
    sql: CASE WHEN ${units_sold_30d} >= 50 THEN 'High volume'
              WHEN ${units_sold_30d} >= 10 THEN 'Mid volume'
              ELSE 'Low volume' END ;;
  }
}
