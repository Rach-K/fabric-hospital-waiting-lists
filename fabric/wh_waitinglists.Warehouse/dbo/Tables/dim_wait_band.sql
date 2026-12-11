CREATE TABLE [dbo].[dim_wait_band] (
    [wait_band_key]  INT          NOT NULL,
    [wait_band_name] VARCHAR (20) NOT NULL,
    [months_from]    INT          NOT NULL,
    [months_to]      INT          NULL
);


GO

ALTER TABLE [dbo].[dim_wait_band]
    ADD CONSTRAINT [pk_dim_wait_band] PRIMARY KEY NONCLUSTERED ([wait_band_key] ASC) NOT ENFORCED;


GO