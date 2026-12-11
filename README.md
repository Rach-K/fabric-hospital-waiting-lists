# Irish Hospital Waiting Lists: Microsoft Fabric Data Pipeline

An end-to-end data pipeline in Microsoft Fabric that collects monthly hospital waiting list data published by the National Treatment Purchase Fund (NTPF), cleans it, models it as a star schema and reports on it in Power BI.

The data covers outpatient (OP) and inpatient/day case (IPDC) waiting lists for public hospitals in Ireland, by hospital, adult/child and time waiting, from January 2023 to October 2026.

**Status:** ingestion, cleaning, warehouse model and semantic model are complete and tested. The Power BI report is in progress.

The workspace is connected to this repository through Fabric Git integration, so all items above are versioned here under fabric/.

### Tools

Microsoft Fabric (Data Pipeline, Lakehouse, Notebook, Warehouse, semantic model), PySpark, Delta Lake, T-SQL, DAX, Power BI, Git / GitHub
