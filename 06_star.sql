BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
CREATE SCHEMA mart;

CREATE TABLE mart.dim_date (
    calendar_date date PRIMARY KEY,
    year_no       integer NOT NULL,
    quarter_no    integer NOT NULL,
    month_no      integer NOT NULL,
    iso_weekday   integer NOT NULL
);

CREATE TABLE mart.dim_room (
    room_id       bigint PRIMARY KEY,
    room_number   text NOT NULL,
    floor_number  integer NOT NULL,
    category_name text NOT NULL,
    capacity      integer NOT NULL
);

CREATE TABLE mart.dim_client (
    client_id   bigint PRIMARY KEY,
    birth_year  integer NOT NULL,
    citizenship text NOT NULL
);

CREATE TABLE mart.dim_employee (
    employee_id   bigint PRIMARY KEY,
    employee_name text NOT NULL,
    job_title     text NOT NULL
);

CREATE TABLE mart.fact_stay (
    stay_id         bigint PRIMARY KEY,
    checkout_date   date NOT NULL REFERENCES mart.dim_date (calendar_date),
    room_id         bigint NOT NULL REFERENCES mart.dim_room (room_id),
    main_client_id  bigint NOT NULL REFERENCES mart.dim_client (client_id),
    employee_id     bigint NOT NULL REFERENCES mart.dim_employee (employee_id),
    nights          integer NOT NULL CHECK (nights > 0),
    room_amount     numeric NOT NULL CHECK (room_amount > 0),
    service_count   integer NOT NULL CHECK (service_count >= 0),
    service_amount  numeric NOT NULL CHECK (service_amount >= 0)
);

WITH bounds AS (
    SELECT MIN(actual_check_out)::date AS first_day, MAX(actual_check_out)::date AS last_day
    FROM hotel.stays WHERE status = 'completed'
)
INSERT INTO mart.dim_date (calendar_date, year_no, quarter_no, month_no, iso_weekday)
SELECT d::date, EXTRACT(YEAR FROM d), EXTRACT(QUARTER FROM d),
       EXTRACT(MONTH FROM d), EXTRACT(ISODOW FROM d)
FROM bounds
CROSS JOIN generate_series(first_day::timestamp, last_day::timestamp, interval '1 day') AS dates(d);

INSERT INTO mart.dim_room (room_id, room_number, floor_number, category_name, capacity)
SELECT r.room_id, r.room_number, r.floor_number, c.name, c.capacity
FROM hotel.rooms r JOIN hotel.room_categories c USING (room_category_id);

INSERT INTO mart.dim_client (client_id, birth_year, citizenship)
SELECT client_id, EXTRACT(YEAR FROM birth_date), citizenship FROM hotel.clients;

INSERT INTO mart.dim_employee (employee_id, employee_name, job_title)
SELECT employee_id, concat_ws(' ', last_name, first_name, middle_name), job_title
FROM hotel.employees;

WITH provided AS (
    SELECT o.stay_id, COUNT(*) AS service_count, SUM(o.agreed_price) AS amount
    FROM hotel.service_orders o
    JOIN hotel.service_fulfillments f USING (order_id)
    GROUP BY o.stay_id
), completed AS (
    SELECT s.*, GREATEST(1, actual_check_out::date - check_in::date) AS nights
    FROM hotel.stays s WHERE status = 'completed'
)
INSERT INTO mart.fact_stay (stay_id, checkout_date, room_id, main_client_id, employee_id,
                            nights, room_amount, service_count, service_amount)
SELECT s.stay_id, s.actual_check_out::date, s.room_id, s.main_client_id, a.employee_id,
       s.nights, s.nights * s.agreed_night_price,
       COALESCE(p.service_count, 0), COALESCE(p.amount, 0)
FROM completed s
JOIN hotel.accounts a ON a.account_id = s.admin_account_id
LEFT JOIN provided p ON p.stay_id = s.stay_id;
COMMIT;

SELECT d.year_no AS "Год выезда", r.category_name AS "Категория",
       COUNT(*) AS "Проживаний", SUM(f.nights) AS "Ночей",
       SUM(f.room_amount) AS "Проживание", SUM(f.service_amount) AS "Услуги",
       ROUND(AVG(f.room_amount + f.service_amount), 2) AS "В среднем за заезд"
FROM mart.fact_stay f
JOIN mart.dim_date d ON d.calendar_date = f.checkout_date
JOIN mart.dim_room r USING (room_id)
GROUP BY d.year_no, r.category_name
ORDER BY d.year_no, "В среднем за заезд" DESC, r.category_name;
