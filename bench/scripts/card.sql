\set id random(1, :rows)
SELECT id,sku,title,description,brand_id,category_id,price_amount,currency,status,main_image,attributes,images,version,updated_at
FROM products WHERE id = :id AND status = 'ACTIVE';
