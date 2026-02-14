
# Task 8: System Design — Real-Time Event Streaming untuk Monitoring Manufacturing

## Requirement

- Data masuk dari mesin (mock JSON/CSV)
- Harus masuk ke DWH dengan latency < 3 menit
- Harus scalable
- Harus bisa mendeteksi anomaly (spike temperature, output drop)

---

## Architecture Diagram

![Streaming Architecture](streaming_architecture.png)

---

## Pilihan Tools

| Komponen | Tool | Reasoning |
|---|---|---|
| **Message Broker** | Apache Kafka | Industry standard untuk high-throughput event streaming. Durable, replayable, partitioned. Alternatif: Redpanda (Kafka-compatible, lebih ringan). |
| **Stream Processor** | Apache Flink | True streaming (bukan micro-batch). Mendukung event-time processing, watermarking, dan stateful computation. Cocok untuk anomaly detection dengan windowed aggregation. |
| **Real-Time OLAP** | ClickHouse | Sub-second query latency untuk timeseries data. Compression ratio tinggi untuk sensor data. Materialized views untuk pre-computed dashboards. |
| **Batch Storage** | AWS S3 / MinIO (on-prem) | Parquet format untuk long-term archival. Cost-effective untuk data volume besar. |
| **Dashboard** | Grafana | Native ClickHouse datasource. Support live refresh (auto-poll setiap 5 detik). Alerting built-in. |
| **Alerting** | PagerDuty / Slack Webhook | Flink mengirim alert langsung ke PagerDuty untuk critical (mesin mati), ke Slack untuk warning (temp tinggi). |

---

## Teknik Handling Late Events

### Problem

Sensor data bisa tiba terlambat karena network issues, edge gateway buffering, atau mesin offline temporaris kemudian mengirim batch data lama.

### Solution: Event-Time Processing + Watermarking

```
Timeline:
|---[Window 10:00-10:05]---[Window 10:05-10:10]---|
                              ↑ Watermark: 10:07
                    Event arrives at 10:08 with timestamp 10:03
                    → Late! But within watermark → ACCEPTED
```

1. **Event-Time Processing**: Gunakan `event_timestamp` (dari sensor), bukan `processing_time` (waktu diterima Flink).
2. **Watermarking**: Set watermark = **5 menit**. Data yang tiba hingga 5 menit terlambat masih diterima dan dimasukkan ke window yang benar.
3. **Side Output (Late Data Channel)**: Data yang tiba setelah watermark → kirim ke Kafka topic `machine-events-late`. Akan di-proses oleh **batch correction job** (nightly Spark job) untuk update historical data di DWH.
4. **Allowed Lateness**: Untuk window aggregation kritis (OEE), set `allowedLateness = 10 menit` untuk memberikan buffer tambahan sebelum window result di-finalize.

---

## Retention Policy

| Tier | Storage | Retention | Use Case |
|---|---|---|---|
| **Hot** | Kafka (topics) | **7 hari** | Replay untuk debugging, reprocessing jika Flink job restart atau logic berubah. |
| **Warm** | ClickHouse (tables) | **90 hari** | Operational dashboards. Trend analysis bulan terakhir. Anomaly investigation. |
| **Cold** | S3 / Data Lake (Parquet) | **Indefinite** (5+ tahun) | Regulatory compliance. Root cause analysis historis. ML model training (prediksi failure). |

### Lifecycle Management

- ClickHouse: `ALTER TABLE ... DELETE WHERE event_date < today() - 90` (scheduled daily).
- S3: Lifecycle policy Auto → Glacier setelah 1 tahun (jika AWS).

---

## Backfill Strategy

### Skenario 1: Logic / Threshold Berubah

Jika anomaly detection threshold berubah (misalnya: temp alert dari >100°C jadi >95°C):

1. **Replay dari Kafka**: Reset consumer group offset ke 7 hari lalu. Flink akan re-process semua events dengan logic baru.
2. **Output**: ClickHouse di-update dengan aggregation baru.
3. **Duration**: ~30 menit untuk 7 hari data (tergantung throughput).

### Skenario 2: Historical Backfill (> 7 hari)

Jika perlu reprocess data lebih dari 7 hari (sudah expired dari Kafka):

1. **Source**: Baca dari Data Lake (S3 / Parquet files).
2. **Tool**: Apache Spark batch job (bukan Flink, untuk menghindari Kafka congestion).
3. **Target**: Tulis langsung ke ClickHouse dan/atau DWH.
4. **Isolation**: Gunakan dedicated ClickHouse table `machine_events_backfill`, lalu merge ke main table setelah validasi.

![Backfill Flow](backfill_flow.png)

### Skenario 3: New Machine Added

Jika mesin baru ditambahkan ke factory floor:

1. **No backfill needed** — mesin baru mulai produce data dari hari ini.
2. **Kafka**: Otomatis terpartisi jika partition strategy = `machine_id`.
3. **ClickHouse**: Schema flexible, kolom baru dari sensor baru otomatis di-infer.
