
# Task 1: Identifikasi Risiko Data & Business Impact

Dari seluruh data yang tersedia (microservice DB, Google Sheet, API pihak ketiga), berikut adalah **5 potensi masalah data paling kritikal** yang dapat menghambat bisnis.

---

## 1. Orphaned & Invalid Foreign Key References

| Aspek | Detail |
|---|---|
| **Deskripsi** | Banyak record yang *orphan* (tidak punya relasi ke tabel induk). Contoh: appointment dengan `lead_id` yang tidak ada di `sales_leads`, serta `scheduled_at` berisi `INVALID_DATE`. Di `schedules`, beberapa `start_time`/`end_time` berisi `1900-01-01 00:00` (placeholder, bukan data nyata). |
| **Dampak Bisnis** | Sales funnel **tidak bisa diukur** secara akurat — konversi lead → appointment tidak terhitung. Revenue forecast menjadi tidak reliable karena data appointment tidak bisa di-trace ke sumber lead. Jadwal dokter yang invalid menyebabkan **double-booking** dan kehilangan pasien. |
| **Prioritas** |  **High** |
| **Rekomendasi Mitigasi** | 1. Tambahkan **referential integrity checks** di ETL pipeline (dbt tests: `relationships`). 2. Pisahkan record invalid ke `_quarantine` table untuk review manual. 3. Perkuat validasi di level aplikasi microservice (reject appointment tanpa valid `lead_id`). |

---

## 2. Negative & Anomalous Financial Values

| Aspek | Detail |
|---|---|
| **Deskripsi** | Ditemukan `treatment_cost` negatif di `medical_records` (contoh: -200000), `total_cost` negatif di `slips` (contoh: -100000), `quantity` negatif di `manufacturing_orders`, dan `treatment_cost = -1` di `slip_treatment` (kemungkinan sentinel value untuk "belum diisi"). |
| **Dampak Bisnis** | Revenue reporting **understated** — total revenue dihitung lebih rendah dari seharusnya. Negative cost bisa menyebabkan **refund yang tidak sah** jika di-proses oleh billing system. Manufacturing planning terganggu oleh quantity negatif yang merusak perhitungan demand. |
| **Prioritas** |  **High** |
| **Rekomendasi Mitigasi** | 1. Tambahkan **data quality rule**: `treatment_cost >= 0`, `total_cost >= 0`, `quantity > 0`. 2. Replace sentinel value `-1` dengan `NULL` di staging layer, lalu flag sebagai `is_cost_missing = TRUE`. 3. Buat alerting jika jumlah record negatif melebihi threshold (misalnya >5% dari total). |

---

## 3. Missing & Incomplete Records Across Services

| Aspek | Detail |
|---|---|
| **Deskripsi** | Data kritis yang hilang tersebar di banyak tabel: `phone` NULL di `sales_leads` (~beberapa leads), `doctor_id` NULL di `appointments`, `treatment_type` kosong di `medical_records` dan `slip_treatment`, `status` kosong di `appointments`, `sku = 'SKU_UNKNOWN'` di `manufacturing_orders`. |
| **Dampak Bisnis** | Tidak bisa menghubungi leads tanpa `phone` → **kehilangan potensi konversi**. Appointment tanpa `doctor_id` tidak bisa ditrack untuk doctor performance dashboard. Treatment tanpa type menyebabkan **revenue per treatment category** tidak akurat. Manufacturing dengan `SKU_UNKNOWN` tidak bisa di-map ke produk → **production planning error**. |
| **Prioritas** |  **High** |
| **Rekomendasi Mitigasi** | 1. Implementasi **NOT NULL constraint** di level aplikasi untuk field kritikal (`phone`, `doctor_id`, `sku`). 2. Di ETL, buat staging layer yang memisahkan `complete_records` vs `incomplete_records`. 3. Dashboard monitoring: tampilkan **% completeness rate** per tabel per hari untuk mendorong perbaikan di upstream. |

---

## 4. Uncontrolled Google Sheet Manual Adjustments

| Aspek | Detail |
|---|---|
| **Deskripsi** | File `gsheet_manual_adjustments.csv` memiliki 100 entry koreksi manual dengan masalah serius: `target_table = 'unknown'` (tidak jelas tabel mana yang dikoreksi), `type = 'Invalid'` (adjustment yang tidak valid), `old_value`/`new_value` kosong atau berisi data yang tidak match (misalnya old=`SKUA`, new=`150000` — mixing SKU dengan angka). Tidak ada audit trail siapa yang melakukan perubahan. |
| **Dampak Bisnis** | Manual override tanpa validasi bisa **merusak data yang sudah benar**. Adjustment dengan `target_table = 'unknown'` tidak bisa diterapkan → **koreksi gagal tapi tidak terdeteksi**. Tanpa audit trail, tidak bisa di-trace jika terjadi manipulasi data keuangan → risiko **compliance dan audit**. |
| **Prioritas** |  **Medium** |
| **Rekomendasi Mitigasi** | 1. Tambahkan validasi di pipeline: reject adjustment jika `target_table = 'unknown'` atau `type = 'Invalid'`. 2. Implementasi **approval workflow** untuk manual adjustments (maker-checker). 3. Tambahkan kolom `adjusted_by` dan `approved_by` ke Google Sheet. 4. Idealnya, migrasi ke **admin panel** dengan proper access control, bukan GSheet. |

---

## 5. PII & PHI Exposure (Data Privacy Compliance Risk)

| Aspek | Detail |
|---|---|
| **Deskripsi** | Data `customer_name` dan `phone` tersimpan sebagai plain text di CSV (`sales_leads`). Data medis (`treatment_type`, `notes`) di `medical_records` adalah Protected Health Information (PHI). Insurance API mengembalikan `patient_name` dan `insurance_status` tanpa enkripsi. Semua data ini berpindah antar service tanpa masking. |
| **Dampak Bisnis** | Pelanggaran **UU PDP (Pelindungan Data Pribadi)** Indonesia dan potensi **denda/sanksi regulasi**. Kebocoran data medis pasien bisa menyebabkan **tuntutan hukum** dan kehilangan kepercayaan pasien. Reputasi bisnis rusak jika terjadi data breach. |
| **Prioritas** |  **Medium** |
| **Rekomendasi Mitigasi** | 1. Implementasi **Data Masking/Tokenization** untuk kolom PII (`phone`, `customer_name`, `email`) saat ingestion ke Data Warehouse. 2. Enkripsi data at-rest (DuckDB encryption atau storage-level encryption). 3. Terapkan **RBAC (Role-Based Access Control)** — hanya tim tertentu yang bisa akses data PII. 4. Untuk PHI (`medical_records`), terapkan **column-level security** dan audit log setiap akses. |

