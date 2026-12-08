
import sqlite3
import random
from pathlib import Path
from datetime import datetime, timedelta

random.seed(381)

schema_file = Path("schema.sql")
db_file = Path("last_resort_final.db")

start_date = datetime(2026, 4, 1)
end_date = datetime(2026, 10, 1)

if not schema_file.exists():
    raise FileNotFoundError("schema_final.sql not found!")

if db_file.exists():
    raise FileExistsError("The final database already exists. Back it up before generating new data.")

connection = sqlite3.connect(db_file)
connection.execute("PRAGMA foreign_keys = ON;")
cursor = connection.cursor()

with open(schema_file, "r", encoding="utf-8") as file:
    connection.executescript(file.read())


# Helper functions for inserting records and formatting dates
def insert(table, **values):
    columns = ", ".join(values.keys())
    placeholders = ", ".join(["?"] * len(values))

    cursor.execute(
        f"INSERT INTO {table} ({columns}) VALUES ({placeholders})",
        tuple(values.values())
    )

    return cursor.lastrowid


def date_string(date):
    return date.strftime("%Y-%m-%d")


def time_string(date):
    return date.strftime("%Y-%m-%d %H:%M:%S")


def random_date():
    return start_date + timedelta(
        days=random.randint(0, (end_date - start_date).days - 1)
    )


first_names = [
    "Emma", "Olivia", "Sophia", "Mia", "Charlotte",
    "James", "Noah", "Liam", "Lucas", "Daniel",
    "Aisha", "Omar", "Sara", "Adam", "Maya",
    "Priya", "Arjun", "Minji", "Alex", "Jordan"
]

last_names = [
    "Smith", "Johnson", "Brown", "Garcia", "Davis",
    "Wilson", "Thomas", "Lee", "Kim", "Patel",
    "Rahman", "Ahmed", "Khan", "Ali", "Chen",
    "Park", "Singh", "Nguyen", "Martin", "Jones"
]

hotel_rooms = {}
hotel_meeting_rooms = {}
hotel_employees = {}
hotel_facilities = {}
hotel_services = {}
room_readers = {}
facility_readers = {}
room_rates = {}
room_schedule = {}
room_history = {}
guest_schedule = {}
meeting_capacity = {}
meeting_rates = {}
meeting_schedule = set()

hotel_ids = []
person_ids = []
organization_ids = []
events = []
reservations = []


# Create room types
room_types = {}

for name in [
    "Standard", "Deluxe", "Suite",
    "Accessible", "Meeting Room", "Ballroom"
]:
    room_types[name] = insert(
        "room_type",
        typeName=name
    )


# Create hotels and their buildings, wings, floors and rooms
hotels = [
    ("Last Resort Manhattan", "New York", 250),
    ("Last Resort Miami", "Miami", 210),
    ("Last Resort Los Angeles", "Los Angeles", 230),
    ("Last Resort Chicago", "Chicago", 180)
]

