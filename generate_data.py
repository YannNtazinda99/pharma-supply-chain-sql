import sqlite3
import random
import os
from datetime import date, timedelta

random.seed(42)

DB_FILE = "pharma_supply.db"
HISTORY_DAYS = 90
TODAY = date(2025, 3, 31)
START_DATE = TODAY - timedelta(days=HISTORY_DAYS - 1)

MEDICINES = [
    ("Paracetamol",   "Analgesic",       "tablet",  730),
    ("Amoxicillin",   "Antibiotic",      "capsule", 365),
    ("Metformin",     "Antidiabetic",    "tablet",  730),
    ("Salbutamol",    "Bronchodilator",  "inhaler", 540),
    ("Ibuprofen",     "Analgesic/NSAID", "tablet",  730),
    ("Ciprofloxacin", "Antibiotic",      "tablet",  365),
    ("ORS Sachet",    "Rehydration",     "sachet",  730),
    ("Omeprazole",    "Antacid/PPI",     "capsule", 540),
]

SUPPLIERS = [
    ("MediCore Ltd",         "Germany",      7,  0.95),
    ("PharmaBridge Inc",     "India",        14, 0.82),
    ("GlobalRx Supplies",    "USA",          10, 0.90),
    ("AfriMed Distributors", "South Africa", 21, 0.72),
    ("EuroPharma AG",        "Switzerland",  5,  0.98),
]

HOSPITALS = [
    ("Central District Hospital", "Nairobi", "Kenya",       "public"),
    ("St. Mary's Medical Centre", "Accra",   "Ghana",       "private"),
    ("City General Hospital",     "Karachi", "Pakistan",    "public"),
    ("Northern Clinic",           "Bogota",  "Colombia",    "clinic"),
    ("Riverside Health Facility", "Manila",  "Philippines", "district hospital"),
]

DAILY_MEAN = {
    "Paracetamol":   55,
    "Amoxicillin":   20,
    "Metformin":     25,
    "Salbutamol":     5,
    "Ibuprofen":     30,
    "Ciprofloxacin": 12,
    "ORS Sachet":    40,
    "Omeprazole":    18,
}

SAFETY_STOCK = {
    "Paracetamol":   120,
    "Amoxicillin":    50,
    "Metformin":      60,
    "Salbutamol":     20,
    "Ibuprofen":      70,
    "Ciprofloxacin":  40,
    "ORS Sachet":     90,
    "Omeprazole":     45,
}

def daterange(start, end):
    d = start
    while d <= end:
        yield d
        d += timedelta(days=1)

