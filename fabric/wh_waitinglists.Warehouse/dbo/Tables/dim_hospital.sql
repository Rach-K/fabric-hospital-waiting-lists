CREATE TABLE [dbo].[dim_hospital] (
    [hospital_key]          INT           NOT NULL,
    [hospital_name]         VARCHAR (100) NOT NULL,
    [is_small_volume_group] BIT           NOT NULL
);


GO

ALTER TABLE [dbo].[dim_hospital]
    ADD CONSTRAINT [pk_dim_hospital] PRIMARY KEY NONCLUSTERED ([hospital_key] ASC) NOT ENFORCED;


GO