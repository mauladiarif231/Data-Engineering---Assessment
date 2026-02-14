
# Task 5: Identifikasi Data Quality Issues Menggunakan SQL

Berikut query SQL untuk menemukan 5 data quality issues yang diminta, beserta penjelasan dan rekomendasi perbaikan.

> **Engine**: DuckDB (compatible dengan PostgreSQL syntax)

---

## 1. Appointment yang Tidak Punya Sales Lead Terkait

### Query

```sql
SELECT
    a.appointment_id,
    a.lead_id,
    a.doctor_id,
    a.branch,
    a.scheduled_at,
    a.status
FROM raw.raw_appointments a
LEFT JOIN raw.raw_sales_leads sl ON a.lead_id = sl.lead_id
WHERE sl.lead_id IS NULL
ORDER BY a.appointment_id;
```

### Reasoning

Query ini melakukan LEFT JOIN dari `appointments` ke `sales_leads` berdasarkan `lead_id`, lalu memfilter record dimana tidak ada match (`sl.lead_id IS NULL`). Ini mengidentifikasi appointment yang "orphan" — tidak memiliki sumber lead yang valid.

### Dampak

- Sales funnel **tidak bisa diukur** — conversion rate dari lead → appointment menjadi inaccurate.
- Revenue attribution per channel (referral, walk-in, online) tidak bisa dihitung.

### Rekomendasi Perbaikan

| Tipe | Rekomendasi |
|---|---|
| **Operasional** | Enforcement di Appointment Service: appointment tidak bisa dibuat tanpa `lead_id` yang valid. Jika walk-in patient, auto-create lead terlebih dahulu. |
| **Pipeline** | Tambahkan dbt test `relationships` di `schema.yml` untuk mendeteksi orphan secara otomatis setiap run. Pindahkan orphan ke quarantine table. |

---

## 2. Manufacturing Order dengan SKU yang Tidak Pernah Muncul di Medical Record (Invalid SKU Mapping)

### Query

```sql
SELECT DISTINCT
    mo.sku,
    COUNT(*) as order_count,
    SUM(mo.quantity) as total_quantity
FROM raw.raw_manufacturing_orders mo
WHERE mo.sku NOT IN (
    SELECT DISTINCT treatment_type
    FROM raw.raw_medical_records
    WHERE treatment_type IS NOT NULL
      AND treatment_type != ''
)
GROUP BY mo.sku
ORDER BY order_count DESC;
```

### Reasoning

Query ini mengecek apakah setiap SKU yang ada di manufacturing orders juga ada sebagai `treatment_type` di medical records. Jika SKU tidak pernah muncul sebagai treatment, berarti ada **disconnect antara production dan clinical usage** — produk diproduksi tapi tidak pernah dipakai, atau mapping SKU ↔ treatment salah.

### Dampak

- Manufacturing memproduksi barang yang **tidak dibutuhkan** → waste resource.
- Atau sebaliknya, mapping salah menyebabkan demand forecasting error — produk yang dibutuhkan justru tidak diproduksi.

### Rekomendasi Perbaikan

| Tipe | Rekomendasi |
|---|---|
| **Operasional** | Buat **Product Master** terpusat yang menjadi single source of truth untuk SKU ↔ treatment_type mapping. Semua service harus merujuk ke master ini. |
| **Pipeline** | Filter `SKU_UNKNOWN` saat ingestion. Tambahkan `accepted_values` test di dbt untuk memvalidasi SKU terhadap product master. |

---

## 3. Jadwal Dokter yang Overlapped / Double-Booked

### Query

```sql
SELECT
    s1.schedule_id AS schedule_1,
    s2.schedule_id AS schedule_2,
    s1.doctor_id,
    s1.branch,
    s1.start_time AS s1_start,
    s1.end_time AS s1_end,
    s2.start_time AS s2_start,
    s2.end_time AS s2_end
FROM (
    SELECT schedule_id, doctor_id, branch,
           strptime(start_time, '%Y-%m-%d %H:%M') AS start_time,
           strptime(end_time, '%Y-%m-%d %H:%M') AS end_time
    FROM raw.raw_schedules
    WHERE start_time NOT LIKE '1900%'
      AND end_time NOT LIKE '1900%'
) s1
JOIN (
    SELECT schedule_id, doctor_id, branch,
           strptime(start_time, '%Y-%m-%d %H:%M') AS start_time,
           strptime(end_time, '%Y-%m-%d %H:%M') AS end_time
    FROM raw.raw_schedules
    WHERE start_time NOT LIKE '1900%'
      AND end_time NOT LIKE '1900%'
) s2
ON  s1.doctor_id = s2.doctor_id
AND s1.schedule_id < s2.schedule_id        -- avoid duplicates & self-join
AND s1.start_time < s2.end_time            -- overlap condition
AND s1.end_time > s2.start_time            -- overlap condition
ORDER BY s1.doctor_id, s1.start_time;
```

