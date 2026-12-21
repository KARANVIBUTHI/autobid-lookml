# Model: connection and explores
connection: "snowflake_prod"

include: "/views/*.view.lkml"
include: "/dashboards/*.dashboard.lookml"

# Cache refresh tied to ETL
datagroup: nightly_etl {
  sql_trigger: SELECT MAX(loaded_at) FROM @{SCHEMA}.fct_auction_listings ;;
  max_cache_age: "24 hours"
}
persist_with: nightly_etl

# Main explore: one listing grain
explore: listings {
  label: "Auction Performance"
  # Default filter keeps queries cheap
  always_filter: { filters: [listings.auction_date: "90 days"] }

  join: vehicles {
    type: left_outer
    relationship: many_to_one     # many listings, one vehicle
    sql_on: ${listings.vin} = ${vehicles.vin} ;;
  }
  join: sellers {
    from: dealers                 # reuse dealers view
    type: left_outer
    relationship: many_to_one
    sql_on: ${listings.seller_dealer_id} = ${sellers.dealer_id} ;;
  }
  join: buyers {
    from: dealers
    type: left_outer
    relationship: many_to_one
    sql_on: ${listings.buyer_dealer_id} = ${buyers.dealer_id} ;;
  }
  # One-to-many: fanout risk here
  # Symmetric aggregates handle it
  join: bids {
    type: left_outer
    relationship: one_to_many
    sql_on: ${listings.listing_id} = ${bids.listing_id} ;;
  }
  join: dealer_monthly_facts {
    type: left_outer
    relationship: many_to_one
    sql_on: ${listings.seller_dealer_id} = ${dealer_monthly_facts.dealer_id} ;;
  }
}
