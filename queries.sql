-- =====================================================================
-- Hotel Reservation System - demo queries. Run AFTER schema.sql and
-- seed_data.sql. Run one query at a time (select it, then Cmd+Enter).
-- Parts 1 and 2 change data, so run them in order.
-- =====================================================================
USE hotel_db;

-- =====================================================================
-- PART 1: CRUD OPERATIONS
-- =====================================================================

-- 1.1 CREATE: register a new guest
INSERT INTO guests (first_name, last_name, email, phone, country)
VALUES ('Noah', 'Williams', 'noah.williams@example.com', '+44-7700-900222', 'United Kingdom');

-- 1.2 CREATE: book room 102 for the new guest. The nightly rate is pulled
--     from the room's type so the price is frozen at booking time.
INSERT INTO bookings (guest_id, room_id, staff_id, check_in, check_out, num_guests, status, nightly_rate)
SELECT 11, r.room_id, 1, '2026-12-28', '2026-12-30', 1, 'confirmed', rt.price_per_night
FROM rooms r
JOIN room_types rt ON rt.room_type_id = r.room_type_id
WHERE r.room_number = '102';

-- 1.3 READ: the new booking, with calculated totals from the view
SELECT * FROM v_booking_summary WHERE guest_name = 'Noah Williams';

-- 1.4 UPDATE: a guest arrives, so check them in
UPDATE bookings SET status = 'checked_in' WHERE booking_id = 13;

-- 1.5 UPDATE: raise the Presidential Suite price by 10%.
--     Existing bookings keep their old nightly_rate.
UPDATE room_types SET price_per_night = price_per_night * 1.10 WHERE room_type_id = 5;
SELECT type_name, price_per_night FROM room_types WHERE room_type_id = 5;

-- 1.6 UPDATE then DELETE: cancel booking 15 and remove it (it has no payments)
UPDATE bookings SET status = 'cancelled' WHERE booking_id = 15;
DELETE FROM bookings WHERE booking_id = 15 AND status = 'cancelled';

-- 1.7 CONSTRAINT DEMO: this should FAIL because booking 14 has a payment
--     (foreign key ON DELETE RESTRICT protects financial records).
DELETE FROM bookings WHERE booking_id = 14;

-- 1.8 CONSTRAINT DEMO: this should FAIL because check_out is before check_in
INSERT INTO bookings (guest_id, room_id, check_in, check_out, nightly_rate)
VALUES (1, 1, '2026-12-30', '2026-12-28', 80.00);

-- =====================================================================
-- PART 2: JOINS AND RETRIEVAL
-- =====================================================================

-- 2.1 Four-table join: every booking with guest, room and room type
SELECT b.booking_id,
       CONCAT(g.first_name, ' ', g.last_name) AS guest,
       r.room_number,
       rt.type_name,
       b.check_in,
       b.check_out,
       b.status
FROM bookings b
JOIN guests g      ON g.guest_id = b.guest_id
JOIN rooms r       ON r.room_id = b.room_id
JOIN room_types rt ON rt.room_type_id = r.room_type_id
ORDER BY b.check_in;

-- 2.2 Business logic: rooms available from 24 Dec to 27 Dec 2026.
--     Two stays overlap when new_start < existing_end AND new_end > existing_start.
SELECT r.room_number, rt.type_name, rt.price_per_night
FROM rooms r
JOIN room_types rt ON rt.room_type_id = r.room_type_id
WHERE r.status = 'available'
  AND NOT EXISTS (
        SELECT 1
        FROM bookings b
        WHERE b.room_id = r.room_id
          AND b.status IN ('confirmed', 'checked_in')
          AND b.check_in  < '2026-12-27'
          AND b.check_out > '2026-12-24'
  )
ORDER BY r.room_number;

-- 2.3 LEFT JOIN: rooms that have never been booked
SELECT r.room_number, r.status
FROM rooms r
LEFT JOIN bookings b ON b.room_id = r.room_id
WHERE b.booking_id IS NULL;

-- 2.4 Many-to-many: extra services used per booking
SELECT b.booking_id,
       CONCAT(g.first_name, ' ', g.last_name) AS guest,
       sv.name AS service,
       bs.quantity,
       bs.quantity * sv.price AS line_total
FROM booking_services bs
JOIN bookings b  ON b.booking_id = bs.booking_id
JOIN guests g    ON g.guest_id = b.guest_id
JOIN services sv ON sv.service_id = bs.service_id
ORDER BY b.booking_id, sv.name;

-- =====================================================================
-- PART 3: AGGREGATIONS AND REPORTS
-- =====================================================================

-- 3.1 Room revenue by room type (cancelled bookings excluded)
SELECT rt.type_name,
       COUNT(b.booking_id) AS bookings,
       COALESCE(SUM(DATEDIFF(b.check_out, b.check_in) * b.nightly_rate), 0) AS room_revenue
