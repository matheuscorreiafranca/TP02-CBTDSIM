CREATE TABLE IF NOT EXISTS products (
  id INTEGER PRIMARY KEY CHECK (id > 0),
  name VARCHAR(60) NOT NULL UNIQUE CHECK (length(trim(name)) > 0),
  price NUMERIC(10,2) NOT NULL CHECK (price >= 0),
  stock INTEGER NOT NULL CHECK (stock >= 0)
);
