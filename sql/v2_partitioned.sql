-- v2: same data + same 3 indexes, HASH-partitioned by category_id (16 partitions) in schema "part".
-- PK must contain the partition key => (id, category_id): a lookup by id ALONE has to probe every partition.
DROP SCHEMA IF EXISTS part CASCADE; CREATE SCHEMA part;
CREATE TABLE part.products (LIKE public.products INCLUDING DEFAULTS) PARTITION BY HASH (category_id);
SELECT format('CREATE TABLE part.products_%s PARTITION OF part.products FOR VALUES WITH (MODULUS 16, REMAINDER %s)', r, r) FROM generate_series(0,15) r \gexec
ALTER TABLE part.products ADD PRIMARY KEY (id, category_id);
INSERT INTO part.products SELECT * FROM public.products;
CREATE INDEX idx_cat_new         ON part.products (category_id, id DESC)
  INCLUDE (title, price_amount, brand_id, main_image) WHERE status = 'ACTIVE';
CREATE INDEX idx_cat_price       ON part.products (category_id, price_amount, id)
  INCLUDE (title, brand_id, main_image) WHERE status = 'ACTIVE';
CREATE INDEX idx_cat_brand_price ON part.products (category_id, brand_id, price_amount, id)
  INCLUDE (title, main_image) WHERE status = 'ACTIVE';
VACUUM (ANALYZE) part.products;
