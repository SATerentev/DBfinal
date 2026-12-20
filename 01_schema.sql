BEGIN;

CREATE SCHEMA hotel;

CREATE TABLE hotel.employees (
    employee_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    last_name   text NOT NULL CHECK (btrim(last_name) <> ''),
    first_name  text NOT NULL CHECK (btrim(first_name) <> ''),
    middle_name text,
    job_title   text NOT NULL CHECK (btrim(job_title) <> ''),
    phone       text NOT NULL CHECK (btrim(phone) <> ''),
    email       text UNIQUE CHECK (btrim(email) <> '')
);

CREATE TABLE hotel.accounts (
    account_id    bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_id   bigint NOT NULL REFERENCES hotel.employees (employee_id),
    login         text NOT NULL UNIQUE CHECK (btrim(login) <> ''),
    password_hash text NOT NULL CHECK (btrim(password_hash) <> ''),
    created_at    timestamp NOT NULL DEFAULT LOCALTIMESTAMP,
    is_blocked    boolean NOT NULL DEFAULT false
);

CREATE TABLE hotel.room_categories (
    room_category_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name             text NOT NULL UNIQUE CHECK (btrim(name) <> ''),
    description      text,
    capacity         integer NOT NULL CHECK (capacity > 0),
    base_night_price numeric(12, 2) NOT NULL
        CHECK (base_night_price > 0 AND base_night_price <> 'NaN')
);

CREATE TABLE hotel.rooms (
    room_id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_number      text NOT NULL UNIQUE CHECK (btrim(room_number) <> ''),
    floor_number     integer NOT NULL,
    status           text NOT NULL DEFAULT 'ready'
        CHECK (status IN ('ready', 'cleaning', 'maintenance')),
    room_category_id bigint NOT NULL REFERENCES hotel.room_categories (room_category_id),
    night_price      numeric(12, 2) CHECK (night_price > 0 AND night_price <> 'NaN')
);

CREATE TABLE hotel.bookings (
    booking_id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    room_id             bigint NOT NULL REFERENCES hotel.rooms (room_id),
    admin_account_id    bigint NOT NULL REFERENCES hotel.accounts (account_id),
    guest_last_name     text NOT NULL CHECK (btrim(guest_last_name) <> ''),
    guest_first_name    text NOT NULL CHECK (btrim(guest_first_name) <> ''),
    guest_middle_name   text,
    contact_phone       text NOT NULL CHECK (btrim(contact_phone) <> ''),
    created_at          timestamp NOT NULL DEFAULT LOCALTIMESTAMP,
    planned_check_in    timestamp NOT NULL,
    planned_check_out   timestamp NOT NULL,
    agreed_night_price  numeric(12, 2) NOT NULL
        CHECK (agreed_night_price > 0 AND agreed_night_price <> 'NaN'),
    status              text NOT NULL DEFAULT 'confirmed'
        CHECK (status IN ('confirmed', 'checked_in', 'cancelled', 'no_show')),
    cancellation_reason text,
    comment             text,

    CONSTRAINT booking_dates CHECK (
        created_at <= planned_check_in AND planned_check_in < planned_check_out
    ),
    CONSTRAINT booking_cancellation CHECK (
        (status = 'cancelled' AND NULLIF(btrim(cancellation_reason), '') IS NOT NULL)
        OR (status <> 'cancelled' AND cancellation_reason IS NULL)
    )
);

CREATE TABLE hotel.clients (
    client_id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    last_name          text NOT NULL CHECK (btrim(last_name) <> ''),
    first_name         text NOT NULL CHECK (btrim(first_name) <> ''),
    middle_name        text,
    birth_date         date NOT NULL,
    citizenship        text NOT NULL CHECK (btrim(citizenship) <> ''),
    document_type      text NOT NULL CHECK (btrim(document_type) <> ''),
    document_series    text,
    document_number    text NOT NULL CHECK (btrim(document_number) <> ''),
    document_issued_on date NOT NULL,
    document_issued_by text NOT NULL CHECK (btrim(document_issued_by) <> ''),
    phone              text,
    email              text,

    CONSTRAINT client_document_date CHECK (document_issued_on >= birth_date)
);

