-- Snowflake setup: schema and tables
-- Run once before Looker connects
CREATE DATABASE IF NOT EXISTS AUTOBID_DEMO;
USE DATABASE AUTOBID_DEMO;
CREATE SCHEMA IF NOT EXISTS ANALYTICS;
USE SCHEMA ANALYTICS;

-- Dealers: sellers and buyers
CREATE OR REPLACE TABLE dim_dealers (
  dealer_id    STRING PRIMARY KEY,
  dealer_name  STRING,
  dealer_type  STRING,   -- franchise / independent / commercial
  region       STRING,
  state        STRING
);

-- Vehicles: one row per VIN
CREATE OR REPLACE TABLE dim_vehicles (
  vin             STRING PRIMARY KEY,
  make            STRING,
  model           STRING,
  model_year      INT,
  mileage         INT,
  condition_grade NUMBER(2,1)  -- 0.0 to 5.0
);

-- Listings: one row per auction run
CREATE OR REPLACE TABLE fct_auction_listings (
  listing_id        STRING PRIMARY KEY,
  vin               STRING,
  seller_dealer_id  STRING,
  buyer_dealer_id   STRING,     -- null if not sold
  listed_ts         TIMESTAMP,
  auction_ts        TIMESTAMP,
  channel           STRING,     -- online / simulcast / physical
  status            STRING,     -- sold / no_sale / cancelled
  floor_price       NUMBER(10,2),
  sale_price        NUMBER(10,2),
  buyer_fee         NUMBER(10,2),
  seller_fee        NUMBER(10,2),
  loaded_at         TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Bids: many rows per listing
CREATE OR REPLACE TABLE fct_bids (
  bid_id            STRING PRIMARY KEY,
  listing_id        STRING,
  bidder_dealer_id  STRING,
  bid_amount        NUMBER(10,2),
  bid_ts            TIMESTAMP
);
