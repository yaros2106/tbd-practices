#!/usr/bin/env python3
"""Собирает объединённый CSV из таблиц Olist."""
import csv
import sys
from collections import defaultdict
from pathlib import Path

SRC = Path(__file__).parent / "data" / "source"
OUT = Path(__file__).parent / "data" / "olist_orders_full.csv"

COLUMNS = [
    "order_id", "customer_id", "order_status",
    "order_purchase_timestamp", "order_approved_at",
    "order_delivered_carrier_date", "order_delivered_customer_date",
    "order_estimated_delivery_date",
    "customer_unique_id", "customer_zip_code_prefix", "customer_city", "customer_state",
    "order_item_id", "product_id", "seller_id", "shipping_limit_date",
    "price", "freight_value",
    "product_category_name", "product_category_name_english",
    "product_weight_g", "product_length_cm", "product_height_cm", "product_width_cm",
    "review_score", "review_count",
]

ITEM_FIELDS = ["order_item_id", "product_id", "seller_id", "shipping_limit_date",
               "price", "freight_value"]
PRODUCT_FIELDS = ["product_category_name", "product_weight_g", "product_length_cm",
                  "product_height_cm", "product_width_cm"]
CUSTOMER_FIELDS = ["customer_unique_id", "customer_zip_code_prefix",
                   "customer_city", "customer_state"]


def load(name, key=None):
    with open(SRC / name, encoding="utf-8-sig") as fh:
        rows = list(csv.DictReader(fh))
    if key is None:
        return rows
    return {r[key]: r for r in rows}


def main():
    orders = load("olist_orders_dataset.csv")
    items = load("olist_order_items_dataset.csv")
    products = load("olist_products_dataset.csv", "product_id")
    customers = load("olist_customers_dataset.csv", "customer_id")
    translation = {
        r["product_category_name"]: r["product_category_name_english"]
        for r in load("product_category_name_translation.csv")
    }

    reviews = defaultdict(list)
    for r in load("olist_order_reviews_dataset.csv"):
        reviews[r["order_id"]].append(r)
    best_review = {}
    for oid, rs in reviews.items():
        last = max(rs, key=lambda r: r["review_creation_date"])
        best_review[oid] = (last["review_score"], len(rs))

    items_by_order = defaultdict(list)
    for r in items:
        items_by_order[r["order_id"]].append(r)

    written = 0
    with open(OUT, "w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=COLUMNS)
        writer.writeheader()
        for o in orders:
            base = {c: o[c] for c in COLUMNS if c in o}
            cust = customers.get(o["customer_id"], {})
            base.update({c: cust.get(c, "") for c in CUSTOMER_FIELDS})
            score, cnt = best_review.get(o["order_id"], ("", "0"))
            base["review_score"] = score
            base["review_count"] = cnt

            order_items = items_by_order.get(o["order_id"]) or [{}]
            for it in order_items:
                row = dict(base)
                row.update({c: it.get(c, "") for c in ITEM_FIELDS})
                prod = products.get(it.get("product_id", ""), {})
                row.update({c: prod.get(c, "") for c in PRODUCT_FIELDS})
                row["product_category_name_english"] = translation.get(
                    prod.get("product_category_name", ""), "")
                writer.writerow(row)
                written += 1

    print(f"orders: {len(orders)}, items: {len(items)}, rows written: {written}")
    print(f"-> {OUT} ({OUT.stat().st_size / 1e6:.1f} MB)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
