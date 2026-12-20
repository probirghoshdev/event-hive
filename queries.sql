-- database creation
create database event_hive_db;

-- create users table
CREATE TABLE users (
    id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    email       VARCHAR(255) NOT NULL UNIQUE,
    password    VARCHAR(255) NOT NULL,
    role        VARCHAR(20)  NOT NULL DEFAULT 'attendee'
                 CHECK (role IN ('attendee', 'organizer')),
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);


-- create events table
CREATE TABLE events (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title VARCHAR(150) NOT NULL,
    description TEXT NOT NULL,
    category VARCHAR(50) NOT NULL,
    date TIMESTAMPTZ NOT NULL,
    location VARCHAR(150) NOT NULL,
    total_seats INTEGER NOT NULL CHECK (total_seats > 0),
    available_seats INTEGER NOT NULL CHECK (
        available_seats >= 0
        AND available_seats <= total_seats
    ),
    price NUMERIC(10, 2) NOT NULL DEFAULT 0 CHECK (price >= 0),
    organizer_id INTEGER NOT NULL REFERENCES users (id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);


-- create bookings table
CREATE TABLE bookings (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    event_id INTEGER NOT NULL REFERENCES events (id),
    attendee_id INTEGER NOT NULL REFERENCES users (id),
    tickets_booked INTEGER NOT NULL CHECK (tickets_booked >= 1),
    total_price NUMERIC(10, 2) NOT NULL CHECK (total_price >= 0),
    status VARCHAR(20) NOT NULL DEFAULT 'confirmed' CHECK (
        status IN ('confirmed', 'cancelled')
    ),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- demo users data insertion
INSERT INTO users (id, name, email, password, role)
OVERRIDING SYSTEM VALUE
VALUES
  (1, 'Farah Ahmed', 'farah@example.com', '$2y$10$r.R4w8cxfN2s6DvMXL/Kke7.iLPmUeHWwspXppxKuOI/X97vLWkNq', 'organizer'),
  (2, 'Sami Khan', 'sami@example.com', '$2y$10$llOw4OXGa8o8SyjsPUumwOs5qm1TXhevkuKA5D7v3rxasLuZBF0FG', 'organizer'),
  (3, 'Nadia Islam', 'nadia@example.com', '$2y$10$jwSUz3GemSwvq0VPFLR5O.DdJiA0UXBh5Lq0py/OXz8jVgjm89J42', 'attendee'),
  (4, 'Arif Rahman', 'arif@example.com', '$2y$10$ZsYsdQOoi26dCOge9JzlAOUCD9mt7BKJG45rKSAikeDRw1iJJdO7m', 'attendee'),
  (5, 'Jui Roy', 'jui@example.com', '$2y$10$/0Tos9aGhI5DiD6dbmLFT.9zSxEjQc1LVOSf36gKd19eUXODC7GnS', 'attendee');



-- demo events data insertion
INSERT INTO events (id, title, description, category, date, location,
                    total_seats, available_seats, price, organizer_id)
OVERRIDING SYSTEM VALUE
VALUES
  (101, 'SQL Bootcamp', 'Practice joins and grouping.', 'tech', '2027-02-12 10:00:00+06', 'Dhaka', 12, 6, 500.00, 1),
  (102, 'Acoustic Night', 'Live acoustic music.', 'music', '2027-02-08 18:00:00+06', 'Dhaka', 10, 5, 800.00, 2),
  (103, 'Git Workshop', 'Learn Git with a team.', 'tech', '2027-02-01 09:00:00+06', 'Online', 20, 20, 0.00, 1),
  (104, 'SQL Bootcamp', 'Explore relational databases.', 'tech', '2027-02-20 10:00:00+06', 'Chattogram', 6, 0, 350.00, 2),
  (105, 'Design Lab', 'Build a design system.', 'workshop', '2027-02-18 15:00:00+06', 'Khulna', 25, 25, 350.00, 1),
  (106, 'Cloud Basics', 'Learn cloud fundamentals.', 'tech', '2027-01-31 14:00:00+06', 'Online', 15, 15, 250.00, 2),
  (107, 'Photo Walk', 'Practice outdoor photography.', 'workshop', '2027-02-14 08:00:00+06', 'Sylhet', 10, 5, 600.00, 2);


-- demo bookings data insertion
INSERT INTO bookings (id, event_id, attendee_id, tickets_booked, total_price, status)
OVERRIDING SYSTEM VALUE
VALUES
  (1, 101, 3, 2, 1000.00, 'confirmed'),
  (2, 102, 4, 4, 3200.00, 'confirmed'),
  (3, 101, 2, 1, 500.00, 'confirmed'),
  (4, 104, 3, 1, 300.00, 'confirmed'),
  (5, 102, 3, 1, 800.00, 'cancelled'),
  (6, 101, 5, 3, 1500.00, 'confirmed'),
  (7, 104, 4, 2, 600.00, 'confirmed'),
  (8, 102, 1, 1, 800.00, 'confirmed'),
  (9, 104, 5, 1, 350.00, 'confirmed'),
  (10, 106, 4, 2, 500.00, 'cancelled'),
  (11, 104, 3, 2, 700.00, 'confirmed'),
  (12, 101, 4, 2, 1000.00, 'cancelled'),
  (13, 107, 3, 2, 1200.00, 'confirmed'),
  (14, 107, 5, 2, 1200.00, 'confirmed'),
  (15, 107, 1, 1, 600.00, 'confirmed');


-- Query 1
-- Booking history: every booking with the attendee's name and the event's title,
-- including cancelled bookings. INNER JOIN across all three tables, booking ID ascending.
SELECT
    b.id AS booking_id,
    u.name AS attendee_name,
    e.id AS event_id,
    e.title AS event_title,
    b.tickets_booked AS tickets_booked,
    b.total_price AS total_price,
    b.status AS status
FROM
    bookings AS b
    INNER JOIN users AS u ON u.id = b.attendee_id
    INNER JOIN events AS e ON e.id = b.event_id
ORDER BY b.id ASC;


-- Query 2
-- Events that have never received a booking (no booking row at all).
-- An event with only cancelled bookings still has booking history, so NOT EXISTS
-- excludes it. Ascending event ID.
SELECT e.id AS event_id, e.title AS title, e.category AS category
FROM events AS e
WHERE
    NOT EXISTS (
        SELECT 1
        FROM bookings AS b
        WHERE
            b.event_id = e.id
    )
ORDER BY e.id ASC;


-- Query 3
-- Tech events with at least one available seat that start on or after
-- 1 February 2027, 09:00 Dhaka time (UTC+06). Fixed cutoff, inclusive.
-- Sorted by start time, then event ID.
SELECT
    e.id AS event_id,
    e.title AS title,
    e.available_seats AS available_seats,
    e.price AS price
FROM events AS e
WHERE
    e.category = 'tech'
    AND e.available_seats > 0
    AND e.date >= TIMESTAMPTZ '2027-02-01 09:00:00+06'
ORDER BY e.date ASC, e.id ASC;

-- Query 4
-- Events with more than two confirmed bookings, with confirmed booking count,
-- tickets sold, and revenue from confirmed bookings only.
-- WHERE removes cancelled bookings before grouping; HAVING keeps groups with
-- more than two confirmed bookings. Grouping by event ID keeps same-title events
-- separate. Highest revenue first; ties broken by smaller event ID.
SELECT
    e.id AS event_id,
    e.title AS title,
    COUNT(b.id) AS confirmed_bookings,
    SUM(b.tickets_booked) AS tickets_sold,
    SUM(b.total_price) AS revenue
FROM events AS e
    INNER JOIN bookings AS b ON b.event_id = e.id
WHERE
    b.status = 'confirmed'
GROUP BY
    e.id,
    e.title
HAVING
    COUNT(b.id) > 2
ORDER BY revenue DESC, e.id ASC;
