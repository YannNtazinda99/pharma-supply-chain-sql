PRAGMA foreign_keys = ON;

-- Q1: Medicines below safety stock
SELECT
    h.name  AS hospital_name,
    m.name  AS medicine_name,
    i.current_stock,
    i.safety_stock,
    (i.safety_stock - i.current_stock) AS shortfall
FROM inventory i
JOIN hospitals h ON h.id = i.hospital_id
JOIN medicines m ON m.id = i.medicine_id
WHERE i.current_stock < i.safety_stock
ORDER BY shortfall DESC;

-- Q2: Hospitals ranked by number of items below safety stock
SELECT
    h.name   AS hospital_name,
    COUNT(*) AS items_below_safety_stock
FROM inventory i
JOIN hospitals h ON h.id = i.hospital_id
WHERE i.current_stock < i.safety_stock
GROUP BY h.id, h.name
ORDER BY items_below_safety_stock DESC;

-- Q3: Overstocked medicines
SELECT
    h.name  AS hospital_name,
    m.name  AS medicine_name,
    i.current_stock,
    i.safety_stock,
    ROUND(CAST(i.current_stock AS REAL) / i.safety_stock, 2) AS overstock_multiple
FROM inventory i
JOIN hospitals h ON h.id = i.hospital_id
JOIN medicines m ON m.id = i.medicine_id
WHERE i.current_stock > (2 * i.safety_stock)
ORDER BY overstock_multiple DESC;

-- Q4: Top 10 most consumed medicines
SELECT
    m.name                 AS medicine_name,
    SUM(d.units_dispensed) AS total_units_dispensed,
    RANK() OVER (ORDER BY SUM(d.units_dispensed) DESC) AS rnk
FROM dispensing_history d
JOIN medicines m ON m.id = d.medicine_id
GROUP BY m.id, m.name
ORDER BY total_units_dispensed DESC
LIMIT 10;

-- Q5: Monthly consumption trends per medicine
SELECT
    strftime('%Y-%m', d.date) AS month,
    m.name                    AS medicine_name,
    SUM(d.units_dispensed)    AS total_dispensed
FROM dispensing_history d
JOIN medicines m ON m.id = d.medicine_id
GROUP BY month, m.id, m.name
ORDER BY month, total_dispensed DESC;

-- Q6: Average daily consumption per medicine
WITH daily_totals AS (
    SELECT medicine_id, date, SUM(units_dispensed) AS daily_total
    FROM dispensing_history
    GROUP BY medicine_id, date
)
SELECT
    m.name                        AS medicine_name,
    ROUND(AVG(dt.daily_total), 2) AS avg_daily_units,
    COUNT(DISTINCT dt.date)       AS total_days_observed
FROM daily_totals dt
JOIN medicines m ON m.id = dt.medicine_id
GROUP BY m.id, m.name
ORDER BY avg_daily_units DESC;

-- Q7: Average delivery delay per supplier
SELECT
    s.name                                           AS supplier_name,
    s.country,
    COUNT(o.id)                                      AS total_orders,
    COUNT(o.actual_delivery)                         AS delivered_orders,
    ROUND(AVG(
        julianday(o.actual_delivery) - julianday(o.expected_delivery)
    ), 2)                                            AS avg_delay_days
FROM orders o
JOIN suppliers s ON s.id = o.supplier_id
WHERE o.actual_delivery IS NOT NULL
GROUP BY s.id, s.name, s.country
ORDER BY avg_delay_days DESC;

-- Q8: Supplier late delivery rate
SELECT
    s.name                    AS supplier_name,
    COUNT(o.actual_delivery)  AS delivered_orders,
    SUM(CASE
        WHEN julianday(o.actual_delivery) > julianday(o.expected_delivery)
        THEN 1 ELSE 0
    END)                      AS late_orders,
    ROUND(100.0 * SUM(CASE
        WHEN julianday(o.actual_delivery) > julianday(o.expected_delivery)
        THEN 1 ELSE 0
    END) / NULLIF(COUNT(o.actual_delivery), 0), 1) AS late_delivery_pct
FROM orders o
JOIN suppliers s ON s.id = o.supplier_id
WHERE o.actual_delivery IS NOT NULL
GROUP BY s.id, s.name
ORDER BY late_delivery_pct DESC;

-- Q9: Hospitals with current stockouts
SELECT
    h.name          AS hospital_name,
    m.name          AS medicine_name,
    i.current_stock,
    MAX(dh.date)    AS last_dispensed_date
FROM inventory i
JOIN hospitals h ON h.id = i.hospital_id
JOIN medicines m ON m.id = i.medicine_id
LEFT JOIN dispensing_history dh
    ON dh.hospital_id = i.hospital_id
    AND dh.medicine_id = i.medicine_id
    AND dh.date >= date('2025-03-31', '-30 days')
WHERE i.current_stock <= 0
GROUP BY i.hospital_id, i.medicine_id, h.name, m.name, i.current_stock
ORDER BY h.name, m.name;

