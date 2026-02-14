
# Task 3: Rancangan Data Model Warehouse (Star Schema)

Star Schema yang dirancang untuk mendukung 4 dashboard utama:

1. Sales Funnel (Lead → Appointment → Conversion)
2. Manufacturing Throughput per SKU
3. Doctor Performance
4. Schedule Utilization per Branch

---

## Entity Relationship Diagram

![Star Schema ERD](dwh_star_schema.png)

---

## Fact Tables

### `fact_sales_funnel`

- **Dashboard**: Sales Funnel (Lead → Appointment → Conversion)
- **Grain**: Satu baris per **appointment**

| Field | Tipe | Deskripsi | Sumber |
|---|---|---|---|
| `funnel_key` | BIGINT (PK) | Surrogate key | Generated |
| `date_key` | INT (FK) | Tanggal appointment | `dim_date` |
| `patient_key` | INT (FK) | Pasien | `dim_patient` |
| `branch_key` | INT (FK) | Cabang | `dim_branch` |
| `lead_id` | VARCHAR | Natural key lead | Sales Service (`sales_leads.lead_id`) |
| `appointment_id` | INT | Natural key appointment | Appointment Service (`appointments.appointment_id`) |
| `lead_source` | VARCHAR | Channel sumber lead | Sales Service (`sales_leads.lead_source`) |
| `lead_created_at` | TIMESTAMP | Tanggal lead dibuat | Sales Service (`sales_leads.created_at`) |
| `appointment_status` | VARCHAR | Status (completed/cancelled/no-show) | Appointment Service (`appointments.status`) |
| `has_treatment` | BOOLEAN | Apakah ada treatment? | JOIN Medical Record Service |
| `treatment_revenue` | DECIMAL | Total revenue treatment | Medical Record Service (`medical_records.treatment_cost`) |
| `payment_amount` | DECIMAL | Jumlah pembayaran aktual | `slips.total_cost` |
| `is_converted` | BOOLEAN | Lead → Treatment = TRUE | Derived |
| `days_to_appointment` | INT | Selisih hari lead → appointment | Derived (`scheduled_at - created_at`) |

---

### `fact_manufacturing_throughput`

- **Dashboard**: Manufacturing Throughput per SKU
- **Grain**: Satu baris per **manufacturing order**

| Field | Tipe | Deskripsi | Sumber |
|---|---|---|---|
| `manufacturing_key` | BIGINT (PK) | Surrogate key | Generated |
| `date_key` | INT (FK) | Tanggal produksi | `dim_date` |
| `product_key` | INT (FK) | Produk/SKU | `dim_product` |
| `order_id` | INT | Natural key | Manufacturing Service (`manufacturing_orders.order_id`) |
| `sku` | VARCHAR | SKU code | Manufacturing Service (`manufacturing_orders.sku`) |
| `quantity_ordered` | INT | Jumlah dipesan | Manufacturing Service (`manufacturing_orders.quantity`) |
| `production_status` | VARCHAR | Status order (completed/pending/failed) | Manufacturing Service (`manufacturing_orders.status`) |
| `production_date` | DATE | Tanggal produksi | Manufacturing Service (`manufacturing_orders.production_date`) |
| `is_valid_sku` | BOOLEAN | SKU valid (bukan SKU_UNKNOWN) | Derived |

---

### `fact_doctor_performance`

- **Dashboard**: Doctor Performance (jumlah appointment, jenis treatment, revenue)
- **Grain**: Satu baris per **treatment per appointment per doctor**

| Field | Tipe | Deskripsi | Sumber |
|---|---|---|---|
| `performance_key` | BIGINT (PK) | Surrogate key | Generated |
| `date_key` | INT (FK) | Tanggal appointment | `dim_date` |
| `doctor_key` | INT (FK) | Dokter | `dim_doctor` |
| `product_key` | INT (FK) | Jenis treatment | `dim_product` |
| `appointment_id` | INT | Natural key appointment | Appointment Service (`appointments.appointment_id`) |
| `treatment_type` | VARCHAR | Jenis treatment | Medical Record Service (`medical_records.treatment_type`) |
| `treatment_revenue` | DECIMAL | Revenue per treatment | Medical Record Service (`medical_records.treatment_cost`) |
| `appointment_status` | VARCHAR | Status appointment | Appointment Service (`appointments.status`) |
| `branch` | VARCHAR | Cabang tempat appointment | Appointment Service (`appointments.branch`) |

