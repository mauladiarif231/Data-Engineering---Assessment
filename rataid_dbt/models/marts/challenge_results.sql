
WITH interaction AS (
    SELECT * FROM {{ source('challenge', 'interaction') }}
),
slip AS (
    SELECT * FROM {{ source('challenge', 'slip') }}
),
slip_item AS (
    SELECT * FROM {{ source('challenge', 'slip_item') }}
),
customer AS (
    SELECT * FROM {{ source('challenge', 'customer') }}
)

SELECT 
    i.id as interaction_id,
    i.interaction_date,
    c.name as customer_name,
    si.title as treatment_name,
    s.status as payment_status,
    CASE 
        WHEN s.status = 'COMPLETED' THEN 'Paid'
        WHEN s.status = 'NEW' THEN 'Unpaid'
        ELSE s.status 
    END as payment_status_label,
    si.price,
    si.subtotal
FROM interaction i
JOIN customer c ON i.customer_id = c.id
LEFT JOIN slip s ON s.interaction_id = i.id
LEFT JOIN slip_item si ON si.slip_id = s.id
