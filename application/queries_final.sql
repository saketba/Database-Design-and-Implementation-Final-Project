
-- Last Resort Hotels
-- Group 9 - Final Project
-- Analytical SQL Queries

-- QUERY 1: Which hotel generated the most revenue?
SELECT
    hotelName AS hotel,
    ROUND(SUM(recordedCharges), 2) AS total_revenue
FROM v_hotel_service_revenue
GROUP BY hotelId, hotelName
ORDER BY total_revenue DESC;


-- QUERY 2: How many reservations were made each month?
SELECT
    strftime('%Y-%m', dateMade) AS booking_month,
    COUNT(*) AS total_reservations,
    SUM(CASE WHEN reservationStatus = 'Completed' THEN 1 ELSE 0 END) AS completed,
    SUM(CASE WHEN reservationStatus = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled,
    SUM(CASE WHEN reservationStatus = 'No Show' THEN 1 ELSE 0 END) AS no_shows
FROM reservation
GROUP BY strftime('%Y-%m', dateMade)
ORDER BY booking_month;


-- QUERY 3: Which guests completed multiple reservations?
SELECT
    p.partyId AS guest_id,
    p.firstName || ' ' || p.lastName AS guest,
    COUNT(DISTINCT r.reservationId) AS completed_reservations,
    COUNT(DISTINCT r.hotelId) AS hotels_visited
FROM person p
JOIN assignment_guest ag ON p.partyId = ag.personId
JOIN room_assignment ra ON ag.assignmentId = ra.assignmentId
JOIN reservation r ON ra.reservationId = r.reservationId
WHERE r.reservationStatus = 'Completed'
    AND ra.assignmentStatus = 'Completed'
GROUP BY p.partyId, p.firstName, p.lastName
HAVING COUNT(DISTINCT r.reservationId) > 1
ORDER BY completed_reservations DESC, guest
LIMIT 25;


-- QUERY 4: What is the average room rate at each hotel?
SELECT
    rl.hotelName AS hotel,
    COUNT(rl.roomId) AS total_sleeping_rooms,
    ROUND(AVG(rl.baseDailyRate), 2) AS average_daily_rate,
    MIN(rl.baseDailyRate) AS lowest_rate,
    MAX(rl.baseDailyRate) AS highest_rate
FROM v_room_location rl
JOIN sleeping_room sr ON rl.roomId = sr.roomId
GROUP BY rl.hotelId, rl.hotelName
ORDER BY average_daily_rate DESC;


-- QUERY 5: Which rooms were assigned most frequently?
SELECT
    rl.hotelName AS hotel,
    rl.buildingName AS building,
    rl.wingCode AS wing,
    rl.roomNumber AS room_number,
    rl.roomType AS room_type,
    COUNT(ra.assignmentId) AS times_assigned
FROM v_room_location rl
JOIN room_assignment ra ON rl.roomId = ra.roomId
WHERE ra.assignmentStatus = 'Completed'
    AND ra.usageType = 'Sleeping'
GROUP BY rl.roomId, rl.hotelName, rl.buildingName,
    rl.wingCode, rl.roomNumber, rl.roomType
ORDER BY times_assigned DESC
LIMIT 25;


-- QUERY 6: What percentage of reservations have each status?
SELECT
    reservationStatus AS status,
    COUNT(*) AS total_reservations,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM reservation), 2
    ) AS percentage
FROM reservation
GROUP BY reservationStatus
ORDER BY total_reservations DESC;


-- QUERY 7: What is the average planned stay length for completed reservations?
SELECT
    h.hotelName AS hotel,
    COUNT(r.reservationId) AS completed_reservations,
    ROUND(AVG(
        julianday(date(r.plannedEndTime)) -
        julianday(date(r.plannedStartTime))
    ), 2) AS average_planned_nights
