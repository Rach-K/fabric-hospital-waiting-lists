# Fabric notebook source

# METADATA ********************

# META {
# META   "kernel_info": {
# META     "name": "synapse_pyspark"
# META   },
# META   "dependencies": {
# META     "lakehouse": {
# META       "default_lakehouse": "36d0b2c6-744d-417e-9b82-24c1ebd4cb6b",
# META       "default_lakehouse_name": "lh_waitinglists",
# META       "default_lakehouse_workspace_id": "57030083-7f87-4e2a-beb5-abb9353835f2",
# META       "known_lakehouses": [
# META         {
# META           "id": "36d0b2c6-744d-417e-9b82-24c1ebd4cb6b"
# META         }
# META       ]
# META     }
# META   }
# META }

# CELL ********************

from pyspark.sql import functions as F

BRONZE_PATH = "Files/bronze/*/*/*.csv"
SILVER_TABLE = "silver_waiting_list"

# Bands may not add up exactly to Total because NTPF rounds small numbers for privacy.
# So allow up to 2 difference between bands and Total (NTPF privacy rounding)
TOTAL_TOLERANCE = 2

BANDS = {
    "0-6 Months": 1,
    "6-12 Months": 2,
    "12-18 Months": 3,
    "18 Months +": 4,
}

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }

# CELL ********************

raw = (
    spark.read
    .option("header", True)
    .csv(BRONZE_PATH)
    .withColumn("source_file", F.col("_metadata.file_path"))
)

print(f"Rows read: {raw.count()}")
raw.printSchema()

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }

# CELL ********************

def to_int(col_name):
    # "28,044" -> 28044
    return F.regexp_replace(F.col(col_name), ",", "").cast("int")

typed = raw.select(
    F.to_date("ArchiveDate", "dd/MM/yyyy").alias("snapshot_date"),
    F.regexp_extract("source_file", r"/bronze/([^/]+)/", 1).alias("list_type"),
    F.trim("Adult_Child").alias("age_group"),
    F.trim("HospitalName").alias("hospital_name"),
    *[to_int(b).alias(b) for b in BANDS],
    to_int("Total").alias("reported_total"),
    "source_file",
)

typed = typed.withColumn(
    "is_small_volume_group", F.col("hospital_name") == "Small Volume Hospitals"
)

typed.show(5, truncate=False)

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }

# CELL ********************

band_sum = sum(F.col(b) for b in BANDS)

problem = (
    F.col("snapshot_date").isNull()
    | F.col("hospital_name").isNull()
    | (F.col("list_type") == "")
    | (F.abs(F.col("reported_total") - band_sum) > TOTAL_TOLERANCE)
)
for b in BANDS:
    problem = problem | F.col(b).isNull() | (F.col(b) < 0)

bad_rows = typed.filter(problem)
bad_count = bad_rows.count()

if bad_count > 0:
    bad_rows.show(20, truncate=False)
    raise ValueError(f"{bad_count} rows failed the quality checks - stopping before writing")

print("All quality checks passed")

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }

# CELL ********************

band_lookup = spark.createDataFrame(list(BANDS.items()), ["wait_band", "wait_band_order"])

silver = (
    typed.unpivot(
        ids=["snapshot_date", "list_type", "age_group", "hospital_name",
             "is_small_volume_group", "source_file"],
        values=list(BANDS),
        variableColumnName="wait_band",
        valueColumnName="patients_waiting",
    )
    .join(F.broadcast(band_lookup), on="wait_band", how="left")
    .withColumn("loaded_at", F.current_timestamp())
)

KEY = ["snapshot_date", "list_type", "age_group", "hospital_name", "wait_band"]

dupes = silver.groupBy(KEY).count().filter("count > 1").count()
if dupes > 0:
    raise ValueError(f"{dupes} duplicate keys found - stopping before writing")

print(f"Silver rows ready: {silver.count()}")
silver.show(8, truncate=False)

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }

# CELL ********************

from delta.tables import DeltaTable

if not spark.catalog.tableExists(SILVER_TABLE):
    silver.write.format("delta").saveAsTable(SILVER_TABLE)
    print(f"Created {SILVER_TABLE}")
else:
    match_rule = " AND ".join(f"t.{c} = s.{c}" for c in KEY)
    (
        DeltaTable.forName(spark, SILVER_TABLE).alias("t")
        .merge(silver.alias("s"), match_rule)
        .whenMatchedUpdateAll(condition="t.patients_waiting <> s.patients_waiting")
        .whenNotMatchedInsertAll()
        .execute()
    )
    print(f"Merged into {SILVER_TABLE}")

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }

# CELL ********************

spark.sql(f"""
    SELECT list_type,
           COUNT(DISTINCT snapshot_date) AS months,
           MIN(snapshot_date)            AS first_month,
           MAX(snapshot_date)            AS last_month,
           COUNT(*)                      AS rows
    FROM {SILVER_TABLE}
    GROUP BY list_type
    ORDER BY list_type
""").show()

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }

# CELL ********************


# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "synapse_pyspark"
# META }
