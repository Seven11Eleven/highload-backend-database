\set id random(1, :rows)
UPDATE products SET price_amount = price_amount + 1, version = version + 1, updated_at = now()
WHERE id = :id AND status = 'ACTIVE';
