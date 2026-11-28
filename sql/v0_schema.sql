-- v0 BASELINE: only what the schema cannot live without (PK, unique sku, FKs). No secondary indexes.
DROP TABLE IF EXISTS products, categories, brands CASCADE;
CREATE TABLE brands     (id bigint PRIMARY KEY, name text NOT NULL UNIQUE);
CREATE TABLE categories (id bigint PRIMARY KEY, parent_id bigint REFERENCES categories, name text, slug text UNIQUE);
CREATE TABLE products (
  id bigint PRIMARY KEY,
  sku text NOT NULL UNIQUE,
  title text NOT NULL,
  description text,
  brand_id bigint NOT NULL REFERENCES brands(id),
  category_id bigint NOT NULL REFERENCES categories(id),
  price_amount bigint NOT NULL,
  currency char(3) NOT NULL,
  status text NOT NULL,
  main_image text,
  attributes jsonb,
  images jsonb,
  version int NOT NULL DEFAULT 1,
  updated_at timestamptz NOT NULL
);
