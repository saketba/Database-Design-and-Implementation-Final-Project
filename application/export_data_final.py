
import sqlite3
import csv
from pathlib import Path

db_file = Path("last_resort_final.db")
output_folder = Path("data_export_final")

if not db_file.exists():
    raise FileNotFoundError("last_resort_final.db not found")

output_folder.mkdir(exist_ok=True)

connection = sqlite3.connect(db_file)
connection.execute("PRAGMA query_only = ON")
cursor = connection.cursor()

# Get all database tables
cursor.execute("""
    SELECT name
    FROM sqlite_master
    WHERE type = 'table'
    AND name NOT LIKE 'sqlite_%'
    ORDER BY name
""")

tables = cursor.fetchall()

total_records = 0
total_tables = 0

# Export each table into a CSV file
for (table,) in tables:

    table_name = table.replace('"', '""')
    cursor.execute(f'SELECT * FROM "{table_name}"')

    columns = [column[0] for column in cursor.description]
    rows = cursor.fetchall()

    output_file = output_folder / f"{table}.csv"

    with open(output_file, "w", newline="", encoding="utf-8") as file:

        writer = csv.writer(file)
        writer.writerow(columns)
        writer.writerows(rows)

    total_records += len(rows)
    total_tables += 1

    print(f"{table}: {len(rows)} records exported")

connection.close()

print("\nData export summary")
print(f"Total tables exported: {total_tables}")
print(f"Total records exported: {total_records}")
print(f"Results folder: {output_folder.name}")
print("Data export completed successfully!")

