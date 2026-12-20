BEGIN;
ANALYZE hotel.service_orders;
ANALYZE hotel.service_fulfillments;
ANALYZE hotel.stays;
ANALYZE hotel.rooms;
ANALYZE hotel.services;

CREATE TEMP VIEW daily_services AS
SELECT
    o.order_id AS "Заказ",
    r.room_number AS "Номер",
    v.name AS "Услуга",
    o.agreed_price AS "Цена",
    CASE WHEN f.order_id IS NULL THEN 'Нет подтверждения'
         ELSE 'Оказана' END AS "Статус",
    f.provided_on AS "Дата оказания"
FROM hotel.service_orders o
INNER JOIN hotel.stays s ON s.stay_id = o.stay_id
INNER JOIN hotel.rooms r ON r.room_id = s.room_id
INNER JOIN hotel.services v ON v.service_id = o.service_id
LEFT JOIN hotel.service_fulfillments f ON f.order_id = o.order_id
WHERE o.planned_date = DATE '2026-06-15'
ORDER BY f.order_id IS NOT NULL, r.room_number, o.order_id;

DO $$ BEGIN PERFORM * FROM daily_services; END $$;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM daily_services;

CREATE INDEX service_orders_planned_date_idx ON hotel.service_orders (planned_date);

DO $$ BEGIN PERFORM * FROM daily_services; END $$;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM daily_services;

ROLLBACK;
