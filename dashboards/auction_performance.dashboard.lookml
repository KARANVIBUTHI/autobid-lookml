# Exec dashboard, one KPI source
- dashboard: auction_performance
  title: "AutoBid Auction Performance"
  layout: newspaper
  filters:
  - name: date
    type: field_filter
    model: autobid
    explore: listings
    field: listings.auction_date
    default_value: "90 days"
  elements:
  - title: "Conversion Rate"
    name: conversion_kpi
    model: autobid
    explore: listings
    type: single_value
    fields: [listings.conversion_rate]
    listen: {date: listings.auction_date}
    width: 6
    height: 4
  - title: "GMV"
    name: gmv_kpi
    model: autobid
    explore: listings
    type: single_value
    fields: [listings.gross_merchandise_value]
    listen: {date: listings.auction_date}
    width: 6
    height: 4
  - title: "Conversion by Channel, Weekly"
    name: conv_by_channel
    model: autobid
    explore: listings
    type: looker_line
    fields: [listings.auction_week, listings.channel, listings.conversion_rate]
    pivots: [listings.channel]
    listen: {date: listings.auction_date}
    width: 12
    height: 6
  - title: "Median Price by Mileage Tier"
    name: price_by_mileage
    model: autobid
    explore: listings
    type: looker_column
    fields: [vehicles.mileage_tier, listings.median_sale_price, bids.bids_per_listing]
    listen: {date: listings.auction_date}
    width: 12
    height: 6