-- Q10: Days of stock left - CRITICAL / WARNING / OK
WITH avg_consumption AS (
    SELECT hospital_id, medicine_id,
        ROUND(AVG(units_dispensed), 2) AS avg_daily
    FROM dispensing_history
    WHERE date >= date('2025-03-31', '-30 days')
    GROUP BY hospital_id, medicine_id
),
min_lead AS (
    SELECT MIN(lead_time_days) AS min_lead_time FROM suppliers
)
SELECT
    h.name                         AS hospital_name,
    m.name                         AS medicine_name,
    i.current_stock,
    COALESCE(ac.avg_daily, 0)      AS avg_daily_consumption,
    CASE
        WHEN COALESCE(ac.avg_daily, 0) = 0 THEN NULL
        ELSE ROUND(CAST(i.current_stock AS REAL) / ac.avg_daily, 1)
    END                            AS days_of_stock_left,
    ml.min_lead_time               AS min_supplier_lead_time,
    CASE
        WHEN COALESCE(ac.avg_daily, 0) = 0 THEN 'UNKNOWN'
        WHEN (i.current_stock / ac.avg_daily) < ml.min_lead_time THEN 'CRITICAL'
        WHEN (i.current_stock / ac.avg_daily) < (ml.min_lead_time * 2) THEN 'WARNING'
        ELSE 'OK'
    END                            AS risk_flag
FROM inventory i
JOIN hospitals h ON h.id = i.hospital_id
JOIN medicines m ON m.id = i.medicine_id
LEFT JOIN avg_consumption ac
    ON ac.hospital_id = i.hospital_id AND ac.medicine_id = i.medicine_id
CROSS JOIN min_lead ml
ORDER BY
    CASE risk_flag WHEN 'CRITICAL' THEN 0 WHEN 'WARNING' THEN 1 ELSE 2 END,
    days_of_stock_left;

-- Q11: Medicines nearing their expiry
WITH last_receipt AS (
    SELECT o.hospital_id, oi.medicine_id, MAX(o.actual_delivery) AS last_receipt_date
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.id
    WHERE o.actual_delivery IS NOT NULL
    GROUP BY o.hospital_id, oi.medicine_id
)
SELECT
    h.name                AS hospital_name,
    m.name                AS medicine_name,
    lr.last_receipt_date,
    date(lr.last_receipt_date, '+' || m.expiry_days || ' days') AS approx_expiry_date,
    CAST(
        julianday(date(lr.last_receipt_date, '+' || m.expiry_days || ' days'))
        - julianday('2025-03-31') AS INTEGER
    )                     AS days_until_expiry
FROM last_receipt lr
JOIN hospitals h ON h.id = lr.hospital_id
JOIN medicines m ON m.id = lr.medicine_id
WHERE julianday(date(lr.last_receipt_date, '+' || m.expiry_days || ' days'))
    - julianday('2025-03-31') <= 90
ORDER BY days_until_expiry;

-- Q12: Top 5 medicines to reorder per hospital for this week
WITH avg_30 AS (
    SELECT hospital_id, medicine_id,
        ROUND(AVG(units_dispensed), 2) AS avg_daily
    FROM dispensing_history
    WHERE date >= date('2025-03-31', '-30 days')
    GROUP BY hospital_id, medicine_id
),
best_supplier AS (
    SELECT MIN(lead_time_days) AS min_lead FROM suppliers
),
scored AS (
    SELECT
        h.name                   AS hospital_name,
        m.name                   AS medicine_name,
        i.current_stock,
        i.safety_stock,
        COALESCE(a.avg_daily, 0) AS avg_daily_consumption,
        CASE WHEN COALESCE(a.avg_daily,0) = 0 THEN 9999
             ELSE ROUND(i.current_stock / a.avg_daily, 1) END AS days_of_stock_left,
        ROUND(COALESCE(a.avg_daily,0) * 30)                   AS recommended_qty,
        CASE WHEN COALESCE(a.avg_daily,0) = 0 THEN -9999
             ELSE ROUND((i.safety_stock - i.current_stock) / a.avg_daily, 1)
        END                      AS urgency_score,
        bs.min_lead,
        ROW_NUMBER() OVER (
            PARTITION BY i.hospital_id
            ORDER BY
                CASE WHEN COALESCE(a.avg_daily,0) = 0 THEN 9999
                     ELSE i.current_stock / a.avg_daily END
        ) AS rnk
    FROM inventory i
    JOIN hospitals h ON h.id = i.hospital_id
    JOIN medicines m ON m.id = i.medicine_id
    LEFT JOIN avg_30 a ON a.hospital_id = i.hospital_id AND a.medicine_id = i.medicine_id
    CROSS JOIN best_supplier bs
    WHERE i.current_stock < (1.5 * i.safety_stock)
)
SELECT
    hospital_name, medicine_name, current_stock, safety_stock,
    avg_daily_consumption, days_of_stock_left, recommended_qty, urgency_score,
    CASE
        WHEN days_of_stock_left < min_lead       THEN 'URGENT - order today'
        WHEN days_of_stock_left < (min_lead * 2) THEN 'Order this week'
        ELSE 'Plan reorder soon'
    END AS reason
FROM scored
WHERE rnk <= 5
ORDER BY hospital_name, urgency_score DESC;