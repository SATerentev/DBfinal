BEGIN;
SET LOCAL search_path TO hotel, pg_catalog;

DO $$
BEGIN
    IF EXISTS (SELECT FROM employees) OR EXISTS (SELECT FROM clients)
       OR EXISTS (SELECT FROM room_categories) OR EXISTS (SELECT FROM service_categories)
    THEN
        RAISE EXCEPTION 'Для демонстрации нужна пустая схема hotel';
    END IF;
END $$;

INSERT INTO employees (last_name, first_name, job_title, phone, email)
SELECT surname, given_name, 'Администратор', 'demo-' || n, 'admin' || n || '@example.org'
FROM (VALUES
    (1, 'Костава', 'Джорджи'), (2, 'Кеннеди', 'Леон'),
    (3, 'Эшкрофт', 'Грейс'), (4, 'Валентайн', 'Джилл')
) AS staff(n, surname, given_name)
ORDER BY n;

INSERT INTO accounts (employee_id, login, password_hash, created_at, is_blocked)
SELECT employee_id, split_part(email, '@', 1), 'demo-only', timestamp '2024-01-01', false
FROM employees
UNION ALL
SELECT employee_id, 'old_admin', 'demo-only', timestamp '2023-01-01', true
FROM employees WHERE email = 'admin1@example.org';

INSERT INTO room_categories (name, capacity, base_night_price) VALUES
    ('Стандарт', 2, 3800), ('Комфорт', 2, 5100),
    ('Семейный', 4, 6500), ('Люкс', 3, 9100);

INSERT INTO rooms (room_number, floor_number, room_category_id, night_price)
SELECT (floor_no * 100 + pos)::text, floor_no, c.room_category_id,
       CASE WHEN pos = 10 THEN c.base_night_price + 600 END
FROM generate_series(1, 10) AS floor_no
CROSS JOIN generate_series(1, 10) AS pos
JOIN room_categories c ON c.name = CASE
    WHEN pos <= 4 THEN 'Стандарт' WHEN pos <= 7 THEN 'Комфорт'
    WHEN pos <= 9 THEN 'Семейный' ELSE 'Люкс' END
ORDER BY floor_no, pos;

WITH named_guests (n, first_name, last_name) AS (
    VALUES
        ( 1, 'Геральт', 'Ривийский'),
        ( 2, 'Сидоджи', 'Джонсон'),
        ( 3, 'Джейсон', 'Дюваль'),
        ( 4, 'Джон', 'Марстон'),
        ( 5, 'Крис', 'Редфилд'),
        ( 6, 'Коэн', 'ИзЛаслеа'),
        ( 7, 'Джеймс', 'Бонд'),
        ( 8, 'Уильям', 'Бласковиц'),
        ( 9, 'Рейзор', 'Каллахен'),
        (10, 'Алекс', 'Мерсер'),
        (11, 'Джонни', 'Гет'),
        (12, 'Эцио', 'Аудиторе'),
        (13, 'Корво', 'Аттано'),
        (14, 'Томми', 'Анджело'),
        (15, 'Вито', 'Скалетта'),
        (16, 'Ли', 'Эверетт'),
        (17, 'Артём', 'Чёрный'),
        (18, 'Люсия', 'Каминос'),
        (19, 'Артур', 'Морган'),
        (20, 'Нико', 'Беллик'),
        (21, 'Томми', 'Версетти'),
        (22, 'Франклин', 'Клинтон'),
        (23, 'Сэм', 'Фишер'),
        (24, 'Лара', 'Крофт'),
        (25, 'Джонни', 'Сильверхенд'),
        (26, 'Джеки', 'Уэллс'),
        (27, 'Саймон', 'Райли'),
        (28, 'Итан', 'Уинтерс'),
        (29, 'Ваас', 'Монтенегро'),
        (30, 'Джон', 'Уик'),
        (31, 'Джек', 'Воробей'),
        (32, 'Гарри', 'Поттер'),
        (33, 'Тони', 'Старк'),
        (34, 'Питер', 'Паркер'),
        (35, 'Тайлер', 'Дёрден'),
        (36, 'Форрест', 'Гамп'),
        (37, 'Томас', 'Андерсон'),
        (38, 'Доминик', 'Торетто'),
        (39, 'Энакин', 'Скайуокер'),
        (40, 'Уолтер', 'Уайт'),
        (41, 'Джесси', 'Пинкман'),
        (42, 'Сол', 'Гудман'),
        (43, 'Томас', 'Шелби'),
        (44, 'Декстер', 'Морган'),
        (45, 'Джон', 'Сноу'),
        (46, 'Шерлок', 'Холмс'),
        (47, 'Рик', 'Граймс'),
        (48, 'Дэрил', 'Диксон'),
        (49, 'Шелдон', 'Купер'),
        (50, 'Райан', 'Гослинг'),
        (51, 'Стэнли', 'Ипкисс'),
        (52, 'Джон', 'Коннор'),
        (53, 'Билли', 'Бутчер'),
        (54, 'Майкл', 'Майерс'),
        (55, 'Гена', 'Букин'),
        (56, 'Гомер', 'Симпсон'),
        (57, 'Питер', 'Гриффин'),
        (58, 'Губка Боб', 'Квадратные Штаны'),
        (59, 'Лайт', 'Ягами'),
        (60, 'Леви', 'Аккерман'),
        (61, 'Сатору', 'Годжо'),
        (62, 'Кэн', 'Канэки'),
        (63, 'Саске', 'Учиха')
)
INSERT INTO clients (last_name, first_name, birth_date, citizenship, document_type,
                     document_series, document_number, document_issued_on, document_issued_by, phone)
