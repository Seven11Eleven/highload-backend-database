\set c random_zipfian(1, 200, 1.1)
\set last random(1, :rows)
SELECT id,title,price_amount,brand_id,main_image FROM products
WHERE status='ACTIVE' AND category_id=:c AND id < :last ORDER BY id DESC LIMIT 20;
