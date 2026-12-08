DROP TABLE IF EXISTS sales, products, customers CASCADE;

CREATE TABLE customers (
    customer_unique_id text PRIMARY KEY,
    zip_code_prefix    char(5) NOT NULL,
    city               text    NOT NULL,
    state              char(2) NOT NULL,
    CONSTRAINT customers_zip_check   CHECK (zip_code_prefix ~ '^[0-9]{5}$'),
    CONSTRAINT customers_state_check CHECK (state ~ '^[A-Z]{2}$')
);

INSERT INTO customers (customer_unique_id, zip_code_prefix, city, state)
SELECT DISTINCT ON (trim(customer_unique_id))
       trim(customer_unique_id),
       lpad(trim(customer_zip_code_prefix), 5, '0'),
       initcap(trim(customer_city)),
       upper(trim(customer_state))
FROM raw_data
WHERE nullif(trim(customer_unique_id), '') IS NOT NULL
  AND nullif(trim(customer_zip_code_prefix), '') IS NOT NULL
  AND nullif(trim(customer_city), '') IS NOT NULL
  AND nullif(trim(customer_state), '') IS NOT NULL
ORDER BY trim(customer_unique_id);

CREATE TABLE products (
    product_id text PRIMARY KEY,
    category   text NOT NULL,
    weight_g   int,
    length_cm  int,
    height_cm  int,
    width_cm   int,
    CONSTRAINT products_weight_check CHECK (weight_g IS NULL OR weight_g > 0)
);

INSERT INTO products (product_id, category, weight_g,
                      length_cm, height_cm, width_cm)
SELECT DISTINCT ON (trim(product_id))
       trim(product_id),
       coalesce(nullif(trim(product_category_name_english), ''), 'unknown'),
       nullif(nullif(trim(product_weight_g), '')::int, 0),
       nullif(trim(product_length_cm), '')::int,
       nullif(trim(product_height_cm), '')::int,
       nullif(trim(product_width_cm), '')::int
FROM raw_data
WHERE nullif(trim(product_id), '') IS NOT NULL
ORDER BY trim(product_id);

CREATE TABLE sales (
    order_id           text          NOT NULL,
    order_item_id      int           NOT NULL,
    purchase_ts        timestamp     NOT NULL,
    status             text          NOT NULL,
    customer_unique_id text          NOT NULL REFERENCES customers (customer_unique_id),
    product_id         text          NOT NULL REFERENCES products (product_id),
    seller_id          text          NOT NULL,
    price              numeric(10,2) NOT NULL,
    freight            numeric(10,2) NOT NULL DEFAULT 0,
    review_score       int,
    CONSTRAINT sales_pkey PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT sales_price_check CHECK (price >= 0),
    CONSTRAINT sales_score_check CHECK (review_score BETWEEN 1 AND 5)
);

INSERT INTO sales (order_id, order_item_id, purchase_ts, status,
                   customer_unique_id, product_id, seller_id,
                   price, freight, review_score)
SELECT trim(order_id),
       trim(order_item_id)::int,
       trim(order_purchase_timestamp)::timestamp,
       trim(order_status),
       trim(customer_unique_id),
       trim(product_id),
       trim(seller_id),
       trim(price)::numeric(10,2),
       coalesce(nullif(trim(freight_value), '')::numeric(10,2), 0),
       nullif(trim(review_score), '')::int
FROM raw_data
WHERE nullif(trim(order_id), '') IS NOT NULL
  AND nullif(trim(order_item_id), '') IS NOT NULL
  AND nullif(trim(product_id), '') IS NOT NULL
  AND nullif(trim(price), '') IS NOT NULL
  AND nullif(trim(customer_unique_id), '') IS NOT NULL
  AND nullif(trim(order_purchase_timestamp), '') IS NOT NULL
ORDER BY trim(order_id), trim(order_item_id)::int;

SELECT 'raw_data' AS table_name, count(*) AS rows FROM raw_data
UNION ALL SELECT 'customers', count(*) FROM customers
UNION ALL SELECT 'products',  count(*) FROM products
UNION ALL SELECT 'sales',     count(*) FROM sales;

SELECT
    (SELECT count(*) FROM sales
      WHERE customer_unique_id IS NULL OR product_id IS NULL
         OR price IS NULL OR purchase_ts IS NULL)       AS nulls_in_sales,
    (SELECT count(*) - count(DISTINCT (order_id, order_item_id)) FROM sales)
                                                        AS duplicates_in_sales,
    (SELECT count(*) FROM customers
      WHERE city IS NULL OR state IS NULL)              AS nulls_in_customers,
    (SELECT count(*) FROM products
      WHERE category IS NULL)                           AS nulls_in_products;