SELECT COALESCE(g.last_name, (ARRAY['Морозов','Лазарев','Соколов','Исаев','Смирнов','Крылов','Волков'])[1 + n % 7]),
       COALESCE(g.first_name, (ARRAY['Алексей','Михаил','Роман','Денис','Никита'])[1 + n % 5]),
       date '1965-01-01' + (n * 29 % 13000), 'Россия', 'Учебный документ',
       'ТЕСТ', lpad(n::text, 6, '0'), date '2022-06-01', 'Учебный отдел', 'demo-client-' || n
FROM generate_series(1, 2400) AS series(n)
LEFT JOIN named_guests g USING (n)
ORDER BY n;

INSERT INTO service_categories (name) VALUES ('Питание'), ('Транспорт'), ('Бытовые услуги');
INSERT INTO services (service_category_id, name, price)
SELECT c.service_category_id, v.title, v.price
FROM (VALUES
    ('Питание', 'Завтрак', 650), ('Питание', 'Ужин', 1100),
    ('Транспорт', 'Трансфер', 1900), ('Транспорт', 'Парковка', 400),
    ('Бытовые услуги', 'Стирка', 350), ('Бытовые услуги', 'Глажка', 200)
) AS v(category, title, price)
JOIN service_categories c ON c.name = v.category
ORDER BY v.title;

CREATE TEMP TABLE visits ON COMMIT DROP AS
WITH slots AS (
    SELECT r.room_id, row_number() OVER (ORDER BY r.room_id)::integer - 1 AS i,
           COALESCE(r.night_price, c.base_night_price) AS price
    FROM rooms r JOIN room_categories c USING (room_category_id)
)
SELECT r.room_id, a.account_id, g.client_id, companion.client_id AS companion_id,
       date '2025-01-01' + k * 4 + r.i % 2 + time '14:00' AS arrival,
       CASE WHEN k = 179 THEN 3 ELSE 1 + (k + r.i + (k * r.i % 7)) % 3 END AS nights,
       r.price - CASE WHEN (k + r.i) % 7 = 0 THEN 300 ELSE 0 END AS price,
       CASE WHEN k = 179 THEN 'active'
            WHEN (k * 7 + r.i) % 23 = 0 THEN 'cancelled'
            WHEN (k * 7 + r.i) % 23 = 1 THEN 'no_show'
            WHEN (k + r.i) % 4 = 0 THEN 'walk_in'
            ELSE 'checked_in' END AS kind
