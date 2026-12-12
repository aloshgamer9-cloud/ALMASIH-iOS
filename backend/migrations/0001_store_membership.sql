CREATE TABLE IF NOT EXISTS invite_codes (
  id TEXT PRIMARY KEY,
  code_hash TEXT NOT NULL UNIQUE,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  used_at INTEGER,
  revoked_at INTEGER
);

CREATE INDEX IF NOT EXISTS invite_codes_lookup
  ON invite_codes(code_hash, used_at, revoked_at, expires_at);

CREATE TABLE IF NOT EXISTS store_members (
  id TEXT PRIMARY KEY,
  token_hash TEXT NOT NULL UNIQUE,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  invite_id TEXT NOT NULL,
  revoked_at INTEGER,
  FOREIGN KEY(invite_id) REFERENCES invite_codes(id)
);

CREATE INDEX IF NOT EXISTS store_members_token
  ON store_members(token_hash, revoked_at, expires_at);