for number, (name, city, rate) in enumerate(hotels, start=1):

    hotel_id = insert(
        "hotel",
        hotelName=name,
        address=f"{100 + number} Resort Avenue",
        city=city,
        country="USA",
        phone=f"555-010-{number:04d}",
        email=f"hotel{number}@example.com"
    )

    hotel_ids.append(hotel_id)

    hotel_rooms[hotel_id] = []
    hotel_meeting_rooms[hotel_id] = []
    hotel_employees[hotel_id] = []
    hotel_facilities[hotel_id] = []
    hotel_services[hotel_id] = []

    for building_number in range(1, 3):

        building_id = insert(
            "building",
            hotelId=hotel_id,
            buildingName=f"Building {building_number}"
        )

        for wing_number, wing_name in enumerate(["A", "B"], start=1):

            wing_id = insert(
                "wing",
                buildingId=building_id,
                wingCode=wing_name,
                assignmentSequence=wing_number,
                nearIndoorPool=int(wing_name == "A"),
                nearOutdoorPool=int(wing_name == "B"),
                nearParking=int(building_number == 1),
                isHandicapAccessible=1
            )

            for floor_number in range(1, 4):

                floor_id = insert(
                    "floor",
                    wingId=wing_id,
                    floorNumber=floor_number,
                    isNonSmoking=1
                )

                previous_room = None

                for room_number in range(1, 6):

                    room_type = random.choices(
                        ["Standard", "Deluxe", "Suite", "Accessible"],
                        weights=[55, 25, 10, 10]
                    )[0]

                    capacity = 4 if room_type == "Suite" else 2

                    extra_rate = {
                        "Standard": 0,
                        "Deluxe": 50,
                        "Suite": 130,
                        "Accessible": 0
                    }[room_type]

                    room_rate = rate + extra_rate

                    room_id = insert(
                        "room",
                        floorId=floor_id,
                        roomTypeId=room_types[room_type],
                        roomNumber=f"{floor_number}{room_number:02d}",
                        roomName=f"{wing_name}-{floor_number}{room_number:02d}",
                        baseDailyRate=room_rate,
                        hasToilet=1,
                        isAccessible=int(room_type == "Accessible")
                    )

                    insert(
                        "sleeping_room",
                        roomId=room_id,
                        sleepingCapacity=capacity,
                        isSmoking=0,
                        hasLargeOpenArea=int(room_type == "Suite"),
                        maxRollawayBeds=1
                    )

                    bed_count = 2 if capacity == 4 else 1

                    for bed_number in range(1, bed_count + 1):

                        insert(
                            "room_bed",
                            roomId=room_id,
                            bedNumber=bed_number,
                            bedSize="Queen",
                            bedType="Permanent"
                        )

                    hotel_rooms[hotel_id].append(room_id)
                    room_rates[room_id] = room_rate
                    room_schedule[room_id] = []
                    room_history[room_id] = []

                    if previous_room is not None:

                        insert(
                            "room_adjacency",
                            roomId=previous_room,
                            adjacentRoomId=room_id,
                            doorType="Adjacent Only"
                        )

                    previous_room = room_id

                if floor_number == 1:

                    room_id = insert(
                        "room",
                        floorId=floor_id,
                        roomTypeId=room_types["Meeting Room"],
                        roomNumber="M01",
                        roomName=f"Wing {wing_name} Conference Room",
                        baseDailyRate=0,
                        isAccessible=1
                    )

                    capacity = random.choice([40, 60, 100])
                    slot_rate = random.choice([300, 450, 600])

                    insert(
                        "meeting_room",
                        roomId=room_id,
                        seatingCapacity=capacity,
                        eatingSlotRate=slot_rate
                    )

                    hotel_meeting_rooms[hotel_id].append(room_id)
                    meeting_capacity[room_id] = capacity
                    meeting_rates[room_id] = slot_rate

        facilities = [
            ("Restaurant", "Restaurant"),
            ("Fitness Center", "Gym"),
            ("Swimming Pool", "Indoor Pool"),
            ("Outdoor Pool", "Outdoor Pool"),
            ("Wellness Center", "Spa"),
            ("Business Center", "Business Center"),
            ("Parking Garage", "Parking"),
            ("Gift Shop", "Retail Shop")
        ]

        for facility_name, facility_type in facilities:

            facility_id = insert(
                "facility",
                buildingId=building_id,
                facilityName=facility_name,
                facilityType=facility_type,
                openingTime="07:00",
                closingTime="22:00",
                maximumCapacity=random.randint(30, 150)
            )

            hotel_facilities[hotel_id].append(facility_id)

            facility_readers[facility_id] = insert(
                "card_reader",
                facilityId=facility_id,
                readerLabel=f"Facility Entrance {facility_id}"
            )

print("Hotels, rooms and facilities created.")


# Create hotel employees
roles = [
    "Hotel Manager",
    "Front Desk Agent",
    "Housekeeper",
    "Maintenance Technician",
    "Security Officer",
    "Event Coordinator",
    "Restaurant Server",
    "Concierge"
]

