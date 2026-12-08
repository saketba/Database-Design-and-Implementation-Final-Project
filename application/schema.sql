
PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;
-- SECTION 1: HOTEL INFRASTRUCTURE

-- TABLE 1: HOTEL

CREATE TABLE hotel (
    hotelId INTEGER PRIMARY KEY,
    hotelName TEXT NOT NULL,
    brandName TEXT NOT NULL DEFAULT 'Last Resort Hotels',
    address TEXT NOT NULL,
    city TEXT NOT NULL,
    country TEXT NOT NULL,
    phone TEXT,
    email TEXT
);

-- TABLE 2: BUILDING

CREATE TABLE building (
    buildingId INTEGER PRIMARY KEY,
    hotelId INTEGER NOT NULL,
    buildingName TEXT NOT NULL,

    FOREIGN KEY (hotelId)
        REFERENCES hotel(hotelId),

    UNIQUE (hotelId, buildingName)
);

-- TABLE 3: WING

CREATE TABLE wing (
    wingId INTEGER PRIMARY KEY,
    buildingId INTEGER NOT NULL,
    wingCode TEXT NOT NULL,
    assignmentSequence INTEGER NOT NULL,
    nearIndoorPool INTEGER NOT NULL DEFAULT 0,
    nearOutdoorPool INTEGER NOT NULL DEFAULT 0,
    nearParking INTEGER NOT NULL DEFAULT 0,
    isHandicapAccessible INTEGER NOT NULL DEFAULT 0,

    FOREIGN KEY (buildingId)
        REFERENCES building(buildingId),

    CHECK (assignmentSequence > 0),
    CHECK (nearIndoorPool IN (0, 1)),
    CHECK (nearOutdoorPool IN (0, 1)),
    CHECK (nearParking IN (0, 1)),
    CHECK (isHandicapAccessible IN (0, 1)),

    UNIQUE (buildingId, wingCode),
    UNIQUE (buildingId, assignmentSequence)
);

-- TABLE 4: FLOOR

CREATE TABLE floor (
    floorId INTEGER PRIMARY KEY,
    wingId INTEGER NOT NULL,
    floorNumber INTEGER NOT NULL,
    isNonSmoking INTEGER NOT NULL DEFAULT 1,

    FOREIGN KEY (wingId)
        REFERENCES wing(wingId),

    CHECK (isNonSmoking IN (0, 1)),

    UNIQUE (wingId, floorNumber)
);

-- TABLE 5: ROOM TYPE

CREATE TABLE room_type (
    roomTypeId INTEGER PRIMARY KEY,
    typeName TEXT NOT NULL UNIQUE,
    description TEXT
);

-- TABLE 6: ROOM

-- hotelId is intentionally excluded.
-- The hotel is determined through:
-- Room -> Floor -> Wing -> Building -> Hotel

CREATE TABLE room (
    roomId INTEGER PRIMARY KEY,
    floorId INTEGER NOT NULL,
    roomTypeId INTEGER NOT NULL,
    roomNumber TEXT NOT NULL,
    roomName TEXT,
    baseDailyRate REAL NOT NULL DEFAULT 0,
    hasToilet INTEGER NOT NULL DEFAULT 1,
    hasTelephone INTEGER NOT NULL DEFAULT 1,
    hasTelevision INTEGER NOT NULL DEFAULT 1,
    isAccessible INTEGER NOT NULL DEFAULT 0,

    FOREIGN KEY (floorId)
        REFERENCES floor(floorId),

    FOREIGN KEY (roomTypeId)
        REFERENCES room_type(roomTypeId),

    CHECK (baseDailyRate >= 0),
    CHECK (hasToilet IN (0, 1)),
    CHECK (hasTelephone IN (0, 1)),
    CHECK (hasTelevision IN (0, 1)),
    CHECK (isAccessible IN (0, 1)),

    UNIQUE (floorId, roomNumber)
);

-- TABLE 7: SLEEPING ROOM

CREATE TABLE sleeping_room (
    roomId INTEGER PRIMARY KEY,
    sleepingCapacity INTEGER NOT NULL,
    isSmoking INTEGER NOT NULL DEFAULT 0,
    hasLargeOpenArea INTEGER NOT NULL DEFAULT 0,
    maxRollawayBeds INTEGER NOT NULL DEFAULT 0,

    FOREIGN KEY (roomId)
        REFERENCES room(roomId),

    CHECK (sleepingCapacity > 0),
    CHECK (isSmoking IN (0, 1)),
    CHECK (hasLargeOpenArea IN (0, 1)),
    CHECK (maxRollawayBeds >= 0)
);

-- TABLE 8: MEETING ROOM

-- parentRoomId represents a larger meeting room
-- that can be divided into smaller rooms.

