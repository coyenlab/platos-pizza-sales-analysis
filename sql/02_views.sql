-- Star-schema views that mirror the Power BI model:
-- fact_sales (order lines) + dim_date + dim_hour + dim_pizza.

CREATE VIEW dim_date AS
WITH RECURSIVE cal (d) AS (
    SELECT '2015-01-01'
    UNION ALL
    SELECT date(d, '+1 day') FROM cal WHERE d < '2015-12-31'
),
base AS (
    SELECT d,
           CAST(strftime('%m', d) AS INTEGER) AS month_number,
           CASE WHEN strftime('%w', d) = '0' THEN 7
                ELSE CAST(strftime('%w', d) AS INTEGER) END AS dow_number
    FROM cal
)
SELECT b.d                                                   AS date_key,
       CAST(strftime('%Y', b.d) AS INTEGER)                  AS year,
       b.month_number,
       substr('JanFebMarAprMayJunJulAugSepOctNovDec', (b.month_number - 1) * 3 + 1, 3) AS month_short,
       b.dow_number,
       substr('MonTueWedThuFriSatSun', (b.dow_number - 1) * 3 + 1, 3) AS day_name,
       CASE WHEN b.dow_number >= 6 THEN 'Weekend' ELSE 'Weekday' END  AS day_type,
       COALESCE(h.holiday_name, 'Regular Day')               AS holiday_name,
       h.holiday_type                                        AS holiday_type,
       h.date IS NOT NULL                                    AS is_holiday,
       EXISTS (SELECT 1 FROM orders o WHERE o.date = b.d)    AS is_operating_day
FROM base b
LEFT JOIN holidays h ON h.date = b.d;

CREATE VIEW dim_hour AS
WITH RECURSIVE h (hour) AS (
    SELECT 0 UNION ALL SELECT hour + 1 FROM h WHERE hour < 23
)
SELECT hour,
       printf('%d %s', CASE WHEN hour % 12 = 0 THEN 12 ELSE hour % 12 END,
                       CASE WHEN hour < 12 THEN 'AM' ELSE 'PM' END) AS hour_label,
       CASE WHEN hour < 11 THEN 'Before 11 AM'
            WHEN hour < 14 THEN 'Lunch'
            WHEN hour < 17 THEN 'Afternoon'
            WHEN hour < 21 THEN 'Dinner'
            ELSE 'Late night' END AS daypart
FROM h;

CREATE VIEW dim_pizza AS
SELECT p.pizza_id,
       p.pizza_type_id,
       t.name AS full_name,
       -- Same rule as the Power Query step: drop "The " and " Pizza"
       trim(replace(replace(t.name, 'The ', ''), ' Pizza', '')) AS name,
       t.category,
       t.ingredients,
       p.size,
       CASE p.size WHEN 'S' THEN 1 WHEN 'M' THEN 2 WHEN 'L' THEN 3
                   WHEN 'XL' THEN 4 WHEN 'XXL' THEN 5 END AS size_order,
       p.price
FROM pizzas p
JOIN pizza_types t ON t.pizza_type_id = p.pizza_type_id;

CREATE VIEW fact_sales AS
SELECT od.order_details_id,
       od.order_id,
       o.date                                          AS order_date,
       o.time                                          AS order_time,
       CAST(substr(o.time, 1, 2) AS INTEGER)           AS hour,
       dp.pizza_id,
       dp.pizza_type_id,
       dp.name,
       dp.category,
       dp.size,
       dp.price,
       od.quantity,
       od.quantity * dp.price                          AS revenue
FROM order_details od
JOIN orders    o  ON o.order_id  = od.order_id
JOIN dim_pizza dp ON dp.pizza_id = od.pizza_id;
