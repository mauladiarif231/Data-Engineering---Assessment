
# Task 6: Pipeline Transformation (Mock ETL Code)

Pipeline untuk menyatukan data `lead → appointment → treatment → invoice`, menambah enrichment dari API external (insurance eligibility), dan normalisasi SKU manufacturing.

---

## Pipeline Overview

![ETL Pipeline Flow](etl_pipeline_flow.png)

---

## 1. Data Consolidation: Lead → Appointment → Treatment → Invoice

### Approach

Menggunakan dbt SQL model yang melakukan LEFT JOIN secara bertahap:

```sql
-- File: rataid_dbt/models/marts/consolidated_appointments.sql

WITH appointments AS (
    SELECT * FROM {{ source('raw', 'raw_appointments') }}
),
leads AS (
    SELECT * FROM {{ source('raw', 'raw_sales_leads') }}
),
slips AS (
    SELECT * FROM {{ source('raw', 'raw_slips') }}
),
treatments AS (
    SELECT * FROM {{ source('raw', 'raw_slip_treatment') }}
)

-- Join: Leads → Appointments → Slips → Treatments
SELECT
    a.appointment_id,
    l.lead_id,
    l.customer_name  AS lead_name,
    l.phone          AS lead_phone,
    a.doctor_id,
    a.branch,
    a.scheduled_at,
    s.slip_id,
    s.total_cost,
    s.payment_method AS payment_status,
    t.treatment_type AS treatment_name,
    t.treatment_cost AS treatment_price
FROM appointments a
LEFT JOIN leads l      ON a.lead_id = l.lead_id
LEFT JOIN slips s      ON s.appointment_id = a.appointment_id
LEFT JOIN treatments t ON t.slip_id = s.slip_id
```

**Reasoning**:

- `LEFT JOIN` digunakan agar appointment yang kehilangan lead tetap muncul (terdeteksi sebagai orphan tapi tidak hilang dari dataset).
- Join order mengikuti alur bisnis: Lead dibuat → Appointment dijadwalkan → Slip (invoice) dibuat → Treatment dicatat di slip.

---

## 2. Enrichment dari API External (Insurance Eligibility)

### Python Ingestion Code

```python
# File: src/etl/extract.py

def _load_to_duckdb(file_path, table_name, read_func, schema="raw"):
    con = get_db_connection()
    try:
        query = f"CREATE OR REPLACE TABLE {schema}.{table_name} AS SELECT * FROM {read_func}('{file_path}')"
        con.execute(query)
        print(f"Loaded {file_path} -> {schema}.{table_name}")
    except Exception as e:
        print(f"Error loading {file_path}: {e}")
    finally:
        con.close()

def load_json_to_duckdb(file_path, table_name, schema="raw"):
    _load_to_duckdb(file_path, table_name, "read_json_auto", schema)
```

### SQL Enrichment (dbt model atau view)

```sql
-- Enrichment: join consolidated data dengan insurance info

SELECT
    ca.*,
    ins.insurance_status,
    ins.provider AS insurance_provider,
    CASE
        WHEN ins.provider IN ('INVALID', 'None') THEN 'Self-Pay'
        WHEN ins.insurance_status = 'active' THEN 'Insured (Active)'
        WHEN ins.insurance_status = 'pending' THEN 'Insured (Pending)'
        WHEN ins.insurance_status = 'inactive' THEN 'Insured (Expired)'
        ELSE 'Unknown'
    END AS insurance_category
FROM main_marts.consolidated_appointments ca
LEFT JOIN raw.raw_insurance_api ins
    ON ca.lead_name = ins.patient_name;
```

**Reasoning**:

- Join menggunakan `patient_name` karena tidak ada shared key (ID) antara internal data dan insurance API — ini adalah limitasi data yang perlu dicatat.
- Provider `'INVALID'` dan `'None'` di-classify sebagai `Self-Pay` karena tidak punya insurance coverage.

---

## 3. Normalisasi SKU Manufacturing

### Approach

Manufacturing data memiliki SKU yang perlu dinormalisasi:

- `SKU_UNKNOWN` → flag sebagai invalid, exclude dari reportable metrics.
- Mapping SKU → Treatment Type untuk cross-referencing.

```sql
-- SKU Normalization

SELECT
    order_id,
    CASE
        WHEN sku = 'SKU_UNKNOWN' THEN NULL
        ELSE sku
    END AS normalized_sku,
    CASE
        WHEN quantity < 0 THEN 0
        ELSE quantity
    END AS normalized_quantity,
    production_date,
    status,
    sku = 'SKU_UNKNOWN' AS is_invalid_sku,
    quantity < 0 AS is_negative_quantity
FROM raw.raw_manufacturing_orders;
```

**Reasoning**:

- `SKU_UNKNOWN` di-set ke `NULL` agar tidak terhitung di aggregate functions (COUNT, GROUP BY).
- Quantity negatif di-set ke `0` untuk mencegah distorsi pada production volume calculations.
- Flag `is_invalid_sku` dan `is_negative_quantity` dipertahankan untuk data quality monitoring.

---

## Dagster Orchestration

Pipeline diorkestrasi menggunakan Dagster dengan asset dependencies:

```python
# File: src/assets.py

from dagster import asset, AssetExecutionContext, file_relative_path
from dagster_dbt import DbtCliResource, dbt_assets, DbtProject
import os, sys

sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from src.ingest import ingest_all

dbt_project = DbtProject(project_dir=file_relative_path(__file__, "../rataid_dbt"))

@asset(group_name="raw_layer", compute_kind="python")
def raw_data_ingestion(context: AssetExecutionContext):
    context.log.info("Starting ingestion...")
    ingest_all()
    context.log.info("Ingestion complete.")

@dbt_assets(manifest=dbt_project.manifest_path)
def dbt_analytics(context: AssetExecutionContext, dbt: DbtCliResource):
    yield from dbt.cli(["build"], context=context).stream()
```

**Dependency Flow**: `raw_data_ingestion` → `dbt_analytics` (automatically resolved by Dagster).