FROM hotel h
JOIN reservation r ON h.hotelId = r.hotelId
WHERE r.reservationStatus = 'Completed'
    AND EXISTS (
        SELECT 1
        FROM room_assignment ra
        WHERE ra.reservationId = r.reservationId
            AND ra.usageType = 'Sleeping'
            AND ra.assignmentStatus = 'Completed'
    )
GROUP BY h.hotelId, h.hotelName
ORDER BY average_planned_nights DESC;


-- QUERY 8: How does hotel revenue change each month?
SELECT
    strftime('%Y-%m', c.chargeDateTime) AS month,
    h.hotelName AS hotel,
    ROUND(SUM(
        c.quantity * c.unitPrice + c.adjustmentAmount
    ), 2) AS monthly_revenue
FROM charge c
JOIN folio f ON c.folioId = f.folioId
JOIN reservation r ON f.reservationId = r.reservationId
JOIN hotel h ON r.hotelId = h.hotelId
WHERE f.folioStatus != 'Cancelled'
GROUP BY strftime('%Y-%m', c.chargeDateTime),
    h.hotelId, h.hotelName
ORDER BY month, hotel;


-- QUERY 9: What was the occupancy rate at each hotel from April to September?
WITH room_inventory AS (
    SELECT
        rl.hotelId,
        COUNT(*) AS total_rooms
    FROM v_room_location rl
    JOIN sleeping_room sr ON rl.roomId = sr.roomId
    GROUP BY rl.hotelId
),
occupied_nights AS (
    SELECT
        rl.hotelId,
        SUM(
            MAX(
                0,
                julianday(MIN(
                    date(ra.actualEndTime), '2026-10-01'
                )) -
                julianday(MAX(
                    date(ra.actualStartTime), '2026-04-01'
                ))
            )
        ) AS occupied_room_nights
    FROM room_assignment ra
    JOIN v_room_location rl ON ra.roomId = rl.roomId
    WHERE ra.assignmentStatus = 'Completed'
        AND ra.usageType = 'Sleeping'
        AND ra.actualStartTime IS NOT NULL
        AND ra.actualEndTime IS NOT NULL
    GROUP BY rl.hotelId
)
SELECT
    h.hotelName AS hotel,
    ri.total_rooms,
    COALESCE(o.occupied_room_nights, 0) AS occupied_room_nights,
    ri.total_rooms * (
        julianday('2026-10-01') - julianday('2026-04-01')
    ) AS available_room_nights,
    ROUND(
        COALESCE(o.occupied_room_nights, 0) * 100.0 /
        (
            ri.total_rooms *
            (julianday('2026-10-01') - julianday('2026-04-01'))
        ), 2
    ) AS occupancy_percentage
FROM hotel h
JOIN room_inventory ri ON h.hotelId = ri.hotelId
LEFT JOIN occupied_nights o ON h.hotelId = o.hotelId
ORDER BY occupancy_percentage DESC;


-- QUERY 10: Which service categories generate the most revenue?
SELECT
    s.serviceCategory AS service_category,
    COUNT(c.chargeId) AS total_transactions,
    ROUND(SUM(
        c.quantity * c.unitPrice + c.adjustmentAmount
    ), 2) AS total_revenue
FROM charge c
JOIN service s ON c.serviceId = s.serviceId
JOIN folio f ON c.folioId = f.folioId
WHERE f.folioStatus != 'Cancelled'
GROUP BY s.serviceCategory
ORDER BY total_revenue DESC;


-- QUERY 11: Which billing accounts have outstanding balances?
SELECT
    fb.folioId AS folio_id,
    h.hotelName AS hotel,
    CASE
        WHEN pt.partyType = 'Organization'
            THEN o.organizationName
        ELSE p.firstName || ' ' || p.lastName
    END AS responsible_party,
    fb.totalCharges AS total_charges,
    fb.totalPayments AS total_payments,
    fb.outstandingBalance AS outstanding_balance
