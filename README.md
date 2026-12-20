# EventHive — Database Design & SQL Queries

> **B8A3 · Assignment 3 · PostgreSQL**

## Project Overview

EventHive is a PostgreSQL database for an event ticketing platform. An organizer creates events and attendees book tickets for them. The database stores users, events, and bookings, and supports reports that answer practical questions such as which events have never been booked, which tech events still have seats, and how much revenue each popular event has earned.

The design covers relational modelling with primary keys, foreign keys, constraints, and the four core SQL query patterns: joins, existence checks, filtering, and grouping.

## Design Considerations

- The database has three tables: `users`, `events`, and `bookings`.
- `users.role` and `bookings.status` use `CHECK` constraints, so allowed values are easy to change later.
- A booking stores `total_price` as a snapshot of `tickets_booked × event price` at the time of booking. Later price changes do not alter earlier totals.
- `available_seats` is kept between `0` and `total_seats`, and an event starts with all seats available.
- Passwords are stored as hashes, never as plain text.
- Every table has an auto-generated primary key named `id`, plus `created_at` and `updated_at` timestamps that fill in automatically. A trigger refreshes `updated_at` on every row update.
- Monetary values use `NUMERIC(10,2)` so amounts always have two decimal places.
- SQL keywords are written in UPPERCASE and tables have short aliases to keep the queries readable.

## Database Tables

### users
Stores every person who uses the platform, whether they organize events or attend them.

Attributes:
- `id` — primary key, auto-generated
- `name` — required
- `email` — required, unique
- `password` — required, stored hashed
- `role` — `attendee` (default) or `organizer`, enforced by a `CHECK` constraint
- `created_at`, `updated_at` — timestamps

### events
Stores the events that organizers publish.

Attributes:
- `id` — primary key, auto-generated
- `title` — required, not unique (different events can share a title)
- `description` — required
- `category` — required
- `date` — required, date and time with time zone (Dhaka, UTC+06:00)
- `location` — required
- `total_seats` — required, must be greater than 0
- `available_seats` — required, must be between `0` and `total_seats`; starts equal to `total_seats`
- `price` — required, default `0`, cannot be negative, two decimal places
- `organizer_id` — foreign key referencing `users.id`
- `created_at`, `updated_at` — timestamps

### bookings
Stores every ticket booking and keeps the full booking history, including cancelled bookings.

Attributes:
- `id` — primary key, auto-generated
- `event_id` — foreign key referencing `events.id`
- `attendee_id` — foreign key referencing `users.id`
- `tickets_booked` — required, at least 1
- `total_price` — required, cannot be negative; equals tickets booked multiplied by the ticket price at booking time
- `status` — `confirmed` (default) or `cancelled`, enforced by a `CHECK` constraint
- `created_at`, `updated_at` — timestamps

### Business Rules
- A confirmed booking reduces `available_seats` by `tickets_booked`; a booking is rejected if there are too few seats.
- Cancelling a booking restores its seats and keeps the record in the booking history.
- Cancelled bookings are excluded from ticket sales and revenue.
- A user can book the same event more than once.
- An organizer can only book tickets for events run by someone else.
- Each event belongs to exactly one organizer.

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|:---:|:---:|---|
| users (organizer) → events | 1:N | N:1 | An organizer can run zero or more events. Each event has exactly one organizer. |
| users (attendee) → bookings | 1:N | N:1 | A user can make zero or more bookings. Each booking belongs to one user. |
| events → bookings | 1:N | N:1 | An event can receive zero or more bookings. Each booking is for one event. |
| users ↔ events (attendance) | M:N | M:N | A user can attend many events, and an event can have many attendees. This is represented through `bookings` using the two booking relationships above. The organizer relationship is separate. |

## ERD

[EventHive ERD](https://drawsql.app/teams/liton-kumar-das/diagrams/event-hive)

## queries.sql Explanation

All four queries are in `queries.sql`, in order, and each is labelled with a comment.

### Query 1 · Booking history (INNER JOIN)
Requirement: return the booking ID, attendee name, event ID, event title, ticket quantity, original total, and status for every booking, including cancelled ones, ordered by booking ID.

Explanation: `bookings` is joined to `users` through `attendee_id` and to `events` through `event_id`, both with `INNER JOIN`. Every booking has a valid user and event because of the foreign keys, so no booking is lost. Nothing filters on status, so cancelled bookings appear alongside confirmed ones. `ORDER BY b.id` gives the required order.

### Query 2 · Events with no booking history (NOT EXISTS)
Requirement: find events that have never received a booking.

Explanation: for each event, the inner subquery searches `bookings` for a row pointing to that event. `NOT EXISTS` keeps the event only when no such row is found. An event whose bookings were all cancelled still has booking history, so it is not returned.

### Query 3 · Available tech events (WHERE)
Requirement: list `tech` events with at least one available seat that start on or after `2027-02-01 09:00:00+06`, sorted by start time then event ID.

Explanation: three conditions are combined with `AND`: the category is `tech`, `available_seats` is greater than zero, and `date` is on or after the fixed cutoff timestamp (the cutoff itself is included). The result is ordered by `date` ascending, then `id` ascending.

### Query 4 · Ticket sales and revenue (GROUP BY and HAVING)
Requirement: for events with more than two confirmed bookings, show the event ID, title, confirmed booking count, tickets sold, and revenue from confirmed bookings.

Explanation: `WHERE b.status = 'confirmed'` removes cancelled bookings before grouping, because `WHERE` filters rows. `GROUP BY e.id, e.title` creates one group per event, which keeps two events with the same title separate. `COUNT(b.id)` counts confirmed bookings, `SUM(b.tickets_booked)` gives tickets sold, and `SUM(b.total_price)` gives revenue. `HAVING COUNT(b.id) > 2` then keeps only groups with more than two confirmed bookings, because `HAVING` filters groups after aggregation. The result is sorted by revenue descending, then by event ID ascending to break ties.

## Key Features

- Clean three-table design with primary keys, foreign keys, and constraints
- Booking total stored as a price snapshot at booking time
- Seats remaining constrained between zero and total capacity
- Uses `INNER JOIN`, `NOT EXISTS`, `WHERE`, `GROUP BY`, `HAVING`, `COUNT`, and `SUM`
- Queries tested in PostgreSQL against the provided sample dataset (5 users, 7 events, 15 bookings)

## Viva Video
[Viva Video](https://drive.google.com/drive/folders/1-rtWug-02bvDT4AjhNvfZI_N5aW8cWfX?usp=sharing)


## Conclusion

EventHive models an event booking platform with three related tables and answers its reporting questions with joins, existence checks, filters, and grouped aggregates. The design keeps data valid through keys and constraints, preserves booking history, and keeps past booking totals independent of later price changes.
