
# RATAID Data Engineer Skill Test

Data Engineer Skill Test RATAID. Menggunakan modern Data Engineering stack: **Python + DuckDB + dbt + Dagster + Streamlit**.

## Project Structure

```
rataid_data_engineer/
├── src/                          
│   ├── assets.py                 
│   ├── definitions.py            
│   ├── ingest.py                 
│   ├── dashboard.py              
│   ├── etl/
│   │   └── extract.py            
│   ├── challenge/
│   │   └── loader.py             
│   └── utils/
│       └── db.py                 
├── rataid_dbt/                   
│   ├── dbt_project.yml
│   ├── profiles.yml
│   └── models/
│       ├── sources.yml           
│       └── marts/
│           ├── consolidated_appointments.sql
│           ├── data_quality_report.sql
│           └── challenge_results.sql
├── docs/                         
│   ├── 1_risk_identification.md
│   ├── 2_data_requirements.md
│   ├── 3_dwh_design.md
│   ├── 4_etl_architecture.md
│   ├── 5_data_quality_sql.md
│   ├── 6_etl_pipeline.md
│   ├── 7_no_show_prediction.md
│   └── 8_realtime_manufacturing.md
├── data/
│   ├── raw/                     
│   └── challenge/               
├── main.py                      
├── Dockerfile
├── docker-compose.yml
├── requirements.txt
└── README.md
```

## Prerequisites

### Install Docker (Wajib)

Pastikan Docker dan Docker Compose sudah terinstall dan running.
- **Linux**: `sudo apt install docker.io docker-compose-plugin`
- **Mac/Windows**: Install Docker Desktop.

### Install Python Dependencies (Opsional, hanya untuk Local Run)

```bash
pip install -r requirements.txt
```

## How to Run

### Option 1: Docker (Recommended)

```bash
# Start Docker daemon (jika belum running)
sudo systemctl start docker

# Build and run semua services
sudo docker compose up --build
```

Setelah running, bisa mengakses **semua dokumentasi dan data** dari sini:

| Service | URL / Command | Fungsi |
|---|---|---|
| **Streamlit Dashboard** | [http://localhost:8501](http://localhost:8501) | **Start Here!** Arahkan ke Tab *Task 1-4*, *Task 5-8* untuk baca docs tanpa buka file markdown manual. Tab *Overview* untuk status pipeline. Tab *SQL Playground* untuk query data. |
| **dbt Docs** | [http://localhost:8080](http://localhost:8080) | Lihat Lineage Graph, deskripsi model table, dan schema column secara lengkap. |
| **Dagster UI** | [http://localhost:3000](http://localhost:3000) | Orchestrator. Klik *Materialize All* untuk jalankan/refresh pipeline. |
| **Harlequin (TUI)** | `sudo docker compose exec dagster_webserver harlequin rataid.duckdb` | Query DuckDB langsung dari terminal dengan interface IDE. |

> **Troubleshooting**: Jika error "IO Error: Could not set lock on file", stop dashboard container terlebih dahulu karena DuckDB hanya support single writer.

### Option 2: Local Python (tanpa Docker)

```bash
# Run pipeline + dashboard sekaligus
python main.py all
```

### Option 3: Dagster UI (Interactive)

```bash
dagster dev -m src.definitions
```

Buka [http://localhost:3000](http://localhost:3000), klik **Materialize All** untuk menjalankan pipeline.

## Architecture

![ETL Architecture](docs/etl_architecture.png)

## Deliverables (Tasks)

| Task | Deliverable | Deskripsi |
|------|-------------|-----------|
| **1** | `docs/1_risk_identification.md` | 5 risiko data kritikal dengan priority, impact, dan mitigasi |
| **2** | `docs/2_data_requirements.md` | Source mapping, missing data, noise analysis |
| **3** | `docs/3_dwh_design.md` | 4 Star Schema dengan ERD dan field-level detail |
| **4** | `docs/4_etl_architecture.md` | ETL Architecture (Bronze/Silver/Gold), Dagster orchestration |
| **5** | `docs/5_data_quality_sql.md` | 5 SQL queries dengan reasoning dan rekomendasi |
| **6** | `docs/6_etl_pipeline.md` | ETL code: lead, appointment, treatment, invoice |
| **7** | `docs/7_no_show_prediction.md` | Investigasi, features, bias/ethics, ROI analysis |
| **8** | `docs/8_realtime_manufacturing.md` | Kafka + Flink + ClickHouse streaming architecture |
| **9** | Dashboard Tab: Task 9 | Treatment dan Payment Status dari Challenge ERD |

## Verification Results

- **Ingestion**: 1000 Appointments, 10 Challenge Customers loaded.
- **Data Quality**: Identified missing Leads dan SKU mismatches.
- **Challenge**: Successfully parsed SQL dumps dan calculated Payment Status.