CREATE TABLE meeting_room (
    roomId INTEGER PRIMARY KEY,
    parentRoomId INTEGER,
    seatingCapacity INTEGER NOT NULL,
    isOutdoor INTEGER NOT NULL DEFAULT 0,
    eatingSlotRate REAL NOT NULL,

    FOREIGN KEY (roomId)
        REFERENCES room(roomId),

    FOREIGN KEY (parentRoomId)
        REFERENCES meeting_room(roomId),

    CHECK (seatingCapacity > 0),
    CHECK (isOutdoor IN (0, 1)),
    CHECK (eatingSlotRate >= 0),

    CHECK (
        parentRoomId IS NULL
        OR parentRoomId != roomId
    )
);

-- TABLE 9: ROOM BED

CREATE TABLE room_bed (
    roomId INTEGER NOT NULL,
    bedNumber INTEGER NOT NULL,
    bedSize TEXT NOT NULL,
    bedType TEXT NOT NULL,

    PRIMARY KEY (roomId, bedNumber),

    FOREIGN KEY (roomId)
        REFERENCES sleeping_room(roomId),

    CHECK (bedNumber > 0),

    CHECK (bedSize IN (
        'Twin',
        'Full',
        'Double',
        'Queen',
        'King'
    )),

    CHECK (bedType IN (
        'Permanent',
        'Foldaway',
        'Rollaway'
    ))
);

-- TABLE 10: ROOM ADJACENCY

CREATE TABLE room_adjacency (
    roomId INTEGER NOT NULL,
    adjacentRoomId INTEGER NOT NULL,
    doorType TEXT NOT NULL,

    PRIMARY KEY (roomId, adjacentRoomId),

    FOREIGN KEY (roomId)
        REFERENCES room(roomId),

    FOREIGN KEY (adjacentRoomId)
        REFERENCES room(roomId),

    CHECK (roomId < adjacentRoomId),

    CHECK (doorType IN (
        'Connecting Door',
        'Adjacent Only',
        'Movable Partition'
    ))
);

-- SECTION 2: EMPLOYEES AND ROOM OPERATIONS

-- TABLE 11: EMPLOYEE

CREATE TABLE employee (
    employeeId INTEGER PRIMARY KEY,
    hotelId INTEGER NOT NULL,
    firstName TEXT NOT NULL,
    lastName TEXT NOT NULL,
    jobRole TEXT NOT NULL,
    email TEXT UNIQUE,
    hireDate TEXT NOT NULL,
    employmentStatus TEXT NOT NULL DEFAULT 'Active',

    FOREIGN KEY (hotelId)
        REFERENCES hotel(hotelId),

    CHECK (employmentStatus IN (
        'Active',
        'Inactive',
        'On Leave'
    ))
);

-- TABLE 12: ROOM STATUS LOG

CREATE TABLE room_status_log (
    statusLogId INTEGER PRIMARY KEY,
    roomId INTEGER NOT NULL,
    employeeId INTEGER,
    roomStatus TEXT NOT NULL,
    statusStart TEXT NOT NULL,
    statusEnd TEXT,
    notes TEXT,

    FOREIGN KEY (roomId)
        REFERENCES room(roomId),

    FOREIGN KEY (employeeId)
        REFERENCES employee(employeeId),

    CHECK (roomStatus IN (
        'Available',
        'Occupied',
        'Awaiting Cleaning',
        'Cleaning',
        'Maintenance',
        'Renovation',
        'Out of Service'
    )),

    CHECK (
        statusEnd IS NULL
        OR statusEnd > statusStart
    )
);

-- SECTION 3: CUSTOMERS, PERSONS AND ORGANIZATIONS

-- TABLE 13: PARTY

-- A party can be either an individual person
-- or an organization responsible for hotel expenses.

CREATE TABLE party (
    partyId INTEGER PRIMARY KEY,
    partyType TEXT NOT NULL,
    phone TEXT,
    email TEXT,
    billingAddress TEXT,

    CHECK (partyType IN (
        'Person',
        'Organization'
    ))
);

-- TABLE 14: PERSON

CREATE TABLE person (
    partyId INTEGER PRIMARY KEY,
    firstName TEXT NOT NULL,
    lastName TEXT NOT NULL,
    locationConfidential INTEGER NOT NULL DEFAULT 0,

    FOREIGN KEY (partyId)
        REFERENCES party(partyId),

    CHECK (locationConfidential IN (0, 1))
);

-- TABLE 15: ORGANIZATION

CREATE TABLE organization (
    partyId INTEGER PRIMARY KEY,
    organizationName TEXT NOT NULL,
    organizationType TEXT NOT NULL,

    FOREIGN KEY (partyId)
        REFERENCES party(partyId),

    CHECK (organizationType IN (
        'Corporation',
        'Nonprofit',
        'Government',
        'University',
        'Travel Agency',
        'Other'
    ))
);

-- TABLE 16: ORGANIZATION REPRESENTATIVE

CREATE TABLE organization_representative (
    organizationId INTEGER NOT NULL,
    personId INTEGER NOT NULL,
    representativeRole TEXT,
    isAuthorized INTEGER NOT NULL DEFAULT 1,

    PRIMARY KEY (organizationId, personId),

    FOREIGN KEY (organizationId)
        REFERENCES organization(partyId),

    FOREIGN KEY (personId)
        REFERENCES person(partyId),

    CHECK (isAuthorized IN (0, 1))
);

