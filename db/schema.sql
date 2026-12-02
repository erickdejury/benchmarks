-- Run against database bench_template. Deterministic seed.
SELECT setseed(0.42);

CREATE TABLE users (
  id bigserial PRIMARY KEY,
  email text NOT NULL UNIQUE,
  name text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE stores (
  id bigserial PRIMARY KEY,
  name text NOT NULL,
  city text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE parts (
  id bigserial PRIMARY KEY,
  store_id bigint NOT NULL REFERENCES stores(id),
  name text NOT NULL,
  sku text NOT NULL,
  brand text NOT NULL,
  price_cents integer NOT NULL,
  currency char(3) NOT NULL,
  stock integer NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX parts_store_id_idx ON parts(store_id);
CREATE INDEX parts_brand_id_idx ON parts(brand, id DESC);

CREATE TABLE orders (
  id bigserial PRIMARY KEY,
  user_id bigint NOT NULL REFERENCES users(id),
  part_id bigint NOT NULL REFERENCES parts(id),
  quantity integer NOT NULL,
  total_cents integer NOT NULL,
  currency char(3) NOT NULL,
  status text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX orders_user_id_idx ON orders(user_id, id DESC);
CREATE INDEX orders_part_id_idx ON orders(part_id);

INSERT INTO users (email, name)
SELECT 'user' || g || '@bench.test', 'User ' || g FROM generate_series(1, 1000) g;

INSERT INTO stores (name, city)
SELECT 'Store ' || g, (ARRAY['Nairobi','Mombasa','Kisumu','Nakuru','Eldoret'])[1 + g % 5]
FROM generate_series(1, 1000) g;

INSERT INTO parts (store_id, name, sku, brand, price_cents, currency, stock)
SELECT 1 + (g % 1000),
       (ARRAY['Brake pad','Oil filter','Air filter','Spark plug','Shock absorber','Clutch kit','Radiator','Alternator','Starter motor','Wiper blade'])[1 + g % 10] || ' #' || g,
       'SKU-' || lpad(g::text, 7, '0'),
       'brand' || lpad((1 + g % 20)::text, 2, '0'),
       500 + floor(random() * 100000)::int,
       'KES',
       1000000
FROM generate_series(1, 100000) g;

INSERT INTO orders (user_id, part_id, quantity, total_cents, currency, status)
SELECT 1 + floor(random() * 1000)::int, p, q, q * 1000, 'KES', 'placed'
FROM (SELECT 1 + floor(random() * 100000)::int AS p, 1 + floor(random() * 5)::int AS q
      FROM generate_series(1, 200000)) s;

ANALYZE;
