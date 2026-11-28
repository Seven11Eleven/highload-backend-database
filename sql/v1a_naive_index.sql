-- v1a: the "obvious" index, one column. Kept to show WHY the composite covering design (v1b) is needed.
CREATE INDEX idx_naive_cat ON products (category_id);
