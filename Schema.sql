-- Hotel Reservation System - Schema
-- Author: Xanthe Nadeem (GH1063072)
-- Creates the hotel_db database, tables, constraints, view, and indexes

DROP DATABASE IF EXISTS hotel_db;
CREATE DATABASE hotel_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE hotel_db;

-- room types: one row per category of room
-- not in rooms, so they are stored once 

CREATE TABLE room_types (
    room_type_id    INT AUTO_INCREMENT PRIMARY KEY,
    type_name       VARCHAR(50) NOT NULL UNIQUE,
    description     VARCHAR(255),
    price_per_night DECIMAL(8,2) NOT NULL,
    max_guests      TINYINT     NOT NULL,
    CONSTRAINT  chk_room_types_price     CHECK (price_per_night > 0),
    CONSTRAINT  chk_room_types_guests    CHECK (max_guests > 0)
) ENGINE = InnoDB;

-- rooms: physical rooms (each belongs to exactly one room type)

CREATE TABLE rooms (
    room_id       INT AUTO_INCREMENT PRIMARY KEY,
    room_number   VARCHAR(10) NOT NULL UNIQUE,
    floor_number  TINYINT     NOT NULL,
    room_type_id  INT         NOT NULL,
    status        ENUM('available', 'maintenance') NOT NULL DEFAULT 'available',
    CONSTRAINT fk_rooms_type FOREIGN KEY (room_type_id)
        REFERENCES room_types (room_type_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

-- guests

CREATE TABLE guests (
    guest_id    INT AUTO_INCREMENT PRIMARY KEY,
    first_name  VARCHAR(50)  NOT NULL,
    last_name   VARCHAR(50)  NOT NULL,
    email       VARCHAR(100) NOT NULL UNIQUE,
    phone       VARCHAR(30),
    country     VARCHAR(60),
    created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE = InnoDB;

-- staff: employees who handle bookings

CREATE TABLE staff (
    staff_id    INT AUTO_INCREMENT PRIMARY KEY,
    first_name  VARCHAR(50)  NOT NULL,
    last_name   VARCHAR(50)  NOT NULL,
    job_title   VARCHAR(50)  NOT NULL,
    email       VARCHAR(100) NOT NULL UNIQUE,
    hire_date   DATE         NOT NULL
) ENGINE = InnoDB;

-- bookings: a guest reserves a room for a data range.
-- nightlly_rate is copied from room_types at booking time so that a later price change does not rewrite history

CREATE TABLE bookings (
    booking_id    INT AUTO_INCREMENT PRIMARY KEY,
    guest_id      INT           NOT NULL,
    room_id       INT           NOT NULL,
    staff_id      INT           NULL,
    check_in      DATE          NOT NULL,
    check_out     DATE          NOT NULL,
    num_guests    TINYINT       NOT NULL DEFAULT 1,
    status        ENUM('confirmed', 'checked_in', 'checked_out', 'cancelled')
                                NOT NULL DEFAULT 'confirmed',
    nightly_rate  DECIMAL(8,2)  NOT NULL,
    created_at    TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_bookings_dates  CHECK (check_out > check_in),
    CONSTRAINT chk_bookings_guests CHECK (num_guests > 0),
    CONSTRAINT chk_bookings_rate   CHECK (nightly_rate > 0),
    CONSTRAINT fk_bookings_guest FOREIGN KEY (guest_id)
        REFERENCES guests (guest_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_bookings_room FOREIGN KEY (room_id)
        REFERENCES rooms (room_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_bookings_staff FOREIGN KEY (staff_id)
        REFERENCES staff (staff_id) ON UPDATE CASCADE ON DELETE SET NULL
) ENGINE = InnoDB;

-- payments: one booking can have several payments

CREATE TABLE payments (
    payment_id    INT AUTO_INCREMENT PRIMARY KEY,
    booking_id    INT           NOT NULL,
    amount        DECIMAL(10,2) NOT NULL,
    method        ENUM('cash', 'card', 'bank_transfer', 'online') NOT NULL,
    payment_date  DATE          NOT NULL,
    status        ENUM('completed', 'pending', 'refunded') NOT NULL DEFAULT 'completed',
    CONSTRAINT chk_payments_amount CHECK (amount > 0),
    CONSTRAINT fk_payments_booking FOREIGN KEY (booking_id)
        REFERENCES bookings (booking_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

-- services + booking_service

CREATE TABLE services (
    service_id  INT AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(60)  NOT NULL UNIQUE,
    price       DECIMAL(8,2) NOT NULL,
    CONSTRAINT chk_services_price CHECK (price >= 0)
) ENGINE = InnoDB;

CREATE TABLE booking_services (
    booking_id  INT     NOT NULL,
    service_id  INT     NOT NULL,
    quantity    TINYINT NOT NULL DEFAULT 1,
    PRIMARY KEY (booking_id, service_id),
    CONSTRAINT chk_bs_quantity CHECK (quantity > 0),
    CONSTRAINT fk_bs_booking FOREIGN KEY (booking_id)
        REFERENCES bookings (booking_id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_bs_service FOREIGN KEY (service_id)
        REFERENCES services (service_id) ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB;

-- Indexes (primary, unique, and foreign keys are indexed automatically)

CREATE INDEX idx_bookings_room_dates ON bookings (room_id, check_in, check_out);
-- Speeds up guest search by surname
CREATE INDEX idx_guests_last_name ON guests (last_name);
-- Speeds up payment reports by date
CREATE INDEX idx_payments_date ON payments (payment_date);

CREATE VIEW v_booking_summary AS
SELECT  b.booking_id,
        b.guest_id,
        CONCAT(g.first_name, ' ', g.last_name) AS guest_name,
        r.room_number,
        rt.type_name,
        b.check_in,
        b.check_out,
        b.status,
        DATEDIFF(b.check_out, b.check_in) AS nights,
        DATEDIFF(b.check_out, b.check_in) * b.nightly_rate AS room_total,
        COALESCE(s.service_total, 0) AS service_total,
        DATEDIFF(b.check_out, b.check_in) * b.nightly_rate
            + COALESCE(s.service_total, 0) AS grand_total,
        COALESCE(p.paid, 0) AS amount_paid,
        DATEDIFF(b.check_out, b.check_in) * b.nightly_rate
            + COALESCE(s.service_total, 0)
            - COALESCE(p.paid, 0) AS balance_due
FROM bookings b
JOIN guests g       ON g.guest_id = b.guest_id
JOIN rooms r        ON r.room_id = b.room_id
JOIN room_types rt  ON rt.room_type_id = r.room_type_id
LEFT JOIN (
    SELECT bs.booking_id, SUM(bs.quantity * sv.price) AS service_total
    FROM booking_services bs
    JOIN services sv ON sv.service_id = bs.service_id
    GROUP BY bs.booking_id
) s ON s.booking_id = b.booking_id
LEFT JOIN (
    SELECT booking_id, SUM(amount) AS paid
    FROM payments
    WHERE status = 'completed'
    GROUP BY booking_id
) p ON p.booking_id = b.booking_id;
