-- v1b = SIS #1 design: equality columns first, then range/sort; covering (INCLUDE) + partial (ACTIVE only).
DROP INDEX IF EXISTS idx_naive_cat;
CREATE INDEX idx_cat_new         ON products (category_id, id DESC)
  INCLUDE (title, price_amount, brand_id, main_image) WHERE status = 'ACTIVE';
CREATE INDEX idx_cat_price       ON products (category_id, price_amount, id)
  INCLUDE (title, brand_id, main_image) WHERE status = 'ACTIVE';
CREATE INDEX idx_cat_brand_price ON products (category_id, brand_id, price_amount, id)
  INCLUDE (title, main_image) WHERE status = 'ACTIVE';
VACUUM (ANALYZE) products;   -- visibility map => Index Only Scan really skips the heap