-- SECTION 4: EVENTS AND RESERVATIONS

-- TABLE 17: EVENT

CREATE TABLE event (
    eventId INTEGER PRIMARY KEY,
    hotelId INTEGER NOT NULL,
    organizerPartyId INTEGER NOT NULL,
    eventName TEXT NOT NULL,
    eventType TEXT NOT NULL,
    startDate TEXT NOT NULL,
    endDate TEXT NOT NULL,
    expectedAttendance INTEGER NOT NULL,
    eventStatus TEXT NOT NULL DEFAULT 'Planned',

    FOREIGN KEY (hotelId)
        REFERENCES hotel(hotelId),

    FOREIGN KEY (organizerPartyId)
        REFERENCES party(partyId),

    CHECK (expectedAttendance > 0),
    CHECK (endDate >= startDate),

    CHECK (eventStatus IN (
        'Planned',
        'Confirmed',
        'In Progress',
        'Completed',
        'Cancelled'
    ))
);

-- TABLE 18: RESERVATION

CREATE TABLE reservation (
    reservationId INTEGER PRIMARY KEY,
    hotelId INTEGER NOT NULL,
    bookedByPartyId INTEGER NOT NULL,
    eventId INTEGER,
    dateMade TEXT NOT NULL,
    plannedStartTime TEXT NOT NULL,
    plannedEndTime TEXT NOT NULL,
    reservationStatus TEXT NOT NULL DEFAULT 'Pending',
    requiredDepositAmount REAL NOT NULL DEFAULT 0,
    confirmationNumber TEXT NOT NULL UNIQUE,
    bookingChannel TEXT NOT NULL DEFAULT 'Direct',

    FOREIGN KEY (hotelId)
        REFERENCES hotel(hotelId),

    FOREIGN KEY (bookedByPartyId)
        REFERENCES party(partyId),

    FOREIGN KEY (eventId)
        REFERENCES event(eventId),

    CHECK (plannedEndTime > plannedStartTime),
    CHECK (requiredDepositAmount >= 0),

    CHECK (reservationStatus IN (
        'Pending',
        'Confirmed',
        'Checked In',
        'Completed',
        'Cancelled',
        'No Show'
    )),

    CHECK (bookingChannel IN (
        'Direct',
        'Website',
        'Phone',
        'Travel Agency',
        'Corporate'
    ))
);

-- TABLE 19: RESERVATION REQUIREMENT

CREATE TABLE reservation_requirement (
    requirementId INTEGER PRIMARY KEY,
    reservationId INTEGER NOT NULL,
    preferredWingId INTEGER,
    preferredRoomTypeId INTEGER,
    requestedGuestCount INTEGER NOT NULL DEFAULT 1,
    requestedBedSize TEXT,
    requestedBedCount INTEGER DEFAULT 1,
    smokingPreference TEXT DEFAULT 'No Preference',
    requiresAccessibility INTEGER NOT NULL DEFAULT 0,
    prefersIndoorPool INTEGER NOT NULL DEFAULT 0,
    prefersOutdoorPool INTEGER NOT NULL DEFAULT 0,
    prefersParking INTEGER NOT NULL DEFAULT 0,
    specialRequests TEXT,

    FOREIGN KEY (reservationId)
        REFERENCES reservation(reservationId),

    FOREIGN KEY (preferredWingId)
        REFERENCES wing(wingId),

    FOREIGN KEY (preferredRoomTypeId)
        REFERENCES room_type(roomTypeId),

    CHECK (requestedGuestCount > 0),
    CHECK (requestedBedCount >= 0),

    CHECK (smokingPreference IN (
        'Smoking',
        'Non-Smoking',
        'No Preference'
    )),

    CHECK (requiresAccessibility IN (0, 1)),
    CHECK (prefersIndoorPool IN (0, 1)),
    CHECK (prefersOutdoorPool IN (0, 1)),
    CHECK (prefersParking IN (0, 1))
);

-- TABLE 20: ROOM ASSIGNMENT

-- Reservations can exist without room assignments.
-- Multiple assignments allow guests to transfer rooms.

CREATE TABLE room_assignment (
    assignmentId INTEGER PRIMARY KEY,
    reservationId INTEGER NOT NULL,
    roomId INTEGER NOT NULL,
    startTime TEXT NOT NULL,
    endTime TEXT NOT NULL,
    actualStartTime TEXT,
    actualEndTime TEXT,
    agreedRate REAL NOT NULL,
    usageType TEXT NOT NULL,
    assignmentStatus TEXT NOT NULL DEFAULT 'Assigned',

    FOREIGN KEY (reservationId)
        REFERENCES reservation(reservationId),

    FOREIGN KEY (roomId)
        REFERENCES room(roomId),

    CHECK (endTime > startTime),
    CHECK (agreedRate >= 0),

    CHECK (
        actualEndTime IS NULL
        OR actualStartTime IS NOT NULL
    ),

    CHECK (
        actualEndTime IS NULL
        OR actualEndTime > actualStartTime
    ),

    CHECK (usageType IN (
        'Sleeping',
        'Meeting'
    )),

    CHECK (assignmentStatus IN (
        'Assigned',
        'Occupied',
        'Completed',
        'Cancelled'
    ))
);

