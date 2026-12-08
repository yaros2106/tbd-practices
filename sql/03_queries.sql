-- 1. Топ-10 категорий по выручке
SELECT p.category,
       count(*) AS items,
       round(sum(s.price), 2) AS revenue
FROM sales s
JOIN products p USING (product_id)
GROUP BY p.category
ORDER BY revenue DESC
LIMIT 10;

-- 2. Выручка и средний чек по месяцам
SELECT date_trunc('month', purchase_ts)::date AS month,
       count(DISTINCT order_id) AS orders,
       round(sum(price), 2) AS revenue,
       round(sum(price) / count(DISTINCT order_id), 2) AS avg_order
FROM sales
WHERE purchase_ts >= '2017-01-01' AND purchase_ts < '2018-09-01'
GROUP BY 1
ORDER BY 1;

-- 3. Сравнение 2017 и 2018 года за январь-август
SELECT extract(year FROM purchase_ts)::int AS year,
       count(DISTINCT order_id) AS orders,
       round(sum(price), 2) AS revenue,
       round(sum(price) / count(DISTINCT order_id), 2) AS avg_order
FROM sales
WHERE purchase_ts >= '2017-01-01' AND purchase_ts < '2018-09-01'
  AND extract(month FROM purchase_ts) <= 8
GROUP BY 1
ORDER BY 1;

-- 4. Выручка по штатам, топ-10
SELECT c.state,
       count(DISTINCT s.order_id) AS orders,
       count(DISTINCT s.customer_unique_id) AS customers,
       round(sum(s.price), 2) AS revenue
FROM sales s
JOIN customers c USING (customer_unique_id)
GROUP BY c.state
ORDER BY revenue DESC
LIMIT 10;

-- 5. Рост выручки к предыдущему месяцу
WITH m AS (
    SELECT date_trunc('month', purchase_ts)::date AS month,
           sum(price) AS revenue
    FROM sales
    WHERE purchase_ts >= '2017-01-01' AND purchase_ts < '2018-09-01'
    GROUP BY 1
)
SELECT month,
       round(revenue, 2) AS revenue,
       round(100 * (revenue - lag(revenue) OVER (ORDER BY month))
             / lag(revenue) OVER (ORDER BY month), 1) AS growth_pct
FROM m
ORDER BY month;

-- 6. Категории с большим числом продаж и низкой оценкой
SELECT p.category,
       count(*) AS items,
       round(avg(s.review_score), 2) AS avg_score,
       round(sum(s.price), 2) AS revenue
FROM sales s
JOIN products p USING (product_id)
WHERE s.review_score IS NOT NULL
GROUP BY p.category
HAVING count(*) > 1000 AND avg(s.review_score) < 4
ORDER BY avg_score;

-- 7. Сколько заказов делают клиенты
SELECT orders_cnt,
       count(*) AS customers
FROM (
    SELECT customer_unique_id,
           count(DISTINCT order_id) AS orders_cnt
    FROM sales
    GROUP BY 1
) t
GROUP BY orders_cnt
ORDER BY orders_cnt;