FROM v_folio_balance fb
JOIN party pt ON fb.responsiblePartyId = pt.partyId
JOIN reservation r ON fb.reservationId = r.reservationId
JOIN hotel h ON r.hotelId = h.hotelId
LEFT JOIN person p ON pt.partyId = p.partyId
LEFT JOIN organization o ON pt.partyId = o.partyId
WHERE fb.outstandingBalance > 0
    AND fb.folioStatus != 'Cancelled'
ORDER BY outstanding_balance DESC
LIMIT 25;


-- QUERY 12: How does corporate spending compare to individual spending?
SELECT
    p.partyType AS customer_type,
    COUNT(fb.folioId) AS total_billing_accounts,
    ROUND(SUM(fb.totalCharges), 2) AS total_charges,
    ROUND(SUM(fb.totalPayments), 2) AS total_payments,
    ROUND(AVG(fb.totalCharges), 2) AS average_bill,
    ROUND(SUM(fb.outstandingBalance), 2) AS outstanding_balance
FROM v_folio_balance fb
JOIN party p ON fb.responsiblePartyId = p.partyId
WHERE fb.folioStatus != 'Cancelled'
GROUP BY p.partyType
ORDER BY total_charges DESC;


-- QUERY 13: Which payment methods are used most frequently?
SELECT
    paymentMethod AS payment_method,
    COUNT(paymentId) AS number_of_payments,
    ROUND(SUM(
        CASE
            WHEN paymentType = 'Refund' THEN -amount
            ELSE amount
        END
    ), 2) AS net_amount,
    ROUND(SUM(
        CASE
            WHEN paymentType = 'Deposit' THEN amount
            ELSE 0
        END
    ), 2) AS total_deposits
FROM payment
WHERE paymentStatus = 'Completed'
GROUP BY paymentMethod
ORDER BY number_of_payments DESC;


-- QUERY 14: How frequently are meeting rooms used?
SELECT
    rl.hotelName AS hotel,
    rl.buildingName AS building,
    rl.wingCode AS wing,
    rl.roomName AS meeting_room,
    mr.seatingCapacity AS capacity,
    COUNT(mb.meetingBookingId) AS booked_slots,
    COUNT(DISTINCT mb.eventId) AS total_events,
    ROUND(AVG(mb.attendeeCount), 2) AS average_attendance,
    ROUND(
        AVG(mb.attendeeCount * 100.0 / mr.seatingCapacity), 2
    ) AS average_capacity_used
FROM meeting_room mr
JOIN v_room_location rl ON mr.roomId = rl.roomId
LEFT JOIN meeting_booking mb
    ON mr.roomId = mb.roomId
    AND mb.bookingStatus = 'Completed'
GROUP BY mr.roomId, rl.hotelName, rl.buildingName,
    rl.wingCode, rl.roomName, mr.seatingCapacity
ORDER BY booked_slots DESC;


-- QUERY 15: How much do hotels charge for meeting rooms and offer in discounts?
SELECT
    h.hotelName AS hotel,
    COUNT(DISTINCT e.eventId) AS total_events,
    COUNT(mb.meetingBookingId) AS total_slots,
    SUM(
        CASE WHEN mb.isComplimentary = 1 THEN 1 ELSE 0 END
    ) AS complimentary_slots,
    ROUND(SUM(
        CASE
            WHEN mb.isComplimentary = 1 THEN mb.baseSlotRate
            ELSE mb.discountAmount
        END
    ), 2) AS total_discount_value,
    ROUND(SUM(
        CASE
            WHEN mb.isComplimentary = 1 THEN 0
            ELSE mb.baseSlotRate - mb.discountAmount
        END
    ), 2) AS calculated_meeting_charges
FROM meeting_booking mb
JOIN event e ON mb.eventId = e.eventId
JOIN hotel h ON e.hotelId = h.hotelId
WHERE mb.bookingStatus = 'Completed'
GROUP BY h.hotelId, h.hotelName
ORDER BY calculated_meeting_charges DESC;


