# Listings: one row per run
# Owns the single conversion definition
view: listings {
  sql_table_name: @{SCHEMA}.fct_auction_listings ;;

  dimension: listing_id {
    primary_key: yes              # needed for symmetric aggregates
    type: string
    sql: ${TABLE}.listing_id ;;
  }
  dimension: vin { type: string sql: ${TABLE}.vin ;; }
  dimension: seller_dealer_id { type: string sql: ${TABLE}.seller_dealer_id ;; hidden: yes }
  dimension: buyer_dealer_id  { type: string sql: ${TABLE}.buyer_dealer_id ;;  hidden: yes }

  dimension_group: auction {
    type: time
    timeframes: [date, week, month, quarter, year]
    sql: ${TABLE}.auction_ts ;;
  }

  dimension: channel {
    type: string                  # online, simulcast, physical
    sql: ${TABLE}.channel ;;
  }
  dimension: status {
    type: string                  # sold, no_sale, cancelled
    sql: ${TABLE}.status ;;
  }
  # Cancelled excluded once, here
  dimension: is_eligible {
    type: yesno
    sql: ${status} <> 'cancelled' ;;
  }
  dimension: is_sold {
    type: yesno
    sql: ${status} = 'sold' ;;
  }

  dimension: floor_price { type: number sql: ${TABLE}.floor_price ;; value_format_name: usd_0 }
  dimension: sale_price  { type: number sql: ${TABLE}.sale_price ;;  value_format_name: usd_0 }
  dimension: buyer_fee   { type: number sql: ${TABLE}.buyer_fee ;;   value_format_name: usd_0 }
  dimension: seller_fee  { type: number sql: ${TABLE}.seller_fee ;;  value_format_name: usd_0 }

  dimension: days_to_sell {
    type: number
    sql: DATEDIFF(day, ${TABLE}.listed_ts, ${TABLE}.auction_ts) ;;
  }

  # ---- Measures ----
  measure: listing_count {
    type: count
    drill_fields: [detail*]
  }
  measure: eligible_listings {
    type: count
    filters: [is_eligible: "yes"]
  }
  measure: units_sold {
    type: count
    filters: [is_sold: "yes"]
  }
  # The one locked KPI
  # Every dashboard reuses this
  measure: conversion_rate {
    label: "Conversion (Sell-Through) Rate"
    type: number
    sql: ${units_sold} / NULLIF(${eligible_listings}, 0) ;;
    value_format_name: percent_1
  }
  measure: gross_merchandise_value {
    type: sum
    sql: ${sale_price} ;;
    filters: [is_sold: "yes"]
    value_format_name: usd_0
  }
  measure: avg_sale_price {
    type: average
    sql: ${sale_price} ;;
    filters: [is_sold: "yes"]
    value_format_name: usd_0
  }
  # Median resists outlier exotics
  measure: median_sale_price {
    type: median
    sql: ${sale_price} ;;
    filters: [is_sold: "yes"]
    value_format_name: usd_0
  }
  measure: fee_revenue {
    type: sum
    sql: ${buyer_fee} + ${seller_fee} ;;
    filters: [is_sold: "yes"]
    value_format_name: usd_0
  }
  measure: avg_days_to_sell {
    type: average
    sql: ${days_to_sell} ;;
    filters: [is_sold: "yes"]
    value_format_name: decimal_1
  }

  # Fee earned per sold unit
  measure: fee_revenue_per_unit {
    type: number
    sql: ${fee_revenue} / NULLIF(${units_sold}, 0) ;;
    value_format_name: usd_0
  }

  set: detail {
    fields: [listing_id, vin, auction_date, channel, status, sale_price]
  }
}
