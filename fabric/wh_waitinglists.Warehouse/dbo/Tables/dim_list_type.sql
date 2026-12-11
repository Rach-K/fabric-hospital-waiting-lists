CREATE TABLE [dbo].[dim_list_type] (
    [list_type_key]  INT           NOT NULL,
    [list_type_code] VARCHAR (10)  NOT NULL,
    [list_type_name] VARCHAR (50)  NOT NULL,
    [waiting_for]    VARCHAR (100) NOT NULL
);


GO

ALTER TABLE [dbo].[dim_list_type]
    ADD CONSTRAINT [pk_dim_list_type] PRIMARY KEY NONCLUSTERED ([list_type_key] ASC) NOT ENFORCED;


GO