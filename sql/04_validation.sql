-- One result set of (metric, value) used by src/validation.py to compare SQL with pandas and Power BI.
WITH
rev   AS (SELECT SUM(revenue) AS v FROM fact_sales),
ord   AS (SELECT COUNT(DISTINCT order_id) AS v FROM fact_sales),
pz    AS (SELECT SUM(quantity) AS v FROM fact_sales),
opd   AS (SELECT SUM(is_operating_day) AS v FROM dim_date),
daily AS (
    SELECT d.date_key, d.dow_number, d.is_holiday, COUNT(DISTINCT f.order_id) AS orders
    FROM dim_date d JOIN fact_sales f ON f.order_date = d.date_key
    GROUP BY d.date_key, d.dow_number, d.is_holiday
),
peak  AS (SELECT date_key, orders FROM daily ORDER BY orders DESC LIMIT 1),
wk    AS (SELECT dow_number, AVG(orders) AS avg_orders FROM daily GROUP BY dow_number),
hol   AS (SELECT AVG(orders) AS avg_orders, SUM(orders) AS orders, COUNT(*) AS n FROM daily WHERE is_holiday),
oth   AS (SELECT (SELECT v FROM ord) - hol.orders AS orders, (SELECT v FROM opd) - hol.n AS n FROM hol),
sz    AS (SELECT size, SUM(revenue) AS revenue FROM fact_sales GROUP BY size),
cat   AS (SELECT category, SUM(revenue) AS revenue FROM fact_sales GROUP BY category),
pizza AS (
    SELECT name, COUNT(DISTINCT order_id) AS orders, SUM(revenue) AS revenue, SUM(revenue) / SUM(quantity) AS price
    FROM fact_sales GROUP BY name
),
pq    AS (SELECT *, AVG(orders) OVER () AS ao, AVG(price) OVER () AS ap FROM pizza),
quad  AS (
    SELECT CASE WHEN orders >= ao AND price >= ap THEN 'Star' WHEN orders >= ao THEN 'Plowhorse'
                WHEN price >= ap THEN 'Puzzle' ELSE 'Dog' END AS q
    FROM pq
),
ranked AS (SELECT name, revenue, ROW_NUMBER() OVER (ORDER BY revenue DESC) AS rn FROM pizza),
slot_hours AS (SELECT order_date, hour, SUM(quantity) AS pizzas FROM fact_sales GROUP BY order_date, hour),
order_slot AS (SELECT order_date, hour, order_id, SUM(quantity) AS pizzas FROM fact_sales GROUP BY order_date, hour, order_id),
slot AS (
    SELECT order_date, hour,
           SUM((pizzas + 3) / 4) AS tables_own, (SUM(pizzas) + 3) / 4 AS tables_shared
    FROM order_slot GROUP BY order_date, hour
),
hm    AS (
    SELECT d.dow_number, f.hour, 1.0 * SUM(f.quantity) / COUNT(DISTINCT d.date_key) AS v
    FROM fact_sales f JOIN dim_date d ON d.date_key = f.order_date GROUP BY d.dow_number, f.hour
)
SELECT 'total_revenue' AS metric, v AS value FROM rev
UNION ALL SELECT 'total_orders', v FROM ord
UNION ALL SELECT 'total_pizzas', v FROM pz
UNION ALL SELECT 'line_items', COUNT(*) FROM fact_sales
UNION ALL SELECT 'aov', (SELECT v FROM rev) / (SELECT v FROM ord)
UNION ALL SELECT 'operating_days', v FROM opd
UNION ALL SELECT 'closed_days', 365 - v FROM opd
UNION ALL SELECT 'orders_per_open_day', 1.0 * (SELECT v FROM ord) / (SELECT v FROM opd)
UNION ALL SELECT 'peak_day_orders', MAX(orders) FROM daily
UNION ALL SELECT 'peak_day_mmdd', CAST(strftime('%m%d', date_key) AS INTEGER) FROM peak
UNION ALL SELECT 'avg_price_per_pizza', (SELECT v FROM rev) / (SELECT v FROM pz)
UNION ALL SELECT 'pizzas_per_order', 1.0 * (SELECT v FROM pz) / (SELECT v FROM ord)
UNION ALL SELECT 'xl_xxl_share_pct', 100.0 * SUM(revenue) / (SELECT v FROM rev) FROM sz WHERE size IN ('XL', 'XXL')
UNION ALL SELECT 'greek_xl_xxl_share_pct',
       100.0 * SUM(CASE WHEN size IN ('XL', 'XXL') THEN revenue END) / SUM(revenue)
       FROM fact_sales WHERE name = 'Greek'
