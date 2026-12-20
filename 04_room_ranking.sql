WITH room_totals AS (
    SELECT
        r.room_id,
        r.room_number,
        r.room_category_id,
        COALESCE(SUM(
            s.agreed_night_price * GREATEST(1, s.actual_check_out::date - s.check_in::date)
        ), 0) AS amount
    FROM hotel.rooms r
    LEFT JOIN hotel.stays s ON s.room_id = r.room_id AND s.status = 'completed'
    GROUP BY r.room_id
)
SELECT
    c.name AS "Категория",
    t.room_number AS "Номер",
    t.amount AS "Начислено",
    DENSE_RANK() OVER (
        PARTITION BY t.room_category_id ORDER BY t.amount DESC
    ) AS "Место",
    ROUND(100 * t.amount / NULLIF(
        SUM(t.amount) OVER (PARTITION BY t.room_category_id), 0
    ), 2) AS "Доля в категории, %"
FROM room_totals t
INNER JOIN hotel.room_categories c USING (room_category_id)
ORDER BY c.name, t.amount DESC, t.room_number;
