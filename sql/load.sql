-- 1 M products, 200 categories (skewed: a few hot ones), 500 brands, 95% ACTIVE. Row ~0.9 KB (see REPORT §9).
INSERT INTO brands SELECT i, 'brand-'||i FROM generate_series(1,500) i;
INSERT INTO categories SELECT i, NULL, 'cat-'||i, 'cat-'||i FROM generate_series(1,200) i;
SELECT setseed(0.42);
INSERT INTO products
SELECT i, 'SKU-'||i, 'Product '||md5(i::text),
       repeat(md5((i*7)::text), 12),
       1 + floor(500*power(random(),1.5))::int,
       1 + floor(200*power(random(),2))::int,
       100 + floor(power(random(),3)*200000)::bigint,
       'KZT',
       CASE WHEN random() < 0.95 THEN 'ACTIVE' ELSE 'ARCHIVED' END,
       'https://cdn.example.com/img/'||i||'/main.jpg',
       jsonb_build_object('color', (ARRAY['red','green','blue','black','white'])[1+(i%5)], 'weight_g', i%5000, 'warranty_m', 12+(i%3)*12),
       jsonb_build_array('https://cdn.example.com/img/'||i||'/1.jpg','https://cdn.example.com/img/'||i||'/2.jpg','https://cdn.example.com/img/'||i||'/3.jpg','https://cdn.example.com/img/'||i||'/4.jpg','https://cdn.example.com/img/'||i||'/5.jpg'),
       1,
       now() - random()*interval '365 days'
FROM generate_series(1,:rows) i;