def main():
    print("==================================================")
    print("Pharma Supply Chain - Data Generator")
    print("==================================================")

    if os.path.exists(DB_FILE):
        os.remove(DB_FILE)
        print("Deleted old " + DB_FILE)

    conn = sqlite3.connect(DB_FILE)
    conn.execute("PRAGMA foreign_keys = ON;")

    with open("schema.sql", "r") as f:
        conn.executescript(f.read())
    conn.commit()
    print("Tables created from schema.sql")

    med_rows = []
    for i, (name, cat, unit, exp) in enumerate(MEDICINES, 1):
        med_rows.append((i, name, cat, unit, exp))
    conn.executemany(
        "INSERT INTO medicines(id,name,category,unit,expiry_days) VALUES(?,?,?,?,?)",
        med_rows
    )
    med_id = {name: i for i, name, *_ in med_rows}
    print("  " + str(len(med_rows)) + " medicines inserted")

    sup_rows = []
    for i, (name, country, lead, rel) in enumerate(SUPPLIERS, 1):
        sup_rows.append((i, name, country, lead, rel))
    conn.executemany(
        "INSERT INTO suppliers(id,name,country,lead_time_days,reliability_score) VALUES(?,?,?,?,?)",
        sup_rows
    )
    sup_meta = [(r[0], r[3]) for r in sup_rows]
    print("  " + str(len(sup_rows)) + " suppliers inserted")

    hosp_rows = []
    for i, (name, city, country, htype) in enumerate(HOSPITALS, 1):
        hosp_rows.append((i, name, city, country, htype))
    conn.executemany(
        "INSERT INTO hospitals(id,name,city,country,type) VALUES(?,?,?,?,?)",
        hosp_rows
    )
    hosp_ids = [r[0] for r in hosp_rows]
    print("  " + str(len(hosp_rows)) + " hospitals inserted")

    inv_rows = []
    inv_id = 1
    for h in hosp_ids:
        for med_name, m in med_id.items():
            safety = SAFETY_STOCK[med_name]
            roll = random.random()
            if roll < 0.10:
                stock = random.randint(0, max(1, safety // 4))
            elif roll < 0.25:
                stock = random.randint(safety // 4, safety - 1)
            elif roll < 0.45:
                stock = random.randint(safety * 2 + 1, safety * 4)
            else:
                stock = random.randint(safety, safety * 2)
            inv_rows.append((inv_id, h, m, stock, safety))
            inv_id += 1
    conn.executemany(
        "INSERT INTO inventory(id,hospital_id,medicine_id,current_stock,safety_stock) VALUES(?,?,?,?,?)",
        inv_rows
    )
    print("  " + str(len(inv_rows)) + " inventory rows inserted")

    disp_rows = []
    disp_id = 1
    for h in hosp_ids:
        h_mult = round(random.uniform(0.80, 1.20), 4)
        for med_name, m in med_id.items():
            mean = DAILY_MEAN[med_name] * h_mult
            for day in daterange(START_DATE, TODAY):
                units = max(0, int(random.gauss(mean, mean * 0.20)))
                disp_rows.append((disp_id, h, m, day.isoformat(), units))
                disp_id += 1
    conn.executemany(
        "INSERT INTO dispensing_history(id,hospital_id,medicine_id,date,units_dispensed) VALUES(?,?,?,?,?)",
        disp_rows
    )
    print("  " + str(len(disp_rows)) + " dispensing rows inserted")

    ord_rows = []
    item_rows = []
    ord_id = 1
    oi_id = 1
    all_med_ids = list(med_id.values())

    for h in hosp_ids:
        order_date = START_DATE
        while order_date <= TODAY:
            sup_id, lead = random.choice(sup_meta)
            exp_del = order_date + timedelta(days=lead)
            roll = random.random()
            if roll < 0.05:
                act_del, status = None, "placed"
            elif roll < 0.35:
                act_del = (exp_del + timedelta(days=random.randint(1, 10))).isoformat()
                status = "delivered"
            else:
                act_del = exp_del.isoformat()
                status = "delivered"
            if act_del and random.random() < 0.05:
                status = "partial"

            ord_rows.append((
                ord_id, h, sup_id,
                order_date.isoformat(),
                exp_del.isoformat(),
                act_del, status
            ))

            meds_in_order = random.sample(all_med_ids, k=random.randint(3, 6))
            for m in meds_in_order:
                item_rows.append((oi_id, ord_id, m, random.randint(100, 600)))
                oi_id += 1

            ord_id += 1
            order_date += timedelta(days=random.randint(20, 40))

    conn.executemany(
        "INSERT INTO orders(id,hospital_id,supplier_id,order_date,expected_delivery,actual_delivery,status) VALUES(?,?,?,?,?,?,?)",
        ord_rows
    )
    conn.executemany(
        "INSERT INTO order_items(id,order_id,medicine_id,quantity) VALUES(?,?,?,?)",
        item_rows
    )
    print("  " + str(len(ord_rows)) + " orders inserted")
    print("  " + str(len(item_rows)) + " order_items inserted")

    conn.commit()
    conn.close()

    print("==================================================")
    print("SUCCESS: " + DB_FILE + " created!")
    print("  Hospitals : " + str(len(hosp_ids)))
    print("  Medicines : " + str(len(med_id)))
    print("  Suppliers : " + str(len(sup_rows)))
    print("  Disp rows : " + str(len(disp_rows)))
    print("==================================================")

if __name__ == "__main__":
    main()