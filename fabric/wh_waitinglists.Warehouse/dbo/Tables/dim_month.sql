CREATE TABLE [dbo].[dim_month] (
    [month_key]      INT          NOT NULL,
    [snapshot_date]  DATE         NOT NULL,
    [year_number]    INT          NOT NULL,
    [month_number]   INT          NOT NULL,
    [month_name]     VARCHAR (10) NOT NULL,
    [month_label]    VARCHAR (8)  NOT NULL,
    [quarter_number] INT          NOT NULL
);


GO

ALTER TABLE [dbo].[dim_month]
    ADD CONSTRAINT [pk_dim_month] PRIMARY KEY NONCLUSTERED ([month_key] ASC) NOT ENFORCED;


GO