-- TABLE 21: ASSIGNMENT GUEST

CREATE TABLE assignment_guest (
    assignmentId INTEGER NOT NULL,
    personId INTEGER NOT NULL,
    isPrimaryGuest INTEGER NOT NULL DEFAULT 0,

    PRIMARY KEY (assignmentId, personId),

    FOREIGN KEY (assignmentId)
        REFERENCES room_assignment(assignmentId),

    FOREIGN KEY (personId)
        REFERENCES person(partyId),

    CHECK (isPrimaryGuest IN (0, 1))
);

-- TABLE 22: EVENT ATTENDEE

CREATE TABLE event_attendee (
    eventId INTEGER NOT NULL,
    personId INTEGER NOT NULL,
    attendeeRole TEXT DEFAULT 'Guest',

    PRIMARY KEY (eventId, personId),

    FOREIGN KEY (eventId)
        REFERENCES event(eventId),

    FOREIGN KEY (personId)
        REFERENCES person(partyId),

    CHECK (attendeeRole IN (
        'Guest',
        'Organizer',
        'Speaker',
        'Staff',
        'VIP'
    ))
);

-- TABLE 23: MEETING SLOT

-- Represents the seven meeting periods described
-- in the hotel organizational scenario.

CREATE TABLE meeting_slot (
    slotId INTEGER PRIMARY KEY,
    slotName TEXT NOT NULL UNIQUE,
    slotSequence INTEGER NOT NULL UNIQUE,
    startTime TEXT NOT NULL,
    endTime TEXT NOT NULL,

    CHECK (slotSequence BETWEEN 1 AND 7),

    CHECK (slotName IN (
        'Breakfast',
        'Morning',
        'Lunch',
        'Afternoon',
        'Supper',
        'Evening',
        'Night'
    ))
);

-- TABLE 24: MEETING BOOKING

CREATE TABLE meeting_booking (
    meetingBookingId INTEGER PRIMARY KEY,
    eventId INTEGER NOT NULL,
    roomId INTEGER NOT NULL,
    slotId INTEGER NOT NULL,
    bookingDate TEXT NOT NULL,
    attendeeCount INTEGER NOT NULL,
    includesFood INTEGER NOT NULL DEFAULT 0,
    includesBar INTEGER NOT NULL DEFAULT 0,
    baseSlotRate REAL NOT NULL,
    discountAmount REAL NOT NULL DEFAULT 0,
    isComplimentary INTEGER NOT NULL DEFAULT 0,
    bookingStatus TEXT NOT NULL DEFAULT 'Confirmed',

    FOREIGN KEY (eventId)
        REFERENCES event(eventId),

    FOREIGN KEY (roomId)
        REFERENCES meeting_room(roomId),

    FOREIGN KEY (slotId)
        REFERENCES meeting_slot(slotId),

    CHECK (attendeeCount > 0),
    CHECK (includesFood IN (0, 1)),
    CHECK (includesBar IN (0, 1)),
    CHECK (baseSlotRate >= 0),
    CHECK (discountAmount >= 0),
    CHECK (discountAmount <= baseSlotRate),
    CHECK (isComplimentary IN (0, 1)),

    CHECK (bookingStatus IN (
        'Pending',
        'Confirmed',
        'Completed',
        'Cancelled'
    ))
);

-- SECTION 5: FACILITIES AND HOTEL SERVICES

-- TABLE 25: FACILITY

CREATE TABLE facility (
    facilityId INTEGER PRIMARY KEY,
    buildingId INTEGER NOT NULL,
    facilityName TEXT NOT NULL,
    facilityType TEXT NOT NULL,
    openingTime TEXT,
    closingTime TEXT,
    maximumCapacity INTEGER,
    facilityStatus TEXT NOT NULL DEFAULT 'Open',

    FOREIGN KEY (buildingId)
        REFERENCES building(buildingId),

    CHECK (
        maximumCapacity IS NULL
        OR maximumCapacity > 0
    ),

    CHECK (facilityType IN (
        'Restaurant',
        'Indoor Pool',
        'Outdoor Pool',
        'Gym',
        'Spa',
        'Health Club',
        'Parking',
        'Retail Shop',
        'Business Center',
        'Racquetball Court',
        'Lounge',
        'Bar',
        'Other'
    )),

    CHECK (facilityStatus IN (
        'Open',
        'Closed',
        'Maintenance'
    )),

    UNIQUE (buildingId, facilityName)
);

-- TABLE 26: SERVICE