for hotel_id in hotel_ids:

    for number in range(25):

        employee_id = insert(
            "employee",
            hotelId=hotel_id,
            firstName=random.choice(first_names),
            lastName=random.choice(last_names),
            jobRole=roles[number % len(roles)],
            email=f"employee{hotel_id}_{number}@example.com",
            hireDate="2025-01-01"
        )

        hotel_employees[hotel_id].append(employee_id)

print("Employees created.")


# Create individual customers
for number in range(1500):

    party_id = insert(
        "party",
        partyType="Person",
        phone=f"555-020-{number:04d}",
        email=f"guest{number}@example.com",
        billingAddress=f"{number + 1} Sample Street"
    )

    insert(
        "person",
        partyId=party_id,
        firstName=random.choice(first_names),
        lastName=random.choice(last_names),
        locationConfidential=int(random.random() < 0.08)
    )

    person_ids.append(party_id)


# Create organizations and their representatives
company_names = [
    "Atlas Consulting",
    "Horizon Technologies",
    "Summit Financial",
    "Evergreen Healthcare",
    "Meridian University",
    "Northstar Media",
    "Pinnacle Solutions",
    "Cedar Research"
]

for number in range(40):

    party_id = insert(
        "party",
        partyType="Organization",
        phone=f"555-030-{number:04d}",
        email=f"company{number}@example.com",
        billingAddress=f"{number + 100} Business Avenue"
    )

    insert(
        "organization",
        partyId=party_id,
        organizationName=f"{company_names[number % 8]} {number + 1}",
        organizationType=random.choice([
            "Corporation", "Nonprofit", "University"
        ])
    )

    organization_ids.append(party_id)

    for person_id in random.sample(person_ids, 2):

        insert(
            "organization_representative",
            organizationId=party_id,
            personId=person_id,
            representativeRole="Event Representative"
        )

print("Customers and organizations created.")


# Create meeting time slots
slots = [
    ("Breakfast", "07:00", "09:00"),
    ("Morning", "09:00", "12:00"),
    ("Lunch", "12:00", "14:00"),
    ("Afternoon", "14:00", "17:00"),
    ("Supper", "17:00", "19:00"),
    ("Evening", "19:00", "22:00"),
    ("Night", "22:00", "23:59")
]

slot_ids = {}

for number, (name, start, end) in enumerate(slots, start=1):

    slot_ids[name] = insert(
        "meeting_slot",
        slotName=name,
        slotSequence=number,
        startTime=start,
        endTime=end
    )


# Create events and meeting room bookings
event_types = [
    "Corporate Conference",
    "Wedding",
    "Business Meeting",
    "Training Seminar",
    "Academic Conference",
    "Networking Reception"
]

for number in range(100):

    hotel_id = random.choice(hotel_ids)
    organizer_id = random.choice(organization_ids)
    event_date = random_date()

    room_id = random.choice(hotel_meeting_rooms[hotel_id])
    attendance = random.randint(15, meeting_capacity[room_id])

    selected_slots = ["Lunch", "Afternoon"]

    keys = [
        (room_id, date_string(event_date), slot_ids[name])
        for name in selected_slots
    ]

    if any(key in meeting_schedule for key in keys):
        continue

    event_type = random.choice(event_types)

    event_id = insert(
        "event",
        hotelId=hotel_id,
        organizerPartyId=organizer_id,
        eventName=f"{event_type} {number + 1}",
        eventType=event_type,
        startDate=date_string(event_date),
        endDate=date_string(event_date),
        expectedAttendance=attendance,
        eventStatus="Completed"
    )

    attendees = random.sample(person_ids, attendance)

    events.append({
        "event_id": event_id,
        "hotel_id": hotel_id,
        "organizer_id": organizer_id,
        "date": event_date,
        "attendees": attendees
    })

    for person_id in attendees:

        insert(
            "event_attendee",
            eventId=event_id,
            personId=person_id,
            attendeeRole="Guest"
        )

    for slot_name, key in zip(selected_slots, keys):

        includes_food = int(slot_name == "Lunch")
        rate = meeting_rates[room_id]

        if not includes_food:
            rate *= 0.5

        insert(
            "meeting_booking",
            eventId=event_id,
            roomId=room_id,
            slotId=slot_ids[slot_name],
            bookingDate=date_string(event_date),
            attendeeCount=attendance,
            includesFood=includes_food,
            baseSlotRate=rate,
            isComplimentary=int(slot_name == "Afternoon"),
            bookingStatus="Completed"
        )

        meeting_schedule.add(key)

