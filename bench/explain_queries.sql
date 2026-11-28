\echo '##### Q1 card by PK'
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF, TIMING ON) SELECT id,sku,title,description,brand_id,category_id,price_amount,currency,status,main_image,attributes,images,version,updated_at FROM products WHERE id = 424242 AND status='ACTIVE';
\echo '##### Q2 list category, sort new, first page (category 3)'
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF, TIMING ON) SELECT id,title,price_amount,brand_id,main_image FROM products WHERE status='ACTIVE' AND category_id=3 ORDER BY id DESC LIMIT 20;
\echo '##### Q3 list category, sort price, keyset next page'
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF, TIMING ON) SELECT id,title,price_amount,brand_id,main_image FROM products WHERE status='ACTIVE' AND category_id=3 AND (price_amount,id) > (30000,500000) ORDER BY price_amount, id LIMIT 20;
\echo '##### Q4 filter brand + price range, keyset next page'
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF, TIMING ON) SELECT id,title,price_amount,brand_id,main_image FROM products WHERE status='ACTIVE' AND category_id=3 AND brand_id=20 AND price_amount BETWEEN 1000 AND 80000 AND (price_amount,id) > (20000,500000) ORDER BY price_amount, id LIMIT 20;
\echo '##### Q5 deep page with OFFSET 400 (what cursor replaces)'
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF, TIMING ON) SELECT id,title,price_amount,brand_id,main_image FROM products WHERE status='ACTIVE' AND category_id=3 ORDER BY price_amount, id LIMIT 20 OFFSET 400;
