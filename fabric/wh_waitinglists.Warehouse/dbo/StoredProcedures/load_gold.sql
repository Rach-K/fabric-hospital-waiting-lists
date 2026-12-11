CREATE PROCEDURE dbo.load_gold
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRANSACTION;

    ------------------------------------------------------------------
    -- 1. Reference tables: fill only if empty
    ------------------------------------------------------------------
    IF NOT EXISTS (SELECT 1 FROM dbo.dim_wait_band)
        INSERT INTO dbo.dim_wait_band (wait_band_key, wait_band_name, months_from, months_to)
        VALUES (1, '0-6 Months', 0, 6),
               (2, '6-12 Months', 6, 12),
               (3, '12-18 Months', 12, 18),
               (4, '18 Months +', 18, NULL);

    IF NOT EXISTS (SELECT 1 FROM dbo.dim_list_type)
        INSERT INTO dbo.dim_list_type (list_type_key, list_type_code, list_type_name, waiting_for)
        VALUES (1, 'OP', 'Outpatient', 'First appointment with a hospital consultant'),
               (2, 'IPDC', 'Inpatient/Day Case', 'Hospital treatment or procedure');

    ------------------------------------------------------------------
    -- 2. dim_month: add months that aren't there yet
    ------------------------------------------------------------------
    INSERT INTO dbo.dim_month
        (month_key, snapshot_date, year_number, month_number, month_name, month_label, quarter_number)
    SELECT
        YEAR(s.snapshot_date) * 100 + MONTH(s.snapshot_date),
        MIN(s.snapshot_date),
        YEAR(s.snapshot_date),
        MONTH(s.snapshot_date),
        DATENAME(MONTH, MIN(s.snapshot_date)),
        LEFT(DATENAME(MONTH, MIN(s.snapshot_date)), 3) + ' ' + CAST(YEAR(s.snapshot_date) AS VARCHAR(4)),
        DATEPART(QUARTER, MIN(s.snapshot_date))
    FROM lh_waitinglists.dbo.silver_waiting_list AS s
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.dim_month AS m
        WHERE m.month_key = YEAR(s.snapshot_date) * 100 + MONTH(s.snapshot_date)
    )
    GROUP BY YEAR(s.snapshot_date), MONTH(s.snapshot_date);

    ------------------------------------------------------------------
    -- 3. dim_hospital: add new hospitals, continuing the key numbers
    ------------------------------------------------------------------
    DECLARE @max_hospital_key INT = (SELECT ISNULL(MAX(hospital_key), 0) FROM dbo.dim_hospital);

    INSERT INTO dbo.dim_hospital (hospital_key, hospital_name, is_small_volume_group)
    SELECT
        @max_hospital_key + ROW_NUMBER() OVER (ORDER BY n.hospital_name),
        n.hospital_name,
        n.is_small_volume_group
    FROM (
        SELECT DISTINCT s.hospital_name, s.is_small_volume_group
        FROM lh_waitinglists.dbo.silver_waiting_list AS s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.dim_hospital AS h
            WHERE h.hospital_name = s.hospital_name
        )
    ) AS n;

    ------------------------------------------------------------------
    -- 4. Fact table: clear and reload from silver
    ------------------------------------------------------------------
    DELETE FROM dbo.fact_waiting_snapshot;

    INSERT INTO dbo.fact_waiting_snapshot
        (month_key, list_type_key, hospital_key, wait_band_key, age_group, patients_waiting, loaded_at)
    SELECT
        YEAR(s.snapshot_date) * 100 + MONTH(s.snapshot_date),
        lt.list_type_key,
        h.hospital_key,
        wb.wait_band_key,
        s.age_group,
        s.patients_waiting,
        SYSDATETIME()
    FROM lh_waitinglists.dbo.silver_waiting_list AS s
    JOIN dbo.dim_list_type AS lt ON lt.list_type_code = s.list_type
    JOIN dbo.dim_hospital  AS h  ON h.hospital_name   = s.hospital_name
    JOIN dbo.dim_wait_band AS wb ON wb.wait_band_name = s.wait_band;

    ------------------------------------------------------------------
    -- Safety check: every silver row must have made it into the fact
    ------------------------------------------------------------------
    DECLARE @silver_rows INT = (SELECT COUNT(*) FROM lh_waitinglists.dbo.silver_waiting_list);
    DECLARE @fact_rows   INT = (SELECT COUNT(*) FROM dbo.fact_waiting_snapshot);

    IF @silver_rows <> @fact_rows
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, 'Row count mismatch between silver and fact - load cancelled', 1;
    END;

    COMMIT TRANSACTION;
END;

GO