print("Events and meeting bookings created.")


# Create services available at each hotel
services = [
    ("Room Accommodation", "Accommodation", 200),
    ("Breakfast", "Dining", 25),
    ("Lunch", "Dining", 35),
    ("Dinner", "Dining", 55),
    ("Room Service", "Room Service", 40),
    ("Massage", "Spa", 100),
    ("Fitness Class", "Fitness", 20),
    ("Parking", "Parking", 35),
    ("Laundry", "Laundry", 25),
    ("Gift Shop Purchase", "Retail", 30),
    ("Printing", "Business Services", 10),
    ("Computer Rental", "Equipment Rental", 45),
    ("Meeting Room Rental", "Meeting Room", 300)
]

facility_types = {
    "Dining": "Restaurant",
    "Spa": "Spa",
    "Fitness": "Gym",
    "Parking": "Parking",
    "Retail": "Retail Shop",
    "Business Services": "Business Center",
    "Equipment Rental": "Business Center"
}

for hotel_id in hotel_ids:

    for name, category, price in services:

        facility_id = None

        if category in facility_types:

            for candidate in hotel_facilities[hotel_id]:

                result = cursor.execute(
                    "SELECT facilityType FROM facility WHERE facilityId = ?",
                    (candidate,)
                ).fetchone()

                if result[0] == facility_types[category]:
                    facility_id = candidate
                    break

        service_id = insert(
            "service",
            facilityId=facility_id,
            serviceName=name,
            serviceCategory=category,
            standardPrice=price
        )

        hotel_services[hotel_id].append(
            (service_id, name, category, price)
        )

print("Hotel services created.")


# Generate reservations across six months
for number in range(3500):

    hotel_id = random.choice(hotel_ids)
    guest_id = random.choice(person_ids)

    check_in = random_date().replace(hour=15)

    nights = random.choices(
        [1, 2, 3, 4, 5, 6, 7],
        weights=[15, 25, 25, 15, 10, 5, 5]
    )[0]

    check_out = (
        check_in + timedelta(days=nights)
    ).replace(hour=11)

    if check_out > end_date:
        continue

    booking_date = check_in - timedelta(
        days=random.randint(1, 120)
    )

    status = random.choices(
        ["Completed", "Cancelled", "No Show"],
        weights=[85, 12, 3]
    )[0]

    event_id = None
    responsible_party = guest_id

    matching_events = [
        event for event in events
        if event["hotel_id"] == hotel_id
        and check_in.date() <= event["date"].date() < check_out.date()
    ]

    if matching_events and random.random() < 0.20:

        event = random.choice(matching_events)
        event_id = event["event_id"]
        responsible_party = event["organizer_id"]
        guest_id = random.choice(event["attendees"])

    available_rooms = []

    for room_id in hotel_rooms[hotel_id]:

        conflict = any(
            check_in < end and check_out > start
            for start, end in room_schedule[room_id]
        )

        if not conflict:
            available_rooms.append(room_id)

    if status == "Completed" and not available_rooms:
        continue

    # Skip this booking if the guest is already staying somewhere else
    guest_busy = any(
        check_in < end and check_out > start
        for start, end in guest_schedule.get(guest_id, [])
    )

    if status == "Completed" and guest_busy:
        continue

    reservation_id = insert(
        "reservation",
        hotelId=hotel_id,
        bookedByPartyId=responsible_party,
        eventId=event_id,
        dateMade=time_string(booking_date),
        plannedStartTime=time_string(check_in),
        plannedEndTime=time_string(check_out),
        reservationStatus=status,
        requiredDepositAmount=100,
        confirmationNumber=f"LRH-{number + 1:06d}",
        bookingChannel=random.choice([
            "Website", "Phone", "Direct",
            "Corporate", "Travel Agency"
        ])
    )

    insert(
        "reservation_requirement",
        reservationId=reservation_id,
        requestedGuestCount=1,
        requestedBedSize="Queen",
        requestedBedCount=1,
        smokingPreference="Non-Smoking"
    )

    if status != "Completed":
        continue

    room_id = available_rooms[0]
    rate = room_rates[room_id]

    if check_in.month in [6, 7, 8]:
        rate = round(rate * 1.15, 2)

    assignment_id = insert(
        "room_assignment",
        reservationId=reservation_id,
        roomId=room_id,
        startTime=time_string(check_in),
        endTime=time_string(check_out),
        actualStartTime=time_string(check_in),
        actualEndTime=time_string(check_out),
        agreedRate=rate,
        usageType="Sleeping",
        assignmentStatus="Completed"
    )

    room_schedule[room_id].append((check_in, check_out))
    room_history[room_id].append((check_in, check_out))
    guest_schedule.setdefault(guest_id, []).append((check_in, check_out))

    insert(
        "assignment_guest",
        assignmentId=assignment_id,
        personId=guest_id,
        isPrimaryGuest=1
    )

    reservations.append({
        "reservation_id": reservation_id,
        "assignment_id": assignment_id,
        "hotel_id": hotel_id,
        "guest_id": guest_id,
        "party_id": responsible_party,
        "room_id": room_id,
        "check_in": check_in,
        "check_out": check_out,
        "nights": nights,
        "rate": rate
    })

