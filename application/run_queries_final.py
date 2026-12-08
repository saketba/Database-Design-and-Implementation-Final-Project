
import sqlite3
import csv
from pathlib import Path

db_file = Path("last_resort_final.db")
query_file = Path("queries_final.sql")
output_folder = Path("queries_results_final")

if not db_file.exists():
    raise FileNotFoundError("last_resort_final.db not found")

if not query_file.exists():
    raise FileNotFoundError("queries_final.sql not found")

output_folder.mkdir(exist_ok=True)

# Connect to the database
connection = sqlite3.connect(db_file)
connection.execute("PRAGMA foreign_keys = ON")
connection.execute("PRAGMA query_only = ON")
cursor = connection.cursor()

# Read the SQL queries
with open(query_file, "r", encoding="utf-8") as file:
    sql = file.read()

queries = [
    query.strip()
    for query in sql.split(";")
    if query.strip()
]

successful = 0
failed = 0

# Execute each query and save its results
for number, query in enumerate(queries, start=1):

    print(f"\nQuery {number}")

    for line in query.splitlines():
        if line.strip().startswith("-- QUERY"):
            print(line.strip()[3:])
            break

    output_file = output_folder / f"query_{number}.csv"

    try:
        cursor.execute(query)

        columns = [
            column[0] for column in cursor.description
        ]

        rows = cursor.fetchall()

        print(" | ".join(columns))

        for row in rows[:10]:
            print(" | ".join(
                str(value) if value is not None else ""
                for value in row
            ))

        if len(rows) > 10:
            print(f"Showing 10 of {len(rows)} rows")

        with open(
            output_file, "w", newline="", encoding="utf-8"
        ) as file:

            writer = csv.writer(file)
            writer.writerow(columns)
            writer.writerows(rows)

        print(f"Total rows: {len(rows)}")
        print(f"Saved to {output_file.name}")

        successful += 1

    except sqlite3.Error as error:
        print(f"Query {number} failed: {error}")

        if output_file.exists():
            output_file.unlink()

        failed += 1

connection.close()

# Display the final results
print("\nQuery execution summary")
print(f"Total queries: {len(queries)}")
print(f"Successful queries: {successful}")
print(f"Failed queries: {failed}")
print(f"Results folder: {output_folder.name}")

if failed == 0:
    print("All queries executed successfully!")
else:
    print("Some queries need to be corrected.")