FROM room_types rt
LEFT JOIN rooms r    ON r.room_type_id = rt.room_type_id
LEFT JOIN bookings b ON b.room_id = r.room_id AND b.status <> 'cancelled'
GROUP BY rt.room_type_id, rt.type_name
ORDER BY room_revenue DESC;

-- 3.2 Monthly report: bookings and total value by check-in month
SELECT DATE_FORMAT(check_in, '%Y-%m') AS month,
       COUNT(*)                       AS bookings,
       SUM(grand_total)               AS total_value
FROM v_booking_summary
WHERE status <> 'cancelled'
GROUP BY DATE_FORMAT(check_in, '%Y-%m')
ORDER BY month;

-- 3.3 Payments by method (completed payments only)
SELECT method, COUNT(*) AS payments, SUM(amount) AS total_amount
FROM payments
WHERE status = 'completed'
GROUP BY method
ORDER BY total_amount DESC;

-- 3.4 HAVING: repeat guests (more than one non-cancelled booking)
SELECT g.guest_id,
       CONCAT(g.first_name, ' ', g.last_name) AS guest,
       COUNT(*) AS stays
FROM guests g
JOIN bookings b ON b.guest_id = g.guest_id
WHERE b.status <> 'cancelled'
GROUP BY g.guest_id, g.first_name, g.last_name
HAVING COUNT(*) > 1
ORDER BY stays DESC;

-- 3.5 Bookings handled per staff member
SELECT CONCAT(s.first_name, ' ', s.last_name) AS staff_member,
       s.job_title,
       COUNT(b.booking_id) AS bookings_handled
FROM staff s
LEFT JOIN bookings b ON b.staff_id = s.staff_id
GROUP BY s.staff_id, s.first_name, s.last_name, s.job_title
ORDER BY bookings_handled DESC;

-- =====================================================================
-- PART 4: ADVANCED QUERIES
-- =====================================================================

-- 4.1 Outstanding balances on bookings that are not cancelled
SELECT booking_id, guest_name, room_number, status,
       grand_total, amount_paid, balance_due
FROM v_booking_summary
WHERE status <> 'cancelled' AND balance_due > 0
ORDER BY balance_due DESC;

-- 4.2 Subquery: guests who spent more than the average booking value
SELECT g.guest_id,
       CONCAT(g.first_name, ' ', g.last_name) AS guest,
       SUM(v.grand_total) AS total_spend
FROM v_booking_summary v
JOIN guests g ON g.guest_id = v.guest_id
WHERE v.status <> 'cancelled'
GROUP BY g.guest_id, g.first_name, g.last_name
HAVING SUM(v.grand_total) > (
        SELECT AVG(grand_total) FROM v_booking_summary WHERE status <> 'cancelled'
)
ORDER BY total_spend DESC;

-- 4.3 Window function: rank rooms by revenue
SELECT r.room_number,
       rt.type_name,
       COALESCE(SUM(DATEDIFF(b.check_out, b.check_in) * b.nightly_rate), 0) AS room_revenue,
       RANK() OVER (
           ORDER BY COALESCE(SUM(DATEDIFF(b.check_out, b.check_in) * b.nightly_rate), 0) DESC
       ) AS revenue_rank
FROM rooms r
JOIN room_types rt   ON rt.room_type_id = r.room_type_id
LEFT JOIN bookings b ON b.room_id = r.room_id AND b.status <> 'cancelled'
GROUP BY r.room_id, r.room_number, rt.type_name
ORDER BY revenue_rank;

-- 4.4 Occupancy on 18 Dec 2026 (guest is in the room when
--     check_in <= day < check_out)
SELECT COUNT(DISTINCT b.room_id) AS occupied_rooms,
       (SELECT COUNT(*) FROM rooms WHERE status = 'available') AS rooms_in_service,
       ROUND(100 * COUNT(DISTINCT b.room_id)
             / (SELECT COUNT(*) FROM rooms WHERE status = 'available'), 1) AS occupancy_percent
FROM bookings b
WHERE b.status IN ('confirmed', 'checked_in')
  AND '2026-12-18' >= b.check_in
  AND '2026-12-18' <  b.check_out;

-- =====================================================================
-- PART 5: TRANSACTIONS AND INDEXES
-- =====================================================================

-- 5.1 Transaction that is committed: settle booking 8's remaining balance
START TRANSACTION;
INSERT INTO payments (booking_id, amount, method, payment_date, status)
VALUES (8, 164.00, 'card', '2026-12-18', 'completed');
SELECT booking_id, grand_total, amount_paid, balance_due
FROM v_booking_summary WHERE booking_id = 8;
COMMIT;

-- 5.2 Transaction that is rolled back: the change is undone
START TRANSACTION;
UPDATE rooms SET status = 'maintenance' WHERE room_id = 1;
SELECT room_number, status FROM rooms WHERE room_id = 1;
ROLLBACK;
SELECT room_number, status FROM rooms WHERE room_id = 1;

-- 5.3 Index proof: the 'key' column should show idx_bookings_room_dates
EXPLAIN SELECT * FROM bookings WHERE room_id = 6 AND check_in >= '2026-12-01';
