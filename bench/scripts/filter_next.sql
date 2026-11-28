\set c random_zipfian(1, 200, 1.1)
\set b random_zipfian(1, 500, 1.1)
\set pmin random(100, 20000)
\set pmax :pmin + random(5000, 100000)
\set p random(:pmin, :pmax)
\set i random(1, :rows)
SELECT id,title,price_amount,brand_id,main_image FROM products
WHERE status='ACTIVE' AND category_id=:c AND brand_id=:b AND price_amount BETWEEN :pmin AND :pmax
  AND (price_amount,id) > (:p,:i) ORDER BY price_amount, id LIMIT 20;