UNION ALL SELECT 'share_' || lower(category), 100.0 * revenue / (SELECT v FROM rev) FROM cat
UNION ALL SELECT 'size_' || lower(size), 100.0 * revenue / (SELECT v FROM rev) FROM sz
UNION ALL SELECT 'quadrant_' || lower(q), COUNT(*) FROM quad GROUP BY q
UNION ALL SELECT 'top1_revenue', revenue FROM ranked WHERE rn = 1
UNION ALL SELECT 'top10_revenue', revenue FROM ranked WHERE rn = 10
UNION ALL SELECT 'top10_share_pct', 100.0 * SUM(revenue) / (SELECT v FROM rev) FROM ranked WHERE rn <= 10
UNION ALL SELECT 'brie_carre_revenue', revenue FROM pizza WHERE name = 'Brie Carre'
UNION ALL SELECT 'brie_carre_orders', orders FROM pizza WHERE name = 'Brie Carre'
UNION ALL SELECT 'holiday_avg_orders', avg_orders FROM hol
UNION ALL SELECT 'other_days_avg_orders', 1.0 * orders / n FROM oth
UNION ALL SELECT 'holiday_lift_pct', 100.0 * ((SELECT avg_orders FROM hol) / (SELECT 1.0 * orders / n FROM oth) - 1)
UNION ALL SELECT 'days_over_100', COUNT(*) FROM daily WHERE orders > 100
UNION ALL SELECT 'thanksgiving_vs_weekday_pct', 100.0 * (d.orders / w.avg_orders - 1)
       FROM daily d JOIN wk w USING (dow_number) WHERE d.date_key = '2015-11-26'
UNION ALL SELECT 'july4_vs_weekday_pct', 100.0 * (d.orders / w.avg_orders - 1)
       FROM daily d JOIN wk w USING (dow_number) WHERE d.date_key = '2015-07-04'
UNION ALL SELECT 'peak_hours_share_pct', 100.0 * SUM(CASE WHEN hour IN (12, 13, 17, 18) THEN quantity END) / SUM(quantity) FROM fact_sales
UNION ALL SELECT 'revenue_before_11am', SUM(revenue) FROM fact_sales WHERE hour < 11
UNION ALL SELECT 'revenue_from_10pm', SUM(revenue) FROM fact_sales WHERE hour >= 22
UNION ALL SELECT 'max_pizzas_single_hour', MAX(pizzas) FROM slot_hours
UNION ALL SELECT 'over_capacity_own_table', SUM(tables_own > 15) FROM slot
UNION ALL SELECT 'over_capacity_shared_tables', SUM(tables_shared > 15) FROM slot
UNION ALL SELECT 'orders_9am',  COUNT(DISTINCT order_id) FROM fact_sales WHERE hour = 9
UNION ALL SELECT 'orders_12pm', COUNT(DISTINCT order_id) FROM fact_sales WHERE hour = 12
UNION ALL SELECT 'orders_6pm',  COUNT(DISTINCT order_id) FROM fact_sales WHERE hour = 18
UNION ALL SELECT 'orders_11pm', COUNT(DISTINCT order_id) FROM fact_sales WHERE hour = 23
UNION ALL SELECT 'heat_mon_12', v FROM hm WHERE dow_number = 1 AND hour = 12
UNION ALL SELECT 'heat_fri_18', v FROM hm WHERE dow_number = 5 AND hour = 18
UNION ALL SELECT 'heat_sun_11', v FROM hm WHERE dow_number = 7 AND hour = 11;
