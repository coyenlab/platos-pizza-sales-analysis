-- Analysis queries. Each block starts with "-- name: <id>" and is run by src/run_sql.py.
-- Window functions: SUM() OVER, LAG, RANK, DENSE_RANK, AVG() OVER with a moving frame, cumulative share.

-- name: monthly_revenue_running
-- Revenue by month, running total, month-over-month change, and revenue per OPEN day.
WITH m AS (
    SELECT d.month_number,
           d.month_short,
           SUM(f.revenue)                  AS revenue,
           COUNT(DISTINCT f.order_id)      AS orders,
           (SELECT SUM(is_operating_day) FROM dim_date x WHERE x.month_number = d.month_number) AS open_days
    FROM fact_sales f
    JOIN dim_date d ON d.date_key = f.order_date
    GROUP BY d.month_number, d.month_short
)
SELECT month_short,
       ROUND(revenue, 2)                                                AS revenue,
       ROUND(SUM(revenue) OVER (ORDER BY month_number), 2)              AS running_revenue,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month_number))
                   / LAG(revenue) OVER (ORDER BY month_number), 1)      AS mom_pct,
       open_days,
       ROUND(revenue / open_days, 0)                                    AS revenue_per_open_day,
       ROUND(1.0 * orders / open_days, 1)                               AS orders_per_open_day
FROM m
ORDER BY month_number;

-- name: pizza_rank_in_category
-- Rank within category and overall; share of the category's revenue.
WITH p AS (
    SELECT name, category, SUM(revenue) AS revenue, SUM(quantity) AS pizzas
    FROM fact_sales GROUP BY name, category
)
SELECT category,
       name,
       ROUND(revenue, 0)                                                         AS revenue,
       RANK()       OVER (PARTITION BY category ORDER BY revenue DESC)           AS rank_in_category,
       DENSE_RANK() OVER (ORDER BY revenue DESC)                                 AS rank_overall,
       ROUND(100.0 * revenue / SUM(revenue) OVER (PARTITION BY category), 1)     AS pct_of_category
FROM p
ORDER BY rank_overall;

