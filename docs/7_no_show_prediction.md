
# Task 7: Pendekatan No-Show Prediction

> Business Request: "Bantu buatkan analytic untuk mendeteksi pasien yang kemungkinan tidak datang (no-show prediction). Kami tidak tahu butuh data apa."

---

## 1. Langkah Investigasi Awal

1. **Definisikan "No-Show"**: Klarifikasi dengan stakeholder — apakah no-show = appointment dengan status `cancelled` saja, atau juga termasuk yang `status` kosong (NULL)? Berapa menit keterlambatan dianggap no-show?
2. **Hitung Baseline No-Show Rate**: Query historical data — `COUNT(status = 'cancelled') / COUNT(*)` per bulan. Jika rate < 5%, mungkin tidak worth investment besar. Jika > 15%, high impact.
3. **Exploratory Data Analysis (EDA)**:
   - Korelasi no-show dengan `day_of_week`, `time_of_day`, `branch`, `doctor_id`.
   - Distribusi no-show per `lead_source` — apakah leads dari channel tertentu lebih sering no-show?
   - Seasonality check — bulan puasa, hari libur, cuaca.
4. **Stakeholder Interview**: Tanya front-desk staff tentang alasan umum pembatalan (macet, lupa, merasa sudah sembuh, takut).

---

## 2. Data yang Mungkin Relevan

| Data | Field | Reasoning |
|---|---|---|
| **Appointment History** | `appointment_id`, `scheduled_at`, `status`, `branch`, `doctor_id` | Patterns: pasien yang no-show 2x cenderung no-show lagi. Time & day patterns. |
| **Patient Demographics** | `customer_name`, `phone`, `lead_source` | Lead source bisa jadi proxy untuk engagement level (referral vs ads). |
| **Booking Lead Time** | Derived: `scheduled_at - created_at` | Booking yang terlalu jauh (>30 hari) cenderung higher no-show. |
| **Treatment History** | `treatment_type`, `treatment_cost` | Pasien yang tahu treatment mahal mungkin lebih committed (sunk cost) atau justru cancel karena takut biaya. |
| **Insurance Status** | `insurance_status`, `provider` | Pasien dengan insurance aktif mungkin lebih committed karena coverage. |
| **Schedule Slot** | `start_time`, `end_time` | Slot pagi hari mungkin punya higher no-show (orang telat bangun). |
| **Previous Payment** | `payment_method`, `total_cost` | Pasien yang sudah pernah bayar (existing customer) vs first-timer. |

---

## 3. Data yang Belum Tersedia dan Perlu Dibuat Tracking

| Data Missing | Cara Mengumpulkan | Priority |
|---|---|---|
| **Reminder/Confirmation History** | Log dari SMS gateway/WhatsApp API (apakah reminder terkirim? Apakah pasien reply "confirm"?) | High — reminder confirmation adalah predictor terkuat no-show. |
| **Jarak Patient → Clinic** | Geocode alamat pasien (dari `customer.address`) → hitung jarak ke branch. | Medium |
| **Riwayat Reschedule** | Track berapa kali pasien reschedule sebelum akhirnya datang/cancel. Saat ini tidak ada field ini. | Medium |
| **Cuaca (Weather Data)** | API cuaca historis (OpenWeather). Hujan berat → higher no-show. | Low |
| **Wait Time in Clinic** | Waktu tunggu pasien di lobby (dari check-in ke treatment start). Lama menunggu → future no-show. | Medium |

---

## 4. Feature Engineering (Tanpa Coding)

| Feature | Tipe | Deskripsi |
|---|---|---|
| `historical_noshow_rate` | Float | % no-show pasien ini dalam 6 bulan terakhir |
| `booking_lead_days` | Int | Selisih hari antara booking dan appointment |
| `day_of_week` | Categorical | Senin-Minggu (one-hot encoded) |
| `hour_of_day` | Int | Jam appointment (06-22) |
| `is_first_visit` | Boolean | Apakah ini kunjungan pertama? |
| `avg_treatment_cost` | Float | Rata-rata biaya treatment sebelumnya |
| `insurance_active` | Boolean | Apakah insurance aktif? |
| `reminder_confirmed` | Boolean | Apakah pasien confirm reminder? (jika data tersedia) |
| `distance_to_clinic_km` | Float | Jarak rumah ke klinik (jika data tersedia) |
| `reschedule_count` | Int | Berapa kali appointment ini di-reschedule |
| `days_since_last_visit` | Int | Hari sejak kunjungan terakhir (recency) |

**Model yang Disarankan**: **XGBoost** atau **LightGBM** — tree-based models yang handle tabular data dan mix of categorical/numerical features dengan baik. Memberikan feature importance untuk explainability.

**Metric Evaluasi**: **F1-Score** (balance Precision dan Recall). Kita ingin minimize False Negative (prediksi datang tapi sebenarnya no-show) sambil tidak terlalu banyak False Positive yang merusak patient experience.

---

## 5. Risiko Bias & Etika

| Risiko | Deskripsi | Mitigasi |
|---|---|---|
| **Geographic Bias** | Model bisa "belajar" bahwa pasien dari area tertentu (jarak jauh) selalu no-show → overbooking slot tersebut → pasien dari daerah tersebut malah dirugikan. | Jangan gunakan lokasi spesifik sebagai feature. Gunakan `distance_km` yang continuous, bukan area name. |
| **Socioeconomic Bias** | Pasien dengan `payment_method = cash` atau `no insurance` bisa jadi proxy untuk income level → diskriminasi tidak langsung. | Monitor False Positive Rate per segment. Pastikan model tidak disproportionately flag pasien self-pay. |
| **Overbooking Risk** | Jika bisnis menggunakan prediction untuk double-booking slot → pasien yang datang bisa ditolak atau menunggu lama. | Set policy: **overbooking max 10%** per slot. Pasien yang datang harus selalu dilayani. |
| **Self-Fulfilling Prophecy** | Jika model memprediksi no-show → klinik mengurangi reminder/follow-up → pasien benar-benar no-show karena tidak diingatkan. | Justru sebaliknya: gunakan prediction untuk **menambah** reminder bagi high-risk patients, bukan mengurangi service. |

---

## 6. Estimasi Effort vs. Impact Bisnis

### Effort Breakdown

| Phase | Durasi | Resource | Deliverable |
|---|---|---|---|
| Data Preparation & Feature Store | 1 minggu | 1 DE + 1 DS | Feature table di DWH |
| Model Development & Training | 2 minggu | 1 DS | Trained model + evaluation report |
| API Deployment & Integration | 1 minggu | 1 DE + 1 Backend Dev | REST API returning no-show probability |
| **Total** | **4 minggu** | **2-3 orang** | Production-ready prediction |

### Impact Estimation

| Metric | Current State | Target | Value |
|---|---|---|---|
| No-Show Rate | ~15% (asumsi) | ~10% (5% improvement) | Recovery ~5% lost revenue |
| Revenue Impact (annual) | Jika monthly revenue = IDR 500M, 15% loss = IDR 75M/bulan | Recover 5% = IDR 25M/bulan | **+IDR 300M/tahun** |
| Secondary Benefit | N/A | Better scheduling, less idle doctor time | Improved doctor utilization rate |

### ROI Assessment

- **Development Cost**: ~4 minggu × 3 orang × IDR 30M/orang/bulan ≈ **IDR 90M** (one-time).
- **Annual Recovery**: ~**IDR 300M/tahun**.
- **Payback Period**: **< 4 bulan**.
- **Recommendation**: **Go** — high ROI, manageable effort.