CREATE TABLE hotel.stays (
    stay_id            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id         bigint UNIQUE REFERENCES hotel.bookings (booking_id),
    room_id            bigint NOT NULL REFERENCES hotel.rooms (room_id),
    admin_account_id   bigint NOT NULL REFERENCES hotel.accounts (account_id),
    main_client_id     bigint NOT NULL REFERENCES hotel.clients (client_id),
    check_in           timestamp NOT NULL DEFAULT LOCALTIMESTAMP,
    expected_check_out timestamp NOT NULL,
    actual_check_out   timestamp,
    agreed_night_price numeric(12, 2) NOT NULL
        CHECK (agreed_night_price > 0 AND agreed_night_price <> 'NaN'),
    status             text NOT NULL DEFAULT 'active'
        CHECK (status IN ('active', 'completed')),
    completion_reason  text,

    CONSTRAINT stay_dates CHECK (
        expected_check_out > check_in
        AND (actual_check_out IS NULL OR actual_check_out > check_in)
    ),
    CONSTRAINT stay_completion CHECK (
        (status = 'active' AND actual_check_out IS NULL AND completion_reason IS NULL)
        OR (status = 'completed' AND actual_check_out IS NOT NULL)
    )
);

CREATE UNIQUE INDEX one_active_stay_per_room
    ON hotel.stays (room_id) WHERE status = 'active';

CREATE TABLE hotel.stay_guests (
    stay_guest_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    stay_id       bigint NOT NULL REFERENCES hotel.stays (stay_id),
    client_id     bigint NOT NULL REFERENCES hotel.clients (client_id),
    arrived_at    timestamp NOT NULL,
    departed_at   timestamp,

    CONSTRAINT guest_dates CHECK (departed_at IS NULL OR departed_at > arrived_at),
    UNIQUE (stay_id, client_id, arrived_at)
);

CREATE TABLE hotel.service_categories (
    service_category_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name                text NOT NULL UNIQUE CHECK (btrim(name) <> ''),
    description         text
);

CREATE TABLE hotel.services (
    service_id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name                text NOT NULL CHECK (btrim(name) <> ''),
    description         text,
    price               numeric(12, 2) NOT NULL CHECK (price >= 0 AND price <> 'NaN'),
    is_available        boolean NOT NULL DEFAULT true,
    service_category_id bigint NOT NULL REFERENCES hotel.service_categories (service_category_id),

    UNIQUE (service_category_id, name)
);

CREATE TABLE hotel.service_orders (
    order_id         bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    stay_id          bigint NOT NULL REFERENCES hotel.stays (stay_id),
    service_id       bigint NOT NULL REFERENCES hotel.services (service_id),
    admin_account_id bigint NOT NULL REFERENCES hotel.accounts (account_id),
    ordered_at       timestamp NOT NULL DEFAULT LOCALTIMESTAMP,
    planned_date     date NOT NULL,
    agreed_price     numeric(12, 2) NOT NULL CHECK (agreed_price >= 0 AND agreed_price <> 'NaN'),

    CONSTRAINT service_order_date CHECK (planned_date >= ordered_at::date)
);

CREATE TABLE hotel.service_fulfillments (
    fulfillment_id          bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id                bigint NOT NULL UNIQUE REFERENCES hotel.service_orders (order_id),
    provided_on             date NOT NULL,
    confirmed_at            timestamp NOT NULL DEFAULT LOCALTIMESTAMP,
    confirmed_by_account_id bigint NOT NULL REFERENCES hotel.accounts (account_id),

    CONSTRAINT service_confirmation_date CHECK (confirmed_at::date >= provided_on)
);

COMMIT;
