-- Sample data for hotel_db. Run AFTER schema.sql.
USE hotel_db;

INSERT INTO room_types (type_name, description, price_per_night, max_guests) VALUES
('Standard Single',    'Single bed, city view',               80.00,  1),
('Standard Double',    'Double bed, city view',              120.00,  2),
('Deluxe Double',      'Large double bed, balcony',          180.00,  3),
('Family Suite',       'Two bedrooms, living area',          250.00,  5),
('Presidential Suite', 'Top floor suite with private lounge', 600.00,  4);

INSERT INTO rooms (room_number, floor_number, room_type_id, status) VALUES
('101', 1, 1, 'available'),
('102', 1, 1, 'available'),
('103', 1, 2, 'available'),
('104', 1, 2, 'available'),
('201', 2, 2, 'available'),
('202', 2, 3, 'available'),
('203', 2, 3, 'available'),
('204', 2, 3, 'maintenance'),
('301', 3, 4, 'available'),
('302', 3, 4, 'available'),
('401', 4, 5, 'available');

INSERT INTO guests (first_name, last_name, email, phone, country) VALUES
('Ayesha',  'Khan',    'ayesha.khan@example.com',   '+92-300-1111111', 'Pakistan'),
('James',   'Carter',  'james.carter@example.com',  '+44-7700-900111', 'United Kingdom'),
('Maria',   'Garcia',  'maria.garcia@example.com',  '+34-600-111222', 'Spain'),
('Omar',    'Hassan',  'omar.hassan@example.com',   '+20-100-1112222', 'Egypt'),
('Lena',    'Fischer', 'lena.fischer@example.com',  '+49-151-1112233', 'Germany'),
('Ahmed',   'Raza',    'ahmed.raza@example.com',    '+92-321-2223333', 'Pakistan'),
('Sophie',  'Dubois',  'sophie.dubois@example.com', '+33-6-11223344', 'France'),
('Liam',    'Murphy',  'liam.murphy@example.com',   '+353-85-1234567', 'Ireland'),
('Yuki',    'Tanaka',  'yuki.tanaka@example.com',   '+81-90-1234-5678', 'Japan'),
('Fatima',  'Noor',    'fatima.noor@example.com',   '+971-50-1234567', 'United Arab Emirates');

INSERT INTO staff (first_name, last_name, job_title, email, hire_date) VALUES
('Hira',   'Malik',  'Receptionist', 'hira.malik@hotel.example',   '2023-03-15'),
('Daniel', 'Brooks', 'Manager',      'daniel.brooks@hotel.example','2021-06-01'),
('Sara',   'Ali',    'Receptionist', 'sara.ali@hotel.example',     '2024-01-10'),
('Tom',    'Becker', 'Concierge',    'tom.becker@hotel.example',   '2022-09-20');

INSERT INTO services (name, price) VALUES
('Breakfast',        15.00),
('Airport Transfer', 40.00),
('Spa Session',      60.00),
('Laundry',          12.00),
('Minibar Pack',     25.00);

-- bookings: (guest, room, staff, check_in, check_out, guests, status, nightly_rate)
INSERT INTO bookings (guest_id, room_id, staff_id, check_in, check_out, num_guests, status, nightly_rate) VALUES
(1,  3,  1, '2026-11-02', '2026-11-05', 2, 'checked_out', 120.00),  -- 1
(2,  6,  1, '2026-11-10', '2026-11-14', 2, 'checked_out', 180.00),  -- 2
(3,  9,  3, '2026-11-15', '2026-11-20', 4, 'checked_out', 250.00),  -- 3
(4,  1,  3, '2026-11-18', '2026-11-20', 1, 'checked_out',  80.00),  -- 4
(5, 11,  2, '2026-11-25', '2026-11-28', 2, 'checked_out', 600.00),  -- 5
(6,  4,  1, '2026-12-01', '2026-12-04', 2, 'checked_out', 120.00),  -- 6
(7,  7,  3, '2026-12-05', '2026-12-09', 2, 'checked_out', 180.00),  -- 7
(8,  2,  1, '2026-12-10', '2026-12-13', 1, 'checked_out',  80.00),  -- 8
(9,  6,  3, '2026-12-15', '2026-12-20', 3, 'checked_in',  180.00),  -- 9
(10, 10, 1, '2026-12-16', '2026-12-22', 5, 'checked_in',  250.00),  -- 10
(1,  5,  3, '2026-12-24', '2026-12-28', 2, 'confirmed',   120.00),  -- 11
(2, 11,  2, '2026-12-30', '2027-01-03', 2, 'confirmed',   600.00),  -- 12
(3,  3,  1, '2026-12-20', '2026-12-23', 2, 'confirmed',   120.00),  -- 13
(5,  9,  3, '2026-12-26', '2026-12-29', 4, 'cancelled',   250.00),  -- 14
(6,  1,  1, '2026-12-22', '2026-12-25', 1, 'confirmed',    80.00),  -- 15
(4,  7,  3, '2026-11-30', '2026-12-02', 2, 'checked_out', 180.00);  -- 16

-- booking_services: (booking, service, quantity)
INSERT INTO booking_services (booking_id, service_id, quantity) VALUES
(1, 1, 3),
(2, 1, 4), (2, 3, 1),
(3, 1, 5), (3, 2, 1),
(4, 4, 1),
(5, 3, 2), (5, 2, 1), (5, 1, 3),
(6, 1, 3),
(7, 3, 1), (7, 5, 2),
(8, 4, 2),
(9, 1, 5),
(10, 1, 6), (10, 2, 1),
(16, 1, 2);

-- payments: (booking, amount, method, date, status)
INSERT INTO payments (booking_id, amount, method, payment_date, status) VALUES
(1,  405.00, 'card',          '2026-11-05', 'completed'),
(2,  840.00, 'card',          '2026-11-14', 'completed'),
(3, 1000.00, 'bank_transfer', '2026-11-15', 'completed'),
(3,  365.00, 'card',          '2026-11-20', 'completed'),
(4,  172.00, 'cash',          '2026-11-20', 'completed'),
(5, 2005.00, 'card',          '2026-11-28', 'completed'),
(6,  200.00, 'cash',          '2026-12-01', 'completed'),
(6,  205.00, 'card',          '2026-12-04', 'completed'),
(7,  830.00, 'card',          '2026-12-09', 'completed'),
(8,  100.00, 'cash',          '2026-12-10', 'completed'),
(9,  300.00, 'card',          '2026-12-15', 'completed'),
(10, 500.00, 'online',        '2026-12-16', 'completed'),
(11, 100.00, 'online',        '2026-12-10', 'completed'),
(12, 600.00, 'online',        '2026-12-12', 'completed'),
(14, 250.00, 'online',        '2026-12-01', 'refunded'),
(16, 390.00, 'card',          '2026-12-02', 'completed');