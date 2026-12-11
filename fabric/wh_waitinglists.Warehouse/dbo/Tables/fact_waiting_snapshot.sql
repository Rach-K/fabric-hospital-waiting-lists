CREATE TABLE [dbo].[fact_waiting_snapshot] (
    [month_key]        INT           NOT NULL,
    [list_type_key]    INT           NOT NULL,
    [hospital_key]     INT           NOT NULL,
    [wait_band_key]    INT           NOT NULL,
    [age_group]        VARCHAR (10)  NOT NULL,
    [patients_waiting] INT           NOT NULL,
    [loaded_at]        DATETIME2 (6) NOT NULL
);


GO