CREATE TABLE service (
    serviceId INTEGER PRIMARY KEY,
    facilityId INTEGER,
    serviceName TEXT NOT NULL,
    serviceCategory TEXT NOT NULL,
    standardPrice REAL NOT NULL,
    isActive INTEGER NOT NULL DEFAULT 1,

    FOREIGN KEY (facilityId)
        REFERENCES facility(facilityId),

    CHECK (standardPrice >= 0),
    CHECK (isActive IN (0, 1)),

    CHECK (serviceCategory IN (
        'Accommodation',
        'Dining',
        'Room Service',
        'Meeting Room',
        'Spa',
        'Fitness',
        'Parking',
        'Laundry',
        'Retail',
        'Business Services',
        'Equipment Rental',
        'Other'
    ))
);

-- SECTION 6: FINANCIAL MANAGEMENT AND BILLING

-- TABLE 27: FOLIO

-- A folio is a hotel billing account.
-- One reservation can have multiple folios,
-- allowing corporate and individual split billing.

CREATE TABLE folio (
    folioId INTEGER PRIMARY KEY,
    reservationId INTEGER NOT NULL,
    responsiblePartyId INTEGER NOT NULL,
    actingPersonId INTEGER,
    openedDate TEXT NOT NULL,
    closedDate TEXT,
    authorizedLimit REAL,
    folioStatus TEXT NOT NULL DEFAULT 'Open',

    FOREIGN KEY (reservationId)
        REFERENCES reservation(reservationId),

    FOREIGN KEY (responsiblePartyId)
        REFERENCES party(partyId),

    FOREIGN KEY (actingPersonId)
        REFERENCES person(partyId),

    CHECK (
        authorizedLimit IS NULL
        OR authorizedLimit >= 0
    ),

    CHECK (
        closedDate IS NULL
        OR closedDate >= openedDate
    ),

    CHECK (folioStatus IN (
        'Open',
        'Closed',
        'Settled',
        'Cancelled'
    ))
);

-- TABLE 28: CHARGE

CREATE TABLE charge (
    chargeId INTEGER PRIMARY KEY,
    folioId INTEGER NOT NULL,
    serviceId INTEGER NOT NULL,
    incurredByPersonId INTEGER,
    assignmentId INTEGER,
    chargeDateTime TEXT NOT NULL,
    quantity REAL NOT NULL DEFAULT 1,
    unitPrice REAL NOT NULL,
    adjustmentAmount REAL NOT NULL DEFAULT 0,
    adjustmentReason TEXT,
    description TEXT,
    transmittalNumber TEXT,

    FOREIGN KEY (folioId)
        REFERENCES folio(folioId),

    FOREIGN KEY (serviceId)
        REFERENCES service(serviceId),

    FOREIGN KEY (incurredByPersonId)
        REFERENCES person(partyId),

    FOREIGN KEY (assignmentId)
        REFERENCES room_assignment(assignmentId),

    CHECK (quantity > 0),
    CHECK (unitPrice >= 0),

    CHECK (
        quantity * unitPrice + adjustmentAmount >= 0
    ),

    CHECK (
        adjustmentAmount = 0
        OR adjustmentReason IS NOT NULL
    )
);

-- TABLE 29: PAYMENT

CREATE TABLE payment (
    paymentId INTEGER PRIMARY KEY,
    folioId INTEGER NOT NULL,
    paymentDate TEXT NOT NULL,
    amount REAL NOT NULL,
    paymentMethod TEXT NOT NULL,
    paymentType TEXT NOT NULL DEFAULT 'Payment',
    paymentStatus TEXT NOT NULL DEFAULT 'Completed',
    transactionReference TEXT UNIQUE,

    FOREIGN KEY (folioId)
        REFERENCES folio(folioId),

    CHECK (amount > 0),

    CHECK (paymentMethod IN (
        'Cash',
        'Credit Card',
        'Debit Card',
        'Bank Transfer',
        'Corporate Account',
        'Check'
    )),

    CHECK (paymentType IN (
        'Deposit',
        'Payment',
        'Refund'
    )),

    CHECK (paymentStatus IN (
        'Pending',
        'Completed',
        'Failed',
        'Cancelled'
    ))
);

-- TABLE 30: SERVICE ORDER

CREATE TABLE service_order (
    orderId INTEGER PRIMARY KEY,
    folioId INTEGER NOT NULL,
    serviceId INTEGER NOT NULL,
    assignedEmployeeId INTEGER,
    orderDateTime TEXT NOT NULL,
    expectedDate TEXT,
    completedDate TEXT,
    orderedQuantity REAL NOT NULL DEFAULT 1,
    authorizedAmount REAL,
    orderStatus TEXT NOT NULL DEFAULT 'Requested',

    FOREIGN KEY (folioId)
        REFERENCES folio(folioId),

    FOREIGN KEY (serviceId)
        REFERENCES service(serviceId),

    FOREIGN KEY (assignedEmployeeId)
        REFERENCES employee(employeeId),

    CHECK (orderedQuantity > 0),

    CHECK (
        authorizedAmount IS NULL
        OR authorizedAmount >= 0
    ),

    CHECK (
        completedDate IS NULL
        OR completedDate >= orderDateTime
    ),

    CHECK (orderStatus IN (
        'Requested',
        'Authorized',
        'In Progress',
        'Completed',
        'Cancelled'
    ))
);

-- SECTION 7: SECURITY AND ACCESS CONTROL