### Reasoning

Dua jadwal overlap jika: `start_A < end_B AND end_A > start_B`. Query ini mendeteksi semua pasangan jadwal yang overlap untuk dokter yang sama. Filter `1900-01-01` digunakan untuk mengecualikan placeholder dates yang invalid. Kondisi `s1.schedule_id < s2.schedule_id` menghindari duplikasi (pair A-B dan B-A).

### Dampak

- Dokter di-schedule di **dua tempat bersamaan** → pasien menunggu atau appointment dibatalkan.
- Menyebabkan overbooking dan **penurunan customer satisfaction**.

### Rekomendasi Perbaikan

| Tipe | Rekomendasi |
|---|---|
| **Operasional** | Implementasi **conflict check** di Schedule Service: reject jadwal baru jika overlap dengan jadwal existing untuk dokter yang sama. |
| **Pipeline** | Buat dbt model `stg_schedule_overlaps` yang mendeteksi overlap. Dashboard alert jika ditemukan overlap baru. |

---

## 4. Duplicate Patient (Berdasarkan Phone Number)

### Query

```sql
SELECT
    phone,
    COUNT(*) AS duplicate_count,
    STRING_AGG(CAST(lead_id AS VARCHAR), ', ') AS lead_ids,
    STRING_AGG(customer_name, ', ') AS customer_names
FROM raw.raw_sales_leads
WHERE phone IS NOT NULL
  AND phone != ''
GROUP BY phone
HAVING COUNT(*) > 1
ORDER BY duplicate_count DESC;
```

### Reasoning

Phone number seharusnya **unique per patient**. Jika ada multiple `lead_id` dengan phone number yang sama, ini bisa berarti:

1. **True duplicate** — pasien yang sama di-entry berkali-kali → data fragmented.
2. **Shared phone** — anggota keluarga menggunakan nomor yang sama (edge case yang valid, tapi tetap perlu diperhatikan).

### Dampak

- Pasien yang sama dihitung **beberapa kali** di sales funnel → inflated lead count dan inaccurate conversion rate.
- Komunikasi via SMS/WA bisa **mengirim pesan ganda** ke nomor yang sama.
- Riwayat medical record terpecah di multiple lead_id → dokter tidak punya complete patient history.

### Rekomendasi Perbaikan

| Tipe | Rekomendasi |
|---|---|
| **Operasional** | Implementasi **deduplication check** saat lead creation: jika phone sudah ada, merge ke existing lead, bukan buat baru. |
| **Pipeline** | Buat dbt model `stg_deduplicated_patients` yang menggabungkan duplicate leads berdasarkan phone. Gunakan `ROW_NUMBER()` untuk memilih record "master". |

---

## 5. Sales Lead / Appointment Tanpa Payment Confirmation

### Query

```sql
SELECT
    a.appointment_id,
    a.lead_id,
    sl.customer_name,
    a.branch,
    a.scheduled_at,
    a.status AS appointment_status,
    s.slip_id,
    s.total_cost,
    s.payment_method
FROM raw.raw_appointments a
LEFT JOIN raw.raw_sales_leads sl ON a.lead_id = sl.lead_id
LEFT JOIN raw.raw_slips s ON s.appointment_id = a.appointment_id
WHERE a.status = 'completed'
  AND (s.slip_id IS NULL                        -- tidak ada slip sama sekali
       OR s.total_cost <= 0                      -- slip ada tapi amount 0 atau negatif
       OR s.payment_method = 'invalid')          -- payment method invalid
ORDER BY a.scheduled_at DESC;
```

### Reasoning

Appointment yang berstatus `completed` seharusnya memiliki payment slip (slip) dengan `total_cost > 0` dan `payment_method` yang valid. Query ini mendeteksi 3 jenis masalah payment:

1. **No slip** — appointment selesai tapi tidak ada payment record.
2. **Zero/negative amount** — slip ada tapi amount = 0 atau negatif (kemungkinan error).
3. **Invalid payment method** — payment method = `'invalid'`, bukan cash/debit/credit/ewallet.

### Dampak

- **Revenue leakage** — treatment sudah dilakukan tapi pembayaran tidak tercatat.
- Financial reporting **understate** actual revenue.
- Risiko **fraud** jika payment confirmation sengaja tidak dicatat.

### Rekomendasi Perbaikan

| Tipe | Rekomendasi |
|---|---|
| **Operasional** | Workflow enforcement: appointment status tidak bisa di-set `completed` di sistem jika belum ada payment slip attached. Implementasi **mandatory payment step** sebelum closing appointment. |
| **Pipeline** | Flag unpaid completed appointments di daily data quality report. Set up alert ke Finance team jika jumlah unpaid appointments melebihi threshold (misalnya >10 per hari). |
