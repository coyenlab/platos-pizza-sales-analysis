# Plato's Pizza 2015: Sales Analysis

A year of sales from one pizza store, analyzed three ways: a **Power BI** dashboard, **SQL** queries, and **Python** notebooks.

**Skills:** Power Query, data modeling, DAX, SQL (window functions, views), Python (pandas, SciPy, scikit-learn)

| Overview | Menu |
|---|---|
| ![Overview](docs/figures/page1_overview.PNG) | ![Menu](docs/figures/page2_menu.PNG) |
| **Holidays** | **Operations** |
| ![Holidays](docs/figures/page3_holidays.PNG) | ![Operations](docs/figures/page4_operations.PNG) |

## The data

- 21,350 orders, 49,574 pizzas, $817,860 in revenue
- 358 open days in 2015, 32 pizzas in up to 5 sizes
- Source: [Maven Analytics, Pizza Place Sales](https://mavenanalytics.io/data-playground/pizza-place-sales)

The data appear to be synthetic, so the results show the method rather than real customer behavior.

## What I found

1. **The holiday boost is really two days.** The dashboard shows holidays 10.5% busier than other days, but almost all of that comes from Thanksgiving (+81%) and Independence Day (+73%). The other ten holidays are normal days.
2. **Sales are steady.** In every month, the store averages $2.2K to $2.4K in revenue per open day.
3. **A few hours drive the business.** Lunch and early dinner (12, 1, 5 and 6 PM) bring in 48% of pizzas. Friday is the busiest day.
4. **Large is the top size.** Large pizzas bring in 46% of revenue.
5. **The top 10 pizzas earn 45% of revenue.** The four categories are close to even (24% to 27% each).
6. **The day of the week is the only useful pattern.** It explains about a third of the variation in daily orders. Ingredients and pizza combinations show no pattern.

## Recommendations

1. **Staff for two daily peaks.** Lunch (12 to 1 PM) and early dinner (5 to 6 PM) bring in 48% of pizzas, and Friday is the busiest day (71 orders per open day against 51 on Sunday). Schedule staff and dough prep around these hours rather than evenly across the day.
2. **Move lunch crowds to shared tables or takeout before adding seats.** If every order needs its own table, the 15 tables run out in 26 hours of the year, 22 of them at lunch. If parties share tables, that drops to 1 hour.
3. **Open at 11 AM.** The store took 9 orders before 11 AM in the whole year ($387 in revenue). Late evening is worth keeping: orders from 10 PM brought in $23.9K.
4. **Plan for Thanksgiving and Independence Day only.** These two holidays were 81% and 73% busier than a normal day of the same weekday. The other ten holidays were ordinary days, so holiday promotions in general are unlikely to pay off.
5. **Review the 10 weakest pizzas, starting with the cheapest.** Ten pizzas have below-average orders and price, such as Green Garden and Spinach Supreme. Check their costs first: the data has no cost figures, so price stands in for profit.

These are based on one store and one year of data that appear to be synthetic, so treat them as a way of reading the data rather than tested advice.

## How it was built

- **Power BI:** a 4-page report built on a star schema. Daily averages count open days only.
- **SQL:** the same model in SQLite, plus analysis queries such as running totals, rankings and moving averages.
- **Python:** four notebooks that test the holiday effect, forecast demand, and look at ingredients and pizza pairs.
- **Checks:** 49 figures shown on the dashboard give the same result when recalculated in SQL and Python ([validation table](docs/validation_table.md)).

The notebooks are published with their outputs; the helper scripts that generate them are not included.

## Limitations

- One store and one year, so seasonal and holiday patterns cannot be confirmed.
- There is no cost data, so profit cannot be measured.

## Folders

```
data/        source CSV files
sql/         SQL scripts
notebooks/   Python notebooks (with outputs)
model/       DAX measures
powerbi/     Power BI file (.pbix)
docs/        charts, dashboard PDF, validation table
```

---

**Author:** *coyenlab*