-- TABLE 31: KEY CARD

-- Each card belongs to either a guest or employee,
-- but cannot belong to both simultaneously.

CREATE TABLE key_card (
    cardId INTEGER PRIMARY KEY,
    cardNumber TEXT NOT NULL UNIQUE,
    personId INTEGER,
    employeeId INTEGER,
    issuedDateTime TEXT NOT NULL,
    expirationDateTime TEXT NOT NULL,
    cardStatus TEXT NOT NULL DEFAULT 'Active',

    FOREIGN KEY (personId)
        REFERENCES person(partyId),

    FOREIGN KEY (employeeId)
        REFERENCES employee(employeeId),

    CHECK (expirationDateTime > issuedDateTime),

    CHECK (
        (personId IS NOT NULL AND employeeId IS NULL)
        OR
        (personId IS NULL AND employeeId IS NOT NULL)
    ),

    CHECK (cardStatus IN (
        'Active',
        'Expired',
        'Lost',
        'Disabled',
        'Returned'
    ))
);

-- TABLE 32: CARD READER

CREATE TABLE card_reader (
    readerId INTEGER PRIMARY KEY,
    roomId INTEGER,
    facilityId INTEGER,
    readerLabel TEXT NOT NULL,
    readerStatus TEXT NOT NULL DEFAULT 'Active',

    FOREIGN KEY (roomId)
        REFERENCES room(roomId),

    FOREIGN KEY (facilityId)
        REFERENCES facility(facilityId),

    CHECK (
        (roomId IS NOT NULL AND facilityId IS NULL)
        OR
        (roomId IS NULL AND facilityId IS NOT NULL)
    ),

    CHECK (readerStatus IN (
        'Active',
        'Inactive',
        'Maintenance'
    ))
);

-- TABLE 33: ACCESS PERMISSION

CREATE TABLE access_permission (
    permissionId INTEGER PRIMARY KEY,
    cardId INTEGER NOT NULL,
    readerId INTEGER NOT NULL,
    validFrom TEXT NOT NULL,
    validUntil TEXT NOT NULL,
    permissionStatus TEXT NOT NULL DEFAULT 'Active',

    FOREIGN KEY (cardId)
        REFERENCES key_card(cardId),

    FOREIGN KEY (readerId)
        REFERENCES card_reader(readerId),

    CHECK (validUntil > validFrom),

    CHECK (permissionStatus IN (
        'Active',
        'Revoked',
        'Expired'
    )),

    UNIQUE (cardId, readerId, validFrom)
);

-- TABLE 34: CARD ACCESS LOG

CREATE TABLE card_access_log (
    accessLogId INTEGER PRIMARY KEY,
    cardId INTEGER NOT NULL,
    readerId INTEGER NOT NULL,
    accessDateTime TEXT NOT NULL,
    accessDirection TEXT NOT NULL,
    accessResult TEXT NOT NULL,
    denialReason TEXT,

    FOREIGN KEY (cardId)
        REFERENCES key_card(cardId),

    FOREIGN KEY (readerId)
        REFERENCES card_reader(readerId),

    CHECK (accessDirection IN (
        'Entry',
        'Exit',
        'Location Scan'
    )),

    CHECK (accessResult IN (
        'Granted',
        'Denied'
    )),

    CHECK (
        accessResult != 'Denied'
        OR denialReason IS NOT NULL
    )
);

-- SECTION 8: GUEST COMMUNICATION

-- TABLE 35: GUEST MESSAGE

CREATE TABLE guest_message (
    messageId INTEGER PRIMARY KEY,
    recipientPersonId INTEGER NOT NULL,
    recordedByEmployeeId INTEGER,
    senderName TEXT NOT NULL,
    senderContact TEXT,
    messageText TEXT NOT NULL,
    receivedDateTime TEXT NOT NULL,
    deliveredDateTime TEXT,
    messageStatus TEXT NOT NULL DEFAULT 'Pending',

    FOREIGN KEY (recipientPersonId)
        REFERENCES person(partyId),

    FOREIGN KEY (recordedByEmployeeId)
        REFERENCES employee(employeeId),

    CHECK (
        deliveredDateTime IS NULL
        OR deliveredDateTime >= receivedDateTime
    ),

    CHECK (messageStatus IN (
        'Pending',
        'Delivered',
        'Read',
        'Cancelled'
    ))
);

-- SECTION 9: DATABASE INDEXES

CREATE INDEX idx_building_hotel
ON building(hotelId);

CREATE INDEX idx_wing_building
ON wing(buildingId);

CREATE INDEX idx_floor_wing
ON floor(wingId);

CREATE INDEX idx_room_floor
ON room(floorId);

CREATE INDEX idx_reservation_hotel
ON reservation(hotelId);

CREATE INDEX idx_reservation_party
ON reservation(bookedByPartyId);

CREATE INDEX idx_reservation_dates
ON reservation(plannedStartTime, plannedEndTime);

CREATE INDEX idx_assignment_room_dates
ON room_assignment(roomId, startTime, endTime);

