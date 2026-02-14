WITH appointments AS (
    SELECT * FROM {{ source('raw', 'raw_appointments') }}
),
sales_leads AS (
    SELECT * FROM {{ source('raw', 'raw_sales_leads') }}
),
manufacturing AS (
    SELECT * FROM {{ source('raw', 'raw_manufacturing_orders') }}
),
medical_records AS (
    SELECT * FROM {{ source('raw', 'raw_medical_records') }}
),
schedules AS (
    SELECT * FROM {{ source('raw', 'raw_schedules') }}
)

-- 1. Appointment without sales lead

SELECT 'Appointment without Sales Lead' as issue_type, appointment_id::VARCHAR as reference_id, 'appointments' as source_table
FROM appointments
LEFT JOIN sales_leads ON appointments.lead_id = sales_leads.lead_id
WHERE sales_leads.lead_id IS NULL

UNION ALL

-- 2. Manufacturing SKU not in Medical Record

SELECT 'Manufacturing SKU not in Medical Record', order_id::VARCHAR, 'manufacturing_orders'
FROM manufacturing m
WHERE NOT EXISTS (
    SELECT 1 FROM medical_records mr WHERE mr.treatment_type = m.sku
)

UNION ALL

-- 3. Duplicate Patient Data (Phone)
SELECT 'Duplicate Patient Data (Phone)', phone, 'sales_leads'
FROM (
        SELECT phone, COUNT(*) as cnt
        FROM sales_leads
        GROUP BY
            phone
        HAVING
            COUNT(*) > 1
    ) sub
UNION ALL

-- 4. Schedule Overlap
SELECT 'Schedule Overlap', CAST(s1.schedule_id AS VARCHAR), 'schedules'
FROM (
        SELECT
            schedule_id, doctor_id, strptime (start_time, '%Y-%m-%d %H:%M') as start_ts, strptime (end_time, '%Y-%m-%d %H:%M') as end_ts
        FROM schedules
    ) s1
    JOIN (
        SELECT
            schedule_id, doctor_id, strptime (start_time, '%Y-%m-%d %H:%M') as start_ts, strptime (end_time, '%Y-%m-%d %H:%M') as end_ts
        FROM schedules
    ) s2 ON s1.doctor_id = s2.doctor_id
    AND s1.schedule_id <> s2.schedule_id
    AND s1.start_ts < s2.end_ts
    AND s1.end_ts > s2.start_ts