---

### `fact_schedule_utilization`

- **Dashboard**: Schedule Utilization per Branch
- **Grain**: Satu baris per **schedule slot (per dokter per shift)**

| Field | Tipe | Deskripsi | Sumber |
|---|---|---|---|
| `utilization_key` | BIGINT (PK) | Surrogate key | Generated |
| `date_key` | INT (FK) | Tanggal schedule | `dim_date` |
| `doctor_key` | INT (FK) | Dokter | `dim_doctor` |
| `branch_key` | INT (FK) | Cabang | `dim_branch` |
| `schedule_id` | INT | Natural key | Schedule Service (`schedules.schedule_id`) |
| `scheduled_hours` | DECIMAL | Jam yang dijadwalkan | Derived (`end_time - start_time`) |
| `appointment_count` | INT | Jumlah appointment di slot ini | JOIN Appointment Service |
| `utilization_pct` | DECIMAL | % penggunaan slot | Derived (`appointment_count / max_capacity`) |
| `is_valid_schedule` | BOOLEAN | Schedule valid (bukan 1900-01-01) | Derived |

---

## Dimension Tables

### `dim_patient` (SCD Type 2)

| Field | Tipe | Deskripsi | Sumber |
|---|---|---|---|
| `patient_key` | INT (PK) | Surrogate key | Generated |
| `lead_id` | INT | Natural key | Sales Service (`sales_leads.lead_id`) |
| `customer_name` | VARCHAR | Nama (masked) | Sales Service (`sales_leads.customer_name`) |
| `phone` | VARCHAR | Telepon (masked) | Sales Service (`sales_leads.phone`) |
| `lead_source` | VARCHAR | Channel asal | Sales Service (`sales_leads.lead_source`) |
| `insurance_status` | VARCHAR | Status insurance | Insurance API (`insurance_api_mock.insurance_status`) |
| `insurance_provider` | VARCHAR | Provider | Insurance API (`insurance_api_mock.provider`) |
| `valid_from` | TIMESTAMP | SCD2: mulai berlaku | Generated |
| `valid_to` | TIMESTAMP | SCD2: berhenti berlaku | Generated |
| `is_current` | BOOLEAN | SCD2: record aktif | Generated |

### `dim_doctor`

| Field | Tipe | Deskripsi | Sumber |
|---|---|---|---|
| `doctor_key` | INT (PK) | Surrogate key | Generated |
| `doctor_id` | INT | Natural key | Appointment Service / Schedule Service |
| `doctor_name` | VARCHAR | Nama dokter | Staff table (Challenge ERD) |
| `specialization` | VARCHAR | Spesialisasi | Staff table |

### `dim_branch`

| Field | Tipe | Deskripsi | Sumber |
|---|---|---|---|
| `branch_key` | INT (PK) | Surrogate key | Generated |
| `branch_name` | VARCHAR | Nama cabang | Appointment Service (`appointments.branch`) |
| `location` | VARCHAR | Lokasi | Master data (perlu dibuat) |

### `dim_product`

| Field | Tipe | Deskripsi | Sumber |
|---|---|---|---|
| `product_key` | INT (PK) | Surrogate key | Generated |
| `sku` | VARCHAR | Kode SKU | Manufacturing Service (`manufacturing_orders.sku`) |
| `treatment_type` | VARCHAR | Jenis treatment | Medical Record Service (`medical_records.treatment_type`) / `slip_treatment.treatment_type` |
| `product_name` | VARCHAR | Nama produk | Product master (perlu dibuat) |
| `category` | VARCHAR | Kategori | Derived / Master data |

### `dim_date`

| Field | Tipe | Deskripsi | Sumber |
|---|---|---|---|
| `date_key` | INT (PK) | Format YYYYMMDD | Generated |
| `full_date` | DATE | Tanggal lengkap | Generated |
| `day_of_week` | VARCHAR | Senin-Minggu | Derived |
| `day_of_month` | INT | 1-31 | Derived |
| `month` | INT | 1-12 | Derived |
| `month_name` | VARCHAR | Januari-Desember | Derived |
| `quarter` | INT | 1-4 | Derived |
| `year` | INT | Tahun | Derived |
| `is_weekend` | BOOLEAN | Sabtu/Minggu | Derived |
| `is_holiday` | BOOLEAN | Hari libur nasional | External (kalender libur) |