FROM slots r
CROSS JOIN generate_series(0, 179) AS k
JOIN accounts a ON a.login = 'admin' || (1 + (k + r.i) % 4)
JOIN clients g ON g.document_number = lpad((1 + (k % 12) * 100 + r.i)::text, 6, '0')
JOIN clients companion ON companion.document_number = lpad((1201 + (k % 12) * 100 + r.i)::text, 6, '0')
WHERE k < 179 OR (r.i < 20 AND r.i % 2 = 0);

INSERT INTO bookings (room_id, admin_account_id, guest_last_name, guest_first_name,
                      contact_phone, created_at, planned_check_in, planned_check_out,
                      agreed_night_price, status, cancellation_reason, comment)
SELECT v.room_id, v.account_id, c.last_name, c.first_name, c.phone,
       v.arrival - interval '10 days', v.arrival, v.arrival + v.nights * interval '1 day' - interval '2 hours',
       v.price, v.kind, CASE WHEN v.kind = 'cancelled' THEN 'Изменились планы' END,
       CASE WHEN c.first_name = 'Тайлер' AND c.last_name = 'Дёрден'
            THEN 'При заселении гость просит называть его «Рассказчик».' END
FROM visits v JOIN clients c USING (client_id)
WHERE v.kind IN ('checked_in', 'cancelled', 'no_show');

INSERT INTO stays (booking_id, room_id, admin_account_id, main_client_id, check_in,
                   expected_check_out, actual_check_out, agreed_night_price, status)
SELECT b.booking_id, v.room_id, v.account_id, v.client_id, v.arrival,
       v.arrival + v.nights * interval '1 day' - interval '2 hours',
       CASE WHEN v.kind <> 'active' THEN v.arrival + v.nights * interval '1 day' - interval '3 hours' END,
       v.price, CASE WHEN v.kind = 'active' THEN 'active' ELSE 'completed' END
FROM visits v
LEFT JOIN bookings b ON b.room_id = v.room_id AND b.planned_check_in = v.arrival
WHERE v.kind IN ('checked_in', 'walk_in', 'active')
ORDER BY v.arrival, v.room_id;

INSERT INTO stay_guests (stay_id, client_id, arrived_at, departed_at)
SELECT stay_id, main_client_id, check_in, actual_check_out FROM stays
UNION ALL
SELECT s.stay_id, v.companion_id, s.check_in + interval '1 hour', s.actual_check_out
FROM stays s JOIN visits v ON v.room_id = s.room_id AND v.arrival = s.check_in
WHERE s.stay_id % 3 = 0;

WITH catalog AS (
    SELECT service_id, price, row_number() OVER (ORDER BY service_id) AS n FROM services
)
INSERT INTO service_orders (stay_id, service_id, admin_account_id, ordered_at, planned_date, agreed_price)
SELECT s.stay_id, c.service_id, s.admin_account_id, s.check_in + interval '30 minutes',
       s.check_in::date + ((j - 1) % (s.expected_check_out::date - s.check_in::date))::integer,
       CASE WHEN s.stay_id % 8 = 0 THEN c.price * 0.90 ELSE c.price END
FROM stays s
CROSS JOIN generate_series(1, 4) AS j
JOIN catalog c ON c.n = 1 + (s.stay_id + j) % 6
WHERE j <= s.stay_id % 5
ORDER BY s.stay_id, j;

INSERT INTO service_fulfillments (order_id, provided_on, confirmed_at, confirmed_by_account_id)
SELECT o.order_id, o.planned_date, o.planned_date + time '19:00', a.account_id
FROM service_orders o
JOIN accounts a ON a.login = 'admin' || (1 + o.order_id % 4)
WHERE o.order_id % 7 <> 0 AND o.planned_date < date '2026-12-19';
COMMIT;