CREATE INDEX idx_assignment_reservation
ON room_assignment(reservationId);

CREATE INDEX idx_room_status
ON room_status_log(roomId, statusStart);

CREATE INDEX idx_event_hotel
ON event(hotelId);

CREATE INDEX idx_meeting_booking_date
ON meeting_booking(roomId, bookingDate, slotId);

CREATE UNIQUE INDEX idx_active_meeting_slot
ON meeting_booking(roomId, bookingDate, slotId)
WHERE bookingStatus != 'Cancelled';

CREATE UNIQUE INDEX idx_current_room_status
ON room_status_log(roomId)
WHERE statusEnd IS NULL;

CREATE UNIQUE INDEX idx_primary_assignment_guest
ON assignment_guest(assignmentId)
WHERE isPrimaryGuest = 1;

CREATE INDEX idx_folio_reservation
ON folio(reservationId);

CREATE INDEX idx_charge_folio
ON charge(folioId);

CREATE INDEX idx_charge_date
ON charge(chargeDateTime);

CREATE INDEX idx_payment_folio
ON payment(folioId);

CREATE INDEX idx_service_order_status
ON service_order(orderStatus);

CREATE INDEX idx_access_log_card
ON card_access_log(cardId, accessDateTime);

CREATE INDEX idx_access_log_reader
ON card_access_log(readerId, accessDateTime);

-- SECTION 10: DATABASE VIEWS

-- VIEW 1: ROOM LOCATION

CREATE VIEW v_room_location AS
SELECT
    r.roomId,
    r.roomNumber,
    r.roomName,
    r.baseDailyRate,
    rt.typeName AS roomType,
    f.floorNumber,
    w.wingId,
    w.wingCode,
    w.assignmentSequence,
    b.buildingId,
    b.buildingName,
    h.hotelId,
    h.hotelName,
    h.city,
    h.country
FROM room r
JOIN room_type rt
    ON r.roomTypeId = rt.roomTypeId
JOIN floor f
    ON r.floorId = f.floorId
JOIN wing w
    ON f.wingId = w.wingId
JOIN building b
    ON w.buildingId = b.buildingId
JOIN hotel h
    ON b.hotelId = h.hotelId;

-- VIEW 2: FOLIO BALANCES

CREATE VIEW v_folio_balance AS
WITH charge_totals AS (
    SELECT
        folioId,
        SUM(
            quantity * unitPrice + adjustmentAmount
        ) AS totalCharges
    FROM charge
    GROUP BY folioId
),
payment_totals AS (
    SELECT
        folioId,
        SUM(
            CASE
                WHEN paymentType = 'Refund'
                    THEN -amount
                ELSE amount
            END
        ) AS totalPayments
    FROM payment
    WHERE paymentStatus = 'Completed'
    GROUP BY folioId
)
SELECT
    f.folioId,
    f.reservationId,
    f.responsiblePartyId,
    f.folioStatus,
    ROUND(COALESCE(c.totalCharges, 0), 2)
        AS totalCharges,
    ROUND(COALESCE(p.totalPayments, 0), 2)
        AS totalPayments,
    ROUND(
        COALESCE(c.totalCharges, 0)
        - COALESCE(p.totalPayments, 0),
        2
    ) AS outstandingBalance
FROM folio f
LEFT JOIN charge_totals c
    ON f.folioId = c.folioId
LEFT JOIN payment_totals p
    ON f.folioId = p.folioId;

-- VIEW 3: CURRENT ROOM STATUS

CREATE VIEW v_current_room_status AS
SELECT
    rl.hotelId,
    rl.hotelName,
    rl.roomId,
    rl.roomNumber,
    rl.roomType,
    COALESCE(rsl.roomStatus, 'Unknown')
        AS currentStatus,
    rsl.statusStart,
    rsl.employeeId
FROM v_room_location rl
LEFT JOIN room_status_log rsl
    ON rl.roomId = rsl.roomId
    AND rsl.statusEnd IS NULL;

-- VIEW 4: MEETING BOOKING CHARGES

CREATE VIEW v_meeting_booking_charge AS
SELECT
    mb.meetingBookingId,
    mb.eventId,
    e.eventName,
    mb.roomId,
    ms.slotName,
    mb.bookingDate,
    mb.attendeeCount,
    mb.baseSlotRate,
    mb.discountAmount,
    mb.isComplimentary,
    CASE
        WHEN mb.isComplimentary = 1 THEN 0
        ELSE mb.baseSlotRate - mb.discountAmount
    END AS finalSlotCharge
FROM meeting_booking mb
JOIN event e
    ON mb.eventId = e.eventId
JOIN meeting_slot ms
    ON mb.slotId = ms.slotId
WHERE mb.bookingStatus != 'Cancelled';

-- VIEW 5: HOTEL REVENUE BY SERVICE CATEGORY

CREATE VIEW v_hotel_service_revenue AS
SELECT
    h.hotelId,
    h.hotelName,
    s.serviceCategory,
    COUNT(c.chargeId) AS numberOfCharges,
    ROUND(
        SUM(c.quantity * c.unitPrice
            + c.adjustmentAmount),
        2
    ) AS recordedCharges
