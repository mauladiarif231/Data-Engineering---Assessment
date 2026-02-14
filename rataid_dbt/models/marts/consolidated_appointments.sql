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

-- Join: Leads -> Appointments -> Slips -> Treatments
SELECT
    a.appointment_id,
    l.lead_id,
    l.customer_name as lead_name,
    l.phone as lead_phone,
    a.doctor_id,
    a.branch,
    a.scheduled_at,
    s.slip_id,
    s.total_cost,
    s.payment_method as payment_status,
    t.treatment_type as treatment_name,
    t.treatment_cost as treatment_price
FROM
    appointments a
    LEFT JOIN leads l ON a.lead_id = l.lead_id
    LEFT JOIN slips s ON s.appointment_id = a.appointment_id
    LEFT JOIN treatments t ON t.slip_id = s.slip_id