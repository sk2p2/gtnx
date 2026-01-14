-- @migration 001_init_schema_migrations
CREATE TABLE IF NOT EXISTS gtnx_schema_migrations (
  id VARCHAR(32) NOT NULL,
  name VARCHAR(128) NULL,
  applied_at DATETIME(3) NOT NULL,
  PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- @migration 002_audit_log
CREATE TABLE IF NOT EXISTS gtnx_audit_log (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  ts DATETIME(3) NOT NULL,
  level TINYINT NOT NULL,
  event VARCHAR(64) NOT NULL,
  resource VARCHAR(64) NOT NULL,
  actor JSON NOT NULL,
  target JSON NULL,
  meta JSON NOT NULL,
  PRIMARY KEY (id),
  INDEX idx_ts (ts),
  INDEX idx_event (event),
  INDEX idx_level (level),
  INDEX idx_resource (resource)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- @migration 003_characters_base
CREATE TABLE IF NOT EXISTS gtnx_characters (
  id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  identifier VARCHAR(64) NOT NULL, -- license/fivem/discord, lo definimos después
  firstname VARCHAR(32) NULL,
  lastname VARCHAR(32) NULL,
  dob DATE NULL,
  sex CHAR(1) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (id),
  INDEX idx_identifier (identifier)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;