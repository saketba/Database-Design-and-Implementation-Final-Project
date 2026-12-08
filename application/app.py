from flask import Flask, render_template
from pathlib import Path
import sqlite3
import os

app = Flask(__name__)

DATABASE = Path("last_resort_final.db")
QUERY_FILE = Path("queries_final.sql")

OPERATIONS_QUERIES = [1, 9, 8, 4, 7, 5, 19, 14, 15, 16, 18]
GUESTS_QUERIES = [6, 2, 3, 10, 17, 12, 13, 11, 20]

CHARTS = {
    1: ("hotel", "total_revenue"),
    9: ("hotel", "occupancy_percentage"),
    4: ("hotel", "average_daily_rate"),
    6: ("status", "percentage"),
    2: ("booking_month", "total_reservations"),
    10: ("service_category", "total_revenue"),
    13: ("payment_method", "number_of_payments")
}

MONEY_COLUMNS = [
    "total_revenue", "monthly_revenue", "average_daily_rate", "lowest_rate",
    "highest_rate", "total_charges", "total_payments", "outstanding_balance",
    "average_bill", "net_amount", "total_deposits", "total_discount_value",
    "calculated_meeting_charges", "affiliated_stay_revenue"
]

NOTES = {
    1: "Los Angeles earned the most revenue and Chicago the least, a gap of about 21%.",
    9: "Occupancy was low everywhere, around 20% for the chain. Miami was the busiest at 22.4%.",
    8: "Chain-wide revenue peaked in June and was lowest in September. "
       "Manhattan's best month was July.",
    4: "Manhattan is the most expensive hotel at about $291 a night; Chicago is the cheapest at about $223.",
    7: "Guests stay about three nights on average. Miami guests stay slightly longer.",
    5: "Rooms 101-103 in wing A top the list because the lowest-numbered free room is assigned first.",
    19: "Cleaning takes about 75 minutes on average at every hotel, with jobs ranging from 30 to 120 minutes.",
    14: "Chicago's Wing B Conference Room is the busiest meeting space, "
        "booked for 20 slots and about 79% full on average.",
    15: "Each event gets one complimentary slot. "
        "Across 99 events, hotels gave up $24,900 in meeting-room charges.",
    16: "Miami has 5 of the 8 most-visited facilities, "
        "but the single busiest is the Los Angeles gym.",
    18: "All 156 denied swipes came from expired cards. No other reason appears.",
    6: "About 85% of reservations are completed, 12.5% are cancelled and under 3% are no-shows.",
    2: "Most bookings are made in March through May, ahead of the busy summer months.",
    3: "Aisha Patel has the most completed stays (8). Most repeat guests have stayed at three or four of the hotels.",
    10: "Room charges bring in about 83% of all revenue. Dining is a distant second at about 4%.",
    17: "Demand is spread evenly: every add-on service has between about 740 and 810 orders.",
    12: "Organizations spend more per account ($1,068 vs. $962), "
        "but individual guests make up 94% of accounts.",
    13: "Credit cards are used for about 69% of payments and are the only method used for deposits.",
    11: "These 25 accounts owe about $23,000 in total. The largest single balance is $1,446.50.",
    20: "Corporate Conference 34 in Miami brought in the most room revenue from attendees: "
        "$8,830 from 6 reservations."
}


def get_db_connection():
    conn = sqlite3.connect(DATABASE)
    conn.row_factory = sqlite3.Row
    return conn


def load_queries():
    text = QUERY_FILE.read_text(encoding="utf-8")
    queries = {}
    number = 0

    for sql in text.split(";"):
        sql = sql.strip()
        if not sql:
            continue

        number += 1
        question = f"Query {number}"

        for line in sql.splitlines():
            if line.startswith("-- QUERY"):
                question = line.split(":", 1)[1].strip()

        queries[number] = {"question": question, "sql": sql}

    return queries


def format_value(column, value):
    if value is None:
        return ""
    if column in MONEY_COLUMNS:
        return f"${value:,.2f}"
    if "percentage" in column or "capacity_used" in column:
        return f"{value}%"
    if isinstance(value, float):
        return f"{value:,.2f}"
    return str(value)


def get_results(query_numbers):
    queries = load_queries()
    conn = get_db_connection()
    results = []

    for number in query_numbers:
        query = queries[number]
        cursor = conn.execute(query["sql"])
        columns = [column[0] for column in cursor.description]
        rows = cursor.fetchall()

        result = {
            "number": number,
            "question": query["question"],
            "note": NOTES.get(number, ""),
            "headers": [column.replace("_", " ").title() for column in columns],
            "rows": [[format_value(column, row[column]) for column in columns] for row in rows],
            "chart": None
        }

        if number in CHARTS and rows:
            label_column, value_column = CHARTS[number]

            # Percentages are drawn out of 100, everything else against the largest value
            if "percentage" in value_column:
                largest = 100
            else:
                largest = max(row[value_column] for row in rows)

            result["chart"] = [
                {
                    "label": row[label_column],
                    "value": format_value(value_column, row[value_column]),
                    "width": row[value_column] / largest * 100
                }
                for row in rows
            ]

        results.append(result)

    conn.close()
    return results


@app.route("/")
def operations():
    if not DATABASE.exists():
        return render_template("error.html"), 500

    return render_template(
        "dashboard.html",
        title="Operations",
        intro="Revenue, occupancy, room and meeting-space use, cleaning and key-card access "
              "across the four hotels.",
        results=get_results(OPERATIONS_QUERIES)
    )


@app.route("/guests")
def guests():
    if not DATABASE.exists():
        return render_template("error.html"), 500

    return render_template(
        "dashboard.html",
        title="Guests & Billing",
        intro="Who books, what they spend money on, how they pay and which accounts still owe money.",
        results=get_results(GUESTS_QUERIES)
    )


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 8080))
    app.run(host="0.0.0.0", port=port)
