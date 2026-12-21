# Dealers: reused as seller, buyer
view: dealers {
  sql_table_name: @{SCHEMA}.dim_dealers ;;

  dimension: dealer_id { primary_key: yes type: string sql: ${TABLE}.dealer_id ;; }
  dimension: dealer_name { type: string sql: ${TABLE}.dealer_name ;; }
  dimension: dealer_type {
    type: string                  # franchise, independent, commercial
    sql: ${TABLE}.dealer_type ;;
  }
  dimension: region { type: string sql: ${TABLE}.region ;; }
  dimension: state  { type: string map_layer_name: us_states sql: ${TABLE}.state ;; }
  measure: dealer_count { type: count_distinct sql: ${dealer_id} ;; }
}