print("Reservations and room assignments created.")


# Create billing accounts, charges and payments
for record in reservations:

    hotel_id = record["hotel_id"]
    guest_id = record["guest_id"]

    folio_id = insert(
        "folio",
        reservationId=record["reservation_id"],
        responsiblePartyId=record["party_id"],
        actingPersonId=guest_id,
        openedDate=time_string(record["check_in"]),
        closedDate=time_string(record["check_out"]),
        folioStatus="Closed"
    )

    room_service_id = hotel_services[hotel_id][0][0]
    total = 0

    for night in range(record["nights"]):

        charge_date = record["check_in"] + timedelta(days=night)

        insert(
            "charge",
            folioId=folio_id,
            serviceId=room_service_id,
            incurredByPersonId=guest_id,
            assignmentId=record["assignment_id"],
            chargeDateTime=time_string(charge_date),
            quantity=1,
            unitPrice=record["rate"],
            description="Nightly accommodation"
        )

        total += record["rate"]

    personal_folio = folio_id
    personal_total = 0

    # Separate personal expenses from corporate expenses
    if record["party_id"] != guest_id:

        personal_folio = insert(
            "folio",
            reservationId=record["reservation_id"],
            responsiblePartyId=guest_id,
            actingPersonId=guest_id,
            openedDate=time_string(record["check_in"]),
            closedDate=time_string(record["check_out"]),
            folioStatus="Closed"
        )

    extra_services = [
        service for service in hotel_services[hotel_id]
        if service[2] not in ["Accommodation", "Meeting Room"]
    ]

    for number in range(random.randint(1, 5)):

        service_id, name, category, price = random.choice(extra_services)

        order_time = record["check_in"] + timedelta(
            hours=random.randint(0, 5)
        )

        completed_time = order_time + timedelta(hours=1)
        quantity = random.randint(1, 2)
        amount = price * quantity

        insert(
            "service_order",
            folioId=personal_folio,
            serviceId=service_id,
            assignedEmployeeId=random.choice(hotel_employees[hotel_id]),
            orderDateTime=time_string(order_time),
            expectedDate=time_string(completed_time),
            completedDate=time_string(completed_time),
            orderedQuantity=quantity,
            authorizedAmount=amount,
            orderStatus="Completed"
        )

        insert(
            "charge",
            folioId=personal_folio,
            serviceId=service_id,
            incurredByPersonId=guest_id,
            chargeDateTime=time_string(completed_time),
            quantity=quantity,
            unitPrice=price,
            description=name
        )

        if personal_folio == folio_id:
            total += amount
        else:
            personal_total += amount

    deposit = min(100, total)

    insert(
        "payment",
        folioId=folio_id,
        paymentDate=time_string(record["check_in"]),
        amount=deposit,
        paymentMethod="Credit Card",
        paymentType="Deposit"
    )

    balance = round(total - deposit, 2)
    fully_paid = random.random() < 0.93

    if balance > 0:

        payment_amount = balance if fully_paid else round(balance / 2, 2)

        insert(
            "payment",
            folioId=folio_id,
            paymentDate=time_string(record["check_out"]),
            amount=payment_amount,
            paymentMethod=random.choice([
                "Credit Card", "Debit Card", "Bank Transfer"
            ]),
            paymentType="Payment"
        )

    if fully_paid or balance == 0:

        cursor.execute(
            "UPDATE folio SET folioStatus = 'Settled' WHERE folioId = ?",
            (folio_id,)
        )

    if personal_folio != folio_id:

        if personal_total > 0:

            insert(
                "payment",
                folioId=personal_folio,
                paymentDate=time_string(record["check_out"]),
                amount=personal_total,
                paymentMethod="Credit Card",
                paymentType="Payment"
            )

        cursor.execute(
            "UPDATE folio SET folioStatus = 'Settled' WHERE folioId = ?",
            (personal_folio,)
        )

