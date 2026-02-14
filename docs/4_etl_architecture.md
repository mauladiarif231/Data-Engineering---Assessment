
# Task 4: Rancangan ETL Pipeline untuk Konsolidasi Data

## High-Level Architecture

![ETL Architecture](etl_architecture.png)

## Tech Stack yang Digunakan

| Layer | Tool | Reasoning |
|---|---|---|
| **Storage** | DuckDB | Lightweight OLAP database, cocok untuk batch analytics. Tidak perlu infra server terpisah. Mendukung SQL standar. |
| **Ingestion** | Python + Dagster Assets | Flexible untuk berbagai format (CSV, JSON, SQL dump). Dagster memberikan observability dan retry mechanism. |
| **Transformation** | dbt | SQL-first transformation. Testable, versionable, dan dokumentasi otomatis via `schema.yml`. |
| **Orchestration** | Dagster | Modern orchestrator dengan asset-based lineage. UI untuk monitoring dan manual trigger. |
| **Dashboard** | Streamlit | Rapid prototyping untuk data exploration. Terintegrasi langsung dengan Python/DuckDB. |
| **Containerization** | Docker + docker-compose | Reproducible environment. Satu command `docker-compose up` untuk seluruh stack. |

---

## Pipeline Strategy & Determinations

### 1. Scheduling

- **Frekuensi**: **Daily Batch** — jam 01:00 WIB.
- **Tool**: Dagster Schedule (`@schedule(cron_schedule="0 18 * * *")` UTC = 01:00 WIB).
- **Reasoning**: Data dari microservices di-update daily. Near real-time tidak dibutuhkan untuk consolidation/reporting use case ini. Manufacturing monitoring real-time ditangani system terpisah (Task 8).

### 2. Schema Change Handling

- **Mekanisme**: **Schema Evolution** (Forward Compatible).
- **Implementasi**:
  1. **Bronze Layer**: Kolom baru di source otomatis ter-capture (`read_csv_auto` / `read_json_auto` DuckDB).
  2. **Silver Layer**: dbt model menggunakan **explicit column selection** (`SELECT col_a, col_b...`). Kolom baru tidak otomatis masuk — perlu Pull Request untuk update dbt model.
  3. **Breaking Changes** (kolom dihapus/rename): Pipeline akan **fail** dan trigger alert ke Slack/Email. Tim Data Engineer review dan update model.
  4. **Contract Testing**: dbt `schema.yml` dengan `columns` definition sebagai contract antara source dan transformation.

### 3. SCD Type 2 Strategy (Dimension)

- **Tool**: dbt `snapshots`.
- **Target Dimension**: `dim_patient` (perubahan alamat, status insurance) dan `dim_doctor` (perubahan spesialisasi).
- **Mekanisme**:

```sql
-- dbt snapshot example
{% snapshot snap_dim_patient %}
    {{ config(
        target_schema='snapshots',
        unique_key='lead_id',
        strategy='check',
        check_cols=['customer_name', 'phone', 'insurance_status']
    )}}
    SELECT * FROM {{ ref('stg_patients') }}
{% endsnapshot %}
```

- **Kolom SCD2**: `dbt_valid_from`, `dbt_valid_to`, `dbt_srt_key` (surrogate key).

### 4. Handling Dirty Data dari Google Sheet

- **Strategy**: **"Allow, Flag, and Quarantine"**
- **Implementasi 3 tahap**:

![GSheet Handling Flow](gsheet_handling_flow.png)

  1. **Bronze**: Load semua data as-is tanpa filtering. Tidak pernah fail pipeline karena dirty data.
  2. **Silver**: Validasi setiap adjustment. Split ke `valid` vs `invalid`.
     - Reject jika: `target_table = 'unknown'`, `type = 'Invalid'`, `new_value` kosong.
  3. **Gold**: Hanya adjustment yang valid yang diaplikasikan. Data invalid dilaporkan ke operations team untuk perbaikan manual di Google Sheet.
