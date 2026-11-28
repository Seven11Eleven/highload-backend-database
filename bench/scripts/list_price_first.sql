\set c random_zipfian(1, 200, 1.1)
SELECT id,title,price_amount,brand_id,main_image FROM products
WHERE status='ACTIVE' AND category_id=:c ORDER BY price_amount, id LIMIT 20;