print("Charges and payments created.")


# Create room status histories
for hotel_id in hotel_ids:

    for room_id in hotel_rooms[hotel_id]:

        history = sorted(room_history[room_id])
        employee_id = random.choice(hotel_employees[hotel_id])
        previous_end = start_date

        for start, end in history:

            if start > previous_end:

                insert(
                    "room_status_log",
                    roomId=room_id,
                    employeeId=employee_id,
                    roomStatus="Available",
                    statusStart=time_string(previous_end),
                    statusEnd=time_string(start)
                )

            insert(
                "room_status_log",
                roomId=room_id,
                employeeId=employee_id,
                roomStatus="Occupied",
                statusStart=time_string(start),
                statusEnd=time_string(end)
            )

            next_start = min(
                (
                    future_start
                    for future_start, _ in history
                    if future_start >= end
                ),
                default=end_date
            )

            cleaning_end = min(
                end + timedelta(minutes=random.randint(30, 120)),
                next_start,
                end_date
            )

            if cleaning_end > end:

                insert(
                    "room_status_log",
                    roomId=room_id,
                    employeeId=employee_id,
                    roomStatus="Cleaning",
                    statusStart=time_string(end),
                    statusEnd=time_string(cleaning_end)
                )

            previous_end = cleaning_end

        insert(
            "room_status_log",
            roomId=room_id,
            employeeId=employee_id,
            roomStatus="Available",
            statusStart=time_string(previous_end)
        )

print("Room status records created.")


# Create card readers for rooms
for hotel_id in hotel_ids:

    rooms = hotel_rooms[hotel_id] + hotel_meeting_rooms[hotel_id]

    for room_id in rooms:

        room_readers[room_id] = insert(
            "card_reader",
            roomId=room_id,
            readerLabel=f"Room Entrance {room_id}"
        )


