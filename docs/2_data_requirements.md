
# Task 2: Kebutuhan Data untuk Use Case "Revenue Forecast + Capacity Planning"

Stakeholder meminta model forecast revenue 3 bulan ke depan dan prediksi bottleneck manufacturing capacity. Berikut analisis data yang dibutuhkan.

---

## 1. Data yang Harus Dikumpulkan

### A. Revenue Forecasting

| Data | Field yang Dibutuhkan | Sumber | Reasoning |
|---|---|---|---|
| **Sales Leads** | `lead_id`, `lead_source`, `created_at`, `customer_name` | Sales Service (`sales_leads`) | Untuk menghitung **lead volume trend** dan conversion rate dari lead → appointment. Lead source menentukan channel effectivity. |
| **Appointments** | `appointment_id`, `lead_id`, `doctor_id`, `branch`, `scheduled_at`, `status` | Appointment Service (`appointments`) | Menentukan **appointment volume** per branch/doctor dan conversion rate dari appointment → treatment. Status (completed/cancelled/no-show) kunci untuk accurate forecast. |
| **Medical Records / Treatments** | `treatment_type`, `treatment_cost` | Medical Record Service (`medical_records`) | **Revenue per treatment type** — basis utama revenue forecast. Menghitung average revenue per appointment. |
| **Payment Slips** | `slip_id`, `appointment_id`, `total_cost`, `payment_method` | Medical Record Service (`slips`) | **Actual revenue realization** — berapa yang benar-benar dibayar vs yang di-invoice. Payment method mix untuk financial planning. |
| **Insurance Eligibility** | `patient_name`, `insurance_status`, `provider` | API Pihak Ketiga (`insurance_api_mock`) | Pasien dengan insurance aktif cenderung melakukan treatment lebih mahal → **revenue segmentation** dan prediksi payment probability. |

### B. Capacity Planning

| Data | Field yang Dibutuhkan | Sumber | Reasoning |
|---|---|---|---|
| **Doctor Schedules** | `doctor_id`, `branch`, `start_time`, `end_time` | Schedule Service (`schedules`) | Menghitung **available capacity** (jam tersedia) per branch per hari. Basis untuk utilization rate. |
| **Manufacturing Orders** | `order_id`, `sku`, `quantity`, `production_date`, `status` | Manufacturing Service (`manufacturing_orders`) | Menghitung **production throughput** per SKU dan **lead time** produksi. Kunci untuk prediksi bottleneck manufacturing. |
| **Appointment-to-Treatment Ratio** | Derived dari `appointments` + `medical_records` | Cross-service join | Menentukan berapa % appointment yang berujung pada treatment yang membutuhkan manufactured product → **demand signal** untuk manufacturing. |

---

## 2. Data yang Tidak Tersedia (Perlu Pipeline Baru)

| Data yang Dibutuhkan | Alasan Dibutuhkan | Rekomendasi |
|---|---|---|
| **Actual Treatment Duration** (menit per treatment) | Untuk menghitung **capacity utilization** secara akurat. Saat ini hanya ada `start_time`/`end_time` schedule, tapi tidak ada actual duration per treatment. | Tambahkan field `actual_start`, `actual_end` di Appointment Service. |
| **Patient Address / Geo-Location** | Untuk prediksi **demand per area** dan optimal branch placement. | Enrich dari Customer Service atau Google Maps API geocoding. |
| **Marketing Campaign Data** | Untuk korelasi **lead volume spike** dengan campaign spending → forecast yang lebih akurat. | Integrasi dengan Marketing Platform (Google Ads, Meta Ads) melalui API atau CSV export. |
| **Public Holiday Calendar** | **Seasonality factor** — appointment volume turun saat hari libur. | Buat pipeline yang mengambil data kalender libur nasional Indonesia dari API publik. |
| **Raw Material Inventory** | Untuk prediksi bottleneck manufacturing — apakah material cukup untuk memenuhi forecasted demand. | Integrasi dengan Inventory Management System. |

---

## 3. Data yang Tidak Diperlukan (Noise)

| Data | Alasan Dikeluarkan |
|---|---|
| **`gsheet_manual_adjustments` dengan type `'Invalid'`** | 20+ record dengan type "Invalid" tidak memiliki semantic meaning dan akan merusak data jika diterapkan. Harus di-filter sebelum diproses. |
| **`insurance_api_mock` dengan provider `'INVALID'`** | ~20% record memiliki `provider = 'INVALID'` — ini bukan provider nyata. Tidak bisa digunakan untuk segmentasi insurance. |
| **`insurance_api_mock` dengan provider `'None'`** | Pasien tanpa insurance provider tidak relevan untuk insurance-based revenue forecast, tapi tetap dihitung sebagai self-pay patient. |
| **`gsheet_manual_adjustments` dengan target `'unknown'`** | Adjustment yang tidak tahu ditujukan ke tabel mana → tidak bisa diterapkan, hanya noise. |
| **`manufacturing_orders` dengan `sku = 'SKU_UNKNOWN'`** | Tidak bisa di-map ke produk apapun. Harus di-exclude dari throughput calculation dan di-flag untuk perbaikan di upstream. |
| **Semua record dengan `treatment_cost = -1` di `slip_treatment`** | Ini sentinel value (bukan cost negatif riil). Harus di-replace dengan NULL dan di-exclude dari revenue calculation. |