-- QUERY 16: Which hotel facilities receive the most recorded guest visits?
SELECT
    h.hotelName AS hotel,
    f.facilityType AS facility_type,
    COUNT(al.accessLogId) AS recorded_entries,
    COUNT(DISTINCT kc.personId) AS unique_guests
FROM facility f
JOIN building b ON f.buildingId = b.buildingId
JOIN hotel h ON b.hotelId = h.hotelId
JOIN card_reader cr ON f.facilityId = cr.facilityId
JOIN card_access_log al ON cr.readerId = al.readerId
JOIN key_card kc ON al.cardId = kc.cardId
WHERE al.accessDirection = 'Entry'
    AND al.accessResult = 'Granted'
    AND kc.personId IS NOT NULL
GROUP BY h.hotelId, h.hotelName, f.facilityType
ORDER BY recorded_entries DESC;


-- QUERY 17: Which additional hotel services are ordered most frequently?
SELECT
    s.serviceName AS service,
    s.serviceCategory AS category,
    COUNT(so.orderId) AS number_of_orders,
    SUM(so.orderedQuantity) AS total_quantity,
    ROUND(AVG(
        (julianday(so.completedDate) -
         julianday(so.orderDateTime)) * 24 * 60
    ), 2) AS average_completion_minutes
FROM service_order so
JOIN service s ON so.serviceId = s.serviceId
WHERE so.orderStatus = 'Completed'
GROUP BY s.serviceName, s.serviceCategory
ORDER BY number_of_orders DESC;


-- QUERY 18: What are the most common reasons for denied key card access?
SELECT
    COALESCE(al.denialReason, 'Unknown') AS denial_reason,
    COUNT(al.accessLogId) AS denied_attempts,
    COUNT(DISTINCT al.cardId) AS affected_cards
FROM card_access_log al
WHERE al.accessResult = 'Denied'
GROUP BY al.denialReason
ORDER BY denied_attempts DESC;


-- QUERY 19: How long does room cleaning take at each hotel?
SELECT
    rl.hotelName AS hotel,
    COUNT(rsl.statusLogId) AS cleaning_sessions,
    ROUND(AVG(
        (julianday(rsl.statusEnd) -
         julianday(rsl.statusStart)) * 24 * 60
    ), 2) AS average_cleaning_minutes,
    ROUND(MIN(
        (julianday(rsl.statusEnd) -
         julianday(rsl.statusStart)) * 24 * 60
    ), 2) AS shortest_cleaning_minutes,
    ROUND(MAX(
        (julianday(rsl.statusEnd) -
         julianday(rsl.statusStart)) * 24 * 60
    ), 2) AS longest_cleaning_minutes
FROM room_status_log rsl
JOIN v_room_location rl ON rsl.roomId = rl.roomId
WHERE rsl.roomStatus = 'Cleaning'
    AND rsl.statusEnd IS NOT NULL
GROUP BY rl.hotelId, rl.hotelName
ORDER BY average_cleaning_minutes;


-- QUERY 20: Which events generated the most affiliated guest spending?
SELECT
    e.eventName AS event,
    h.hotelName AS hotel,
    e.eventType AS event_type,
    COUNT(DISTINCT r.reservationId) AS affiliated_reservations,
    ROUND(COALESCE(SUM(
        c.quantity * c.unitPrice + c.adjustmentAmount
    ), 0), 2) AS affiliated_stay_revenue
FROM event e
JOIN hotel h ON e.hotelId = h.hotelId
LEFT JOIN reservation r
    ON e.eventId = r.eventId
    AND r.reservationStatus = 'Completed'
LEFT JOIN folio f
    ON r.reservationId = f.reservationId
    AND f.folioStatus != 'Cancelled'
LEFT JOIN charge c ON f.folioId = c.folioId
GROUP BY e.eventId, e.eventName, h.hotelName, e.eventType
ORDER BY affiliated_stay_revenue DESC
LIMIT 25;

