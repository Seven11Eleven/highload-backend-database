\set id random(1, :rows)
UPDATE products SET description = repeat(md5(random()::text), 12), version = version + 1, updated_at = now()
WHERE id = :id AND status = 'ACTIVE';
