\set c random_zipfian(1, 200, 1.1)
\set p random(100, 60000)
\set i random(1, :rows)
SELECT id,title,price_amount,brand_id,main_image FROM products
WHERE status='ACTIVE' AND category_id=:c AND (price_amount,id) > (:p,:i) ORDER BY price_amount, id LIMIT 20;
