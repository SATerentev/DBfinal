WITH room_revenue AS (
    SELECT
        date_trunc('month', s.check_in::date + n.day_offset)::date AS month_start,
        SUM(s.agreed_night_price) AS room_amount
    FROM hotel.stays AS s
    CROSS JOIN generate_series(
        0, GREATEST(0, s.actual_check_out::date - s.check_in::date - 1)
    ) AS n(day_offset)
    WHERE s.status = 'completed'
    GROUP BY month_start
),
service_revenue AS (
    SELECT
        date_trunc('month', f.provided_on)::date AS month_start,
        SUM(o.agreed_price) AS service_amount
    FROM hotel.service_orders AS o
    INNER JOIN hotel.service_fulfillments AS f ON f.order_id = o.order_id
    GROUP BY month_start
),
monthly_totals AS (
    SELECT
        month_start,
        COALESCE(r.room_amount, 0) AS room_amount,
        COALESCE(s.service_amount, 0) AS service_amount
    FROM room_revenue AS r
    FULL JOIN service_revenue AS s USING (month_start)
)
SELECT
    month_start AS "Месяц",
    room_amount AS "Проживание",
    service_amount AS "Услуги",
    room_amount + service_amount AS "Всего",
    ROUND(100 * service_amount / NULLIF(room_amount + service_amount, 0), 2)
        AS "Доля услуг, %"
FROM monthly_totals
ORDER BY month_start;