-- name: pareto_pizzas
-- Cumulative share of revenue by pizza (Pareto).
WITH p AS (
    SELECT name, SUM(revenue) AS revenue FROM fact_sales GROUP BY name
)
SELECT ROW_NUMBER() OVER (ORDER BY revenue DESC)                               AS n,
       name,
       ROUND(revenue, 0)                                                       AS revenue,
       ROUND(100.0 * SUM(revenue) OVER (ORDER BY revenue DESC
                                        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
                   / SUM(revenue) OVER (), 1)                                  AS cumulative_pct
FROM p
ORDER BY revenue DESC;

-- name: menu_quadrant
-- Popularity (distinct orders) vs average unit price, against the menu averages.
WITH p AS (
    SELECT name,
           COUNT(DISTINCT order_id)      AS orders,
           SUM(revenue) / SUM(quantity)  AS avg_unit_price,
           SUM(revenue)                  AS revenue
    FROM fact_sales GROUP BY name
),
b AS (
    SELECT *, AVG(orders) OVER () AS avg_orders, AVG(avg_unit_price) OVER () AS avg_price FROM p
)
SELECT name, orders, ROUND(avg_unit_price, 2) AS avg_unit_price, ROUND(revenue, 0) AS revenue,
       CASE WHEN orders >= avg_orders AND avg_unit_price >= avg_price THEN 'Star'
            WHEN orders >= avg_orders                                 THEN 'Plowhorse'
            WHEN avg_unit_price >= avg_price                          THEN 'Puzzle'
            ELSE 'Dog' END AS quadrant
FROM b
ORDER BY quadrant, revenue DESC;

-- name: daily_orders_moving_avg
-- Daily orders with a 7-open-day moving average and week-over-week change (same weekday).
WITH daily AS (
    SELECT d.date_key, d.day_name, d.dow_number, d.holiday_name,
           COUNT(DISTINCT f.order_id) AS orders
    FROM dim_date d
    JOIN fact_sales f ON f.order_date = d.date_key
    GROUP BY d.date_key, d.day_name, d.dow_number, d.holiday_name
)
SELECT date_key, day_name, holiday_name, orders,
       ROUND(AVG(orders) OVER (ORDER BY date_key ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 1) AS moving_avg_7,
       orders - LAG(orders) OVER (PARTITION BY dow_number ORDER BY date_key)                   AS change_vs_same_weekday_last_week
FROM daily
ORDER BY date_key;

-- name: weekday_hour_heatmap
-- Average pizzas per ACTIVE hour (hours with at least one sale), weekday x hour.
SELECT d.day_name, f.hour,
       ROUND(1.0 * SUM(f.quantity) / COUNT(DISTINCT d.date_key), 2) AS avg_pizzas_per_active_hour
FROM fact_sales f
JOIN dim_date d ON d.date_key = f.order_date
WHERE f.hour BETWEEN 11 AND 22
GROUP BY d.dow_number, d.day_name, f.hour
ORDER BY d.dow_number, f.hour;

-- name: holiday_lift
-- Each holiday against the average open day of the same weekday.
WITH daily AS (
    SELECT d.date_key, d.dow_number, d.is_holiday, d.holiday_name,
           COUNT(DISTINCT f.order_id) AS orders, SUM(f.revenue) AS revenue
    FROM dim_date d JOIN fact_sales f ON f.order_date = d.date_key
    GROUP BY d.date_key, d.dow_number, d.is_holiday, d.holiday_name
),
wk AS (SELECT dow_number, AVG(orders) AS avg_orders FROM daily GROUP BY dow_number)
SELECT daily.holiday_name, daily.date_key, daily.orders, ROUND(daily.revenue, 0) AS revenue,
       ROUND(wk.avg_orders, 2)                         AS weekday_avg_orders,
       ROUND(100.0 * (daily.orders / wk.avg_orders - 1), 0) AS vs_weekday_avg_pct
FROM daily JOIN wk USING (dow_number)
WHERE daily.is_holiday
ORDER BY daily.date_key;

-- name: over_capacity_hours
-- Scenario: 1 pizza = 1 diner, 4 seats per table, 15 tables.
WITH params AS (SELECT 4 AS seats, 15 AS tables_available),
order_slot AS (
    SELECT order_date, hour, order_id, SUM(quantity) AS pizzas
    FROM fact_sales GROUP BY order_date, hour, order_id
),
slot AS (
    SELECT order_date, hour,
           SUM((pizzas + seats - 1) / seats)         AS tables_own,     -- ceil(pizzas / seats) per order
           (SUM(pizzas) + seats - 1) / seats         AS tables_shared   -- ceil(total pizzas / seats)
    FROM order_slot, params
    GROUP BY order_date, hour
)
SELECT SUM(tables_own    > tables_available) AS over_capacity_own_table,
       SUM(tables_shared > tables_available) AS over_capacity_shared_tables
FROM slot, params;

-- name: over_capacity_by_hour
WITH params AS (SELECT 4 AS seats, 15 AS tables_available),
order_slot AS (
    SELECT order_date, hour, order_id, SUM(quantity) AS pizzas
    FROM fact_sales GROUP BY order_date, hour, order_id
),
slot AS (
    SELECT order_date, hour, SUM((pizzas + seats - 1) / seats) AS tables_own
    FROM order_slot, params GROUP BY order_date, hour
)
SELECT hour, COUNT(*) AS over_capacity_hours
FROM slot, params WHERE tables_own > tables_available
GROUP BY hour ORDER BY hour;

-- name: busiest_days
SELECT order_date, COUNT(DISTINCT order_id) AS orders,
       RANK() OVER (ORDER BY COUNT(DISTINCT order_id) DESC) AS rnk
FROM fact_sales
GROUP BY order_date
ORDER BY orders DESC
LIMIT 6;
