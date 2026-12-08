\copy raw_data FROM '/data/olist_orders_full.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',', ENCODING 'UTF8')

SELECT COUNT(*) AS rows_in_raw_data FROM raw_data;

\d raw_data
SELECT order_id, order_status, order_purchase_timestamp, price
FROM raw_data
ORDER BY order_purchase_timestamp
LIMIT 5;
