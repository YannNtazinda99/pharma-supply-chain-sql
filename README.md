# National Level Pharma Supply Chain — SQL Analytics System

**Built by Yann**

## Why I built this

With the opportunities experiences I had, I've seen what procurement chaos looks like up close, medicines
expiring in storages while other wards run out, orders being placed too late because no one
was tracking the consumption rates, big budgets wasted on overstock while critical drugs
are still missing and that's not a supply problem. That's a DATA problem.

This project is my answer to it.

I wanted to build something that actually mirrors a real national level supply chain not just
a toy dataset with made up numbers/ dummy data but a system with actual medicines, realistic
consumption patterns, supplier delays, and the kind of stock alerts that a
procurement officer at a district hospital actually needs to see on a Monday morning.

I'm a Data Enthusiat in training, My goal isn't just to query data but to build
systems that turn messy operational reality into decisions and this project sits at
the intersection of backend data engineering, SQL analytics, and domain knowledge
about a sector where getting it wrong can actually costs lives.

## What this project does

This is a self contained SQLite analytics system that models a pharmaceutical
supply chain across 5 hospitals, 8 medicines, and 5 international suppliers.

It includes:

- A normalised relational schema across 7 tables
- A Python data generator that builds 90 days of realistic dispensing history,
  purchase orders, delivery records, and live inventory snapshots
- 12 analytical SQL queries covering inventory health, demand forecasting,
  supplier performance, stockout risk, expiry tracking, and reorder recommendations
- Everything runs locally: no cloud, no paid tools, just Python and SQLite


## The business questions it answers

These are the questions a supply chain analyst or procurement manager actually asks:

- 1)  Which hospitals are about to run out of which medicines and how many days do
  they have left before stockout?
- 2) Which suppliers consistently deliver late and by how much?
- 3) Where is the money being wasted on overstock that risks expiry?
- 4) Which medicines should each hospital reorder this week, in what quantity, and
  how urgent is it?


## Tech stack

| Tool | What I used it for |
|------|--------------------|
| Python 3.14 | Data generation, database population |
| SQLite | Relational database engine |
| SQL (CTEs, window functions) | All analytics queries |
| pandas | Data manipulation in the generator |
| DB Browser for SQLite | Query execution and results exploration |


## How to run it yourself

**Requirements:** Python 3.x installed, DB Browser for SQLite (free)

**Step 1 — Clone or download the repo and open the folder in VS Code**

**Step 2 — Install the one dependency:**

pip install pandas

**Step 3 — Generate the database:**

python generate_data.py

This creates `pharma_supply.db` in the same folder with all tables populated.

**Step 4 — Open `pharma_supply.db` in DB Browser for SQLite**

File → Open Database → select `pharma_supply.db`

**Step 5 — Run queries**

Open the Execute SQL tab → paste any query from `queries.sql` → press F5 to run


## Schema — 7 tables

medicines         — drug name, category, unit, shelf life
suppliers         — supplier name, country, lead time, reliability score
hospitals         — facility name, city, country, type
inventory         — current stock + safety stock per hospital per medicine
orders            — purchase orders linking hospitals to suppliers
order_items       — line items per order (which medicine, how many)
dispensing_history — daily patient dispensing records


## Query reference

| ID | What it answers |
|----|-----------------|
| Q1 | Which medicines are below safety stock right now? |
| Q2 | Which hospitals have the most stock deficits? |
| Q3 | Where is money tied up in dangerous overstock? |
| Q4 | What are the top 10 most consumed medicines? |
| Q5 | How does consumption trend month by month? |
| Q6 | What is the average daily consumption per medicine? |
| Q7 | How late does each supplier deliver on average? |
| Q8 | What percentage of each supplier's orders arrive late? |
| Q9 | Which hospitals ran out of stock in the last 30 days? |
| Q10 | How many days of stock does each hospital have left? |
| Q11 | Which medicines are approaching their expiry date? |
| Q12 | What should each hospital reorder this week? |


## What I learned building this

Designing a schema that reflects real operational logic not just normalised tables
but relationships that mirror how procurement actually works, Being honest this took more thinking
than I actually expected. The most interesting query was Q10: calculating days of stock left
and flagging CRITICAL status requires combining live inventory, rolling consumption
averages, and supplier lead times in a single query. Getting the divide-by-zero
handling right and making the risk flag actually meaningful pushed me to think like
an analyst and not a developer.

This project is part of a larger body of work I'm building around pharma supply
chain data systems. The next step is connecting this analytics layer to a
forecasting API, predicting stockouts before they happen, not just reporting them
after.


## Part of a bigger vision

This project connects to **PharmaStock AI** — a forecasting backend I'm building
with FastAPI and Python that predicts medicine demand and flags reorder triggers
automatically. The SQL analytics system here is the foundation: understanding the
data before building models on top of it.

The End goal is a full stack that any district hospital or national procurement office
could implement open, interpretable, and built for markets like Rwanda where
the margin for error in healthcare supply chains is zero.

---

*Yann — Data Enthusiast in training*

---