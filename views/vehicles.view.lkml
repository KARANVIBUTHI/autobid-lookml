# Vehicle attributes by VIN
view: vehicles {
  sql_table_name: @{SCHEMA}.dim_vehicles ;;

  dimension: vin { primary_key: yes type: string sql: ${TABLE}.vin ;; }
  dimension: make  { type: string sql: ${TABLE}.make ;; }
  dimension: model { type: string sql: ${TABLE}.model ;; }
  dimension: model_year { type: number sql: ${TABLE}.model_year ;; }
  dimension: mileage { type: number sql: ${TABLE}.mileage ;; }
  dimension: condition_grade {
    type: number                  # 0.0 to 5.0
    sql: ${TABLE}.condition_grade ;;
  }
  # Buckets for clean pivoting
  dimension: mileage_tier {
    type: tier
    tiers: [0, 30000, 60000, 100000, 150000]
    style: integer
    sql: ${mileage} ;;
  }
  dimension: vehicle_age {
    type: number
    sql: YEAR(CURRENT_DATE) - ${model_year} ;;
  }
}
