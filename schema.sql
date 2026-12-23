CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY, phone TEXT NOT NULL UNIQUE, password_hash TEXT NOT NULL,
  role TEXT NOT NULL CHECK(role IN ('admin','order_manager','technician','pickup','delivery','customer')),
  active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL DEFAULT (datetime('now')));
CREATE TABLE IF NOT EXISTS customers(id INTEGER PRIMARY KEY, user_id INTEGER UNIQUE REFERENCES users(id),
  name TEXT NOT NULL, phone TEXT NOT NULL UNIQUE, address TEXT);
CREATE TABLE IF NOT EXISTS devices(id INTEGER PRIMARY KEY, customer_id INTEGER NOT NULL REFERENCES customers(id),
  brand TEXT NOT NULL, model TEXT NOT NULL, color TEXT, imei TEXT);
CREATE TABLE IF NOT EXISTS technicians(id INTEGER PRIMARY KEY, user_id INTEGER NOT NULL UNIQUE REFERENCES users(id),
  name TEXT NOT NULL);
-- price خالی یعنی «نیازمند عیب‌یابی»
CREATE TABLE IF NOT EXISTS services(id INTEGER PRIMARY KEY, title TEXT NOT NULL UNIQUE, description TEXT, image TEXT,
  price INTEGER CHECK(price >= 0));
CREATE TABLE IF NOT EXISTS orders(id INTEGER PRIMARY KEY, code TEXT NOT NULL UNIQUE,
  device_id INTEGER NOT NULL REFERENCES devices(id), service_id INTEGER REFERENCES services(id),
  technician_id INTEGER REFERENCES technicians(id), problem TEXT NOT NULL, note TEXT,
  status INTEGER NOT NULL DEFAULT 1 CHECK(status BETWEEN 1 AND 10),
  receive_method TEXT NOT NULL CHECK(receive_method IN ('in_person','home')),
  pay_method TEXT NOT NULL CHECK(pay_method IN ('online','on_delivery')),
  created_at TEXT NOT NULL DEFAULT (datetime('now')));
CREATE TABLE IF NOT EXISTS order_files(id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL REFERENCES orders(id), path TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS order_history(id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL REFERENCES orders(id),
  status INTEGER NOT NULL, user_id INTEGER REFERENCES users(id), at TEXT NOT NULL DEFAULT (datetime('now')));
CREATE TABLE IF NOT EXISTS repairs(id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL UNIQUE REFERENCES orders(id),
  diagnosis TEXT NOT NULL, diag_fee INTEGER NOT NULL DEFAULT 0 CHECK(diag_fee >= 0),
  part_price INTEGER NOT NULL DEFAULT 0 CHECK(part_price >= 0), wage INTEGER NOT NULL DEFAULT 0 CHECK(wage >= 0),
  show_part_price INTEGER NOT NULL DEFAULT 0, risk TEXT, approved INTEGER CHECK(approved IN (0,1)));
CREATE TABLE IF NOT EXISTS parts(id INTEGER PRIMARY KEY, name TEXT NOT NULL,
  buy_price INTEGER NOT NULL CHECK(buy_price >= 0), stock INTEGER NOT NULL DEFAULT 0 CHECK(stock >= 0));
CREATE TABLE IF NOT EXISTS repair_parts(repair_id INTEGER NOT NULL REFERENCES repairs(id),
  part_id INTEGER NOT NULL REFERENCES parts(id), qty INTEGER NOT NULL CHECK(qty > 0), PRIMARY KEY(repair_id, part_id));
CREATE TABLE IF NOT EXISTS payments(id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL REFERENCES orders(id),
  amount INTEGER NOT NULL CHECK(amount > 0), method TEXT NOT NULL CHECK(method IN ('online','cash','pos','card_transfer')),
  status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','verified','failed')),
  gateway_ref TEXT UNIQUE, at TEXT NOT NULL DEFAULT (datetime('now')));
CREATE TABLE IF NOT EXISTS invoices(id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL UNIQUE REFERENCES orders(id),
  total INTEGER NOT NULL CHECK(total >= 0), issued_at TEXT NOT NULL DEFAULT (datetime('now')));
CREATE TABLE IF NOT EXISTS deliveries(id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL REFERENCES orders(id),
  kind TEXT NOT NULL CHECK(kind IN ('pickup','return')), address TEXT, scheduled_at TEXT,
  user_id INTEGER REFERENCES users(id), condition_note TEXT, accessories TEXT, powered_on INTEGER, done_at TEXT,
  UNIQUE(order_id, kind));
CREATE TABLE IF NOT EXISTS warranties(id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL UNIQUE REFERENCES orders(id),
  terms TEXT NOT NULL, starts_on TEXT NOT NULL, ends_on TEXT NOT NULL CHECK(ends_on >= starts_on));
CREATE TABLE IF NOT EXISTS audit_logs(id INTEGER PRIMARY KEY, user_id INTEGER REFERENCES users(id),
  action TEXT NOT NULL, detail TEXT, at TEXT NOT NULL DEFAULT (datetime('now')));
CREATE TABLE IF NOT EXISTS settings(key TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS counters(year INTEGER PRIMARY KEY, last INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS messages(id INTEGER PRIMARY KEY, name TEXT NOT NULL, phone TEXT NOT NULL, body TEXT NOT NULL, at TEXT NOT NULL DEFAULT (datetime('now')));
CREATE TABLE IF NOT EXISTS sessions(token TEXT PRIMARY KEY, user_id INTEGER NOT NULL REFERENCES users(id), csrf TEXT NOT NULL, expires INTEGER NOT NULL);
