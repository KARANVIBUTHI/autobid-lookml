# Bids: many rows per listing
view: bids {
  sql_table_name: @{SCHEMA}.fct_bids ;;

  dimension: bid_id { primary_key: yes type: string sql: ${TABLE}.bid_id ;; }
  dimension: listing_id { type: string sql: ${TABLE}.listing_id ;; hidden: yes }
  dimension: bidder_dealer_id { type: string sql: ${TABLE}.bidder_dealer_id ;; }
  dimension: bid_amount { type: number sql: ${TABLE}.bid_amount ;; value_format_name: usd_0 }
  dimension_group: bid { type: time timeframes: [raw, date] sql: ${TABLE}.bid_ts ;; }

  measure: bid_count { type: count }
  measure: unique_bidders {
    type: count_distinct
    sql: ${bidder_dealer_id} ;;
  }
  # Competition signal per listing
  measure: bids_per_listing {
    type: number
    sql: ${bid_count} / NULLIF(${listings.listing_count}, 0) ;;
    value_format_name: decimal_1
  }
}