# Create guest key cards and access records
for record in reservations:

    guest_id = record["guest_id"]
    hotel_id = record["hotel_id"]
    check_in = record["check_in"]
    check_out = record["check_out"]

    card_id = insert(
        "key_card",
        cardNumber=f"GUEST-{record['assignment_id']:07d}",
        personId=guest_id,
        issuedDateTime=time_string(check_in),
        expirationDateTime=time_string(check_out),
        cardStatus="Returned"
    )

    reader_id = room_readers[record["room_id"]]

    insert(
        "access_permission",
        cardId=card_id,
        readerId=reader_id,
        validFrom=time_string(check_in),
        validUntil=time_string(check_out),
        permissionStatus="Expired"
    )

    insert(
        "card_access_log",
        cardId=card_id,
        readerId=reader_id,
        accessDateTime=time_string(check_in + timedelta(minutes=15)),
        accessDirection="Entry",
        accessResult="Granted"
    )

    insert(
        "card_access_log",
        cardId=card_id,
        readerId=reader_id,
        accessDateTime=time_string(check_out - timedelta(minutes=15)),
        accessDirection="Exit",
        accessResult="Granted"
    )

    selected_facilities = random.sample(
        hotel_facilities[hotel_id],
        random.randint(1, 3)
    )

    for facility_id in selected_facilities:

        facility_reader = facility_readers[facility_id]

        insert(
            "access_permission",
            cardId=card_id,
            readerId=facility_reader,
            validFrom=time_string(check_in),
            validUntil=time_string(check_out),
            permissionStatus="Expired"
        )

        visit_time = check_in + timedelta(
            hours=random.randint(1, 5)
        )

        insert(
            "card_access_log",
            cardId=card_id,
            readerId=facility_reader,
            accessDateTime=time_string(visit_time),
            accessDirection="Entry",
            accessResult="Granted"
        )

        insert(
            "card_access_log",
            cardId=card_id,
            readerId=facility_reader,
            accessDateTime=time_string(visit_time + timedelta(minutes=45)),
            accessDirection="Exit",
            accessResult="Granted"
        )

    if random.random() < 0.05:

        insert(
            "card_access_log",
            cardId=card_id,
            readerId=reader_id,
            accessDateTime=time_string(check_out + timedelta(minutes=30)),
            accessDirection="Entry",
            accessResult="Denied",
            denialReason="Expired card"
        )


# Create employee key cards
for hotel_id in hotel_ids:

    for employee_id in hotel_employees[hotel_id]:

        card_id = insert(
            "key_card",
            cardNumber=f"EMPLOYEE-{employee_id:06d}",
            employeeId=employee_id,
            issuedDateTime="2026-04-01 00:00:00",
            expirationDateTime="2027-04-01 00:00:00"
        )

        for room_id in random.sample(hotel_rooms[hotel_id], 3):

            insert(
                "access_permission",
                cardId=card_id,
                readerId=room_readers[room_id],
                validFrom="2026-04-01 00:00:00",
                validUntil="2027-04-01 00:00:00"
            )

print("Key cards and access records created.")


# Create guest messages
messages = [
    "Your airport transportation has arrived.",
    "Your meeting schedule has been updated.",
    "A package is available at the front desk.",
    "Your restaurant reservation is confirmed.",
    "Please contact the concierge."
]

for record in random.sample(reservations, min(300, len(reservations))):

    received = record["check_in"] + timedelta(hours=1)
    delivered = random.random() < 0.9

    insert(
        "guest_message",
        recipientPersonId=record["guest_id"],
        recordedByEmployeeId=random.choice(
            hotel_employees[record["hotel_id"]]
        ),
        senderName="Front Desk",
        messageText=random.choice(messages),
        receivedDateTime=time_string(received),
        deliveredDateTime=(
            time_string(received + timedelta(minutes=15))
            if delivered else None
        ),
        messageStatus="Delivered" if delivered else "Pending"
    )


# Check the database for errors
errors = cursor.execute("PRAGMA foreign_key_check;").fetchall()
integrity = cursor.execute("PRAGMA integrity_check;").fetchone()[0]

if errors or integrity != "ok":
    connection.rollback()
    connection.close()
    raise RuntimeError(f"Database validation failed: {errors}, {integrity}")

connection.commit()


# Display the number of records in each table
tables = cursor.execute("""
    SELECT name
    FROM sqlite_master
    WHERE type = 'table'
    AND name NOT LIKE 'sqlite_%'
    ORDER BY name
""").fetchall()

total_records = 0

print("\nDatabase summary:")

for (table,) in tables:

    count = cursor.execute(
        f'SELECT COUNT(*) FROM "{table}"'
    ).fetchone()[0]

    total_records += count

    print(f"{table}: {count}")

print(f"\nTotal tables: {len(tables)}")
print(f"Total records: {total_records}")
print(f"Foreign key errors: {len(errors)}")
print(f"Database integrity: {integrity}")

connection.close()

print("\nData generation completed successfully!")