FROM charge c
JOIN service s
    ON c.serviceId = s.serviceId
JOIN folio f
    ON c.folioId = f.folioId
JOIN reservation r
    ON f.reservationId = r.reservationId
JOIN hotel h
    ON r.hotelId = h.hotelId
WHERE f.folioStatus != 'Cancelled'
GROUP BY
    h.hotelId,
    h.hotelName,
    s.serviceCategory;
-- SECTION 11: DATABASE TRIGGERS

-- Prevent overlapping active room assignments.

CREATE TRIGGER trg_prevent_room_overlap_insert
BEFORE INSERT ON room_assignment
WHEN NEW.assignmentStatus != 'Cancelled'
AND EXISTS (
    SELECT 1
    FROM room_assignment ra
    WHERE ra.roomId = NEW.roomId
      AND ra.assignmentStatus != 'Cancelled'
      AND NEW.startTime < ra.endTime
      AND NEW.endTime > ra.startTime
)
BEGIN
    SELECT RAISE(
        ABORT,
        'Room already assigned during this period'
    );
END;

CREATE TRIGGER trg_prevent_room_overlap_update
BEFORE UPDATE ON room_assignment
WHEN NEW.assignmentStatus != 'Cancelled'
AND EXISTS (
    SELECT 1
    FROM room_assignment ra
    WHERE ra.roomId = NEW.roomId
      AND ra.assignmentId != OLD.assignmentId
      AND ra.assignmentStatus != 'Cancelled'
      AND NEW.startTime < ra.endTime
      AND NEW.endTime > ra.startTime
)
BEGIN
    SELECT RAISE(
        ABORT,
        'Updated assignment overlaps another booking'
    );
END;

-- Prevent a reservation from receiving a room
-- belonging to a different hotel.

CREATE TRIGGER trg_assignment_hotel_insert
BEFORE INSERT ON room_assignment
WHEN NOT EXISTS (
    SELECT 1
    FROM reservation r
    JOIN v_room_location rl
        ON r.hotelId = rl.hotelId
    WHERE r.reservationId = NEW.reservationId
      AND rl.roomId = NEW.roomId
)
BEGIN
    SELECT RAISE(
        ABORT,
        'Room and reservation belong to different hotels'
    );
END;

CREATE TRIGGER trg_assignment_hotel_update
BEFORE UPDATE ON room_assignment
WHEN NOT EXISTS (
    SELECT 1
    FROM reservation r
    JOIN v_room_location rl
        ON r.hotelId = rl.hotelId
    WHERE r.reservationId = NEW.reservationId
      AND rl.roomId = NEW.roomId
)
BEGIN
    SELECT RAISE(
        ABORT,
        'Room and reservation belong to different hotels'
    );
END;

-- Prevent sleeping assignments in rooms
-- without sleeping-room specifications or toilets.

CREATE TRIGGER trg_validate_sleeping_assignment
BEFORE INSERT ON room_assignment
WHEN NEW.usageType = 'Sleeping'
AND NOT EXISTS (
    SELECT 1
    FROM sleeping_room sr
    JOIN room r ON sr.roomId = r.roomId
    WHERE sr.roomId = NEW.roomId
      AND r.hasToilet = 1
)
BEGIN
    SELECT RAISE(
        ABORT,
        'Room is not eligible for sleeping'
    );
END;

-- Prevent meeting assignments in rooms
-- without meeting-room specifications.

CREATE TRIGGER trg_validate_meeting_assignment
BEFORE INSERT ON room_assignment
WHEN NEW.usageType = 'Meeting'
AND NOT EXISTS (
    SELECT 1
    FROM meeting_room
    WHERE roomId = NEW.roomId
)
BEGIN
    SELECT RAISE(
        ABORT,
        'Room is not eligible for meetings'
    );
END;

-- Validate the party subtype when creating a person.

CREATE TRIGGER trg_validate_person
BEFORE INSERT ON person
WHEN NOT EXISTS (
    SELECT 1
    FROM party
    WHERE partyId = NEW.partyId
      AND partyType = 'Person'
)
BEGIN
    SELECT RAISE(
        ABORT,
        'Party must be classified as a person'
    );
END;

-- Validate the party subtype when creating
-- an organization.

CREATE TRIGGER trg_validate_organization
BEFORE INSERT ON organization
WHEN NOT EXISTS (
    SELECT 1
    FROM party
    WHERE partyId = NEW.partyId
      AND partyType = 'Organization'
)
BEGIN
    SELECT RAISE(
        ABORT,
        'Party must be classified as an organization'
    );
END;

-- Validate meeting room capacity.

CREATE TRIGGER trg_meeting_capacity
BEFORE INSERT ON meeting_booking
WHEN NEW.attendeeCount > (
    SELECT seatingCapacity
    FROM meeting_room
    WHERE roomId = NEW.roomId
)
BEGIN
    SELECT RAISE(
        ABORT,
        'Attendance exceeds meeting room capacity'
    );
END;

COMMIT;

