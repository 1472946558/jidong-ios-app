CREATE TABLE IF NOT EXISTS membership_plans (
  plan_code VARCHAR(32) PRIMARY KEY,
  tier VARCHAR(16) NOT NULL,
  title VARCHAR(64) NOT NULL,
  description_text VARCHAR(255) NOT NULL,
  price DECIMAL(10,2) NOT NULL,
  currency VARCHAR(8) NOT NULL DEFAULT 'HKD',
  duration_days INT NOT NULL,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  sort_order INT NOT NULL DEFAULT 0,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS membership_orders (
  id CHAR(36) PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  plan_code VARCHAR(32) NOT NULL,
  tier VARCHAR(16) NOT NULL,
  amount DECIMAL(10,2) NOT NULL,
  currency VARCHAR(8) NOT NULL DEFAULT 'HKD',
  status VARCHAR(16) NOT NULL DEFAULT 'paid',
  source VARCHAR(32) NOT NULL DEFAULT 'ios_demo_iap',
  purchased_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  expires_at DATETIME(3) NULL,
  created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_membership_orders_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_membership_orders_plan FOREIGN KEY (plan_code) REFERENCES membership_plans(plan_code) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS user_memberships (
  user_id CHAR(36) PRIMARY KEY,
  tier VARCHAR(16) NOT NULL DEFAULT 'free',
  plan_code VARCHAR(32) NULL,
  status VARCHAR(16) NOT NULL DEFAULT 'inactive',
  started_at DATETIME(3) NULL,
  expires_at DATETIME(3) NULL,
  latest_order_id CHAR(36) NULL,
  updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  CONSTRAINT fk_user_memberships_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_user_memberships_plan FOREIGN KEY (plan_code) REFERENCES membership_plans(plan_code) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_membership_plans_active_sort
  ON membership_plans(is_active, sort_order);

CREATE INDEX idx_membership_orders_user_purchased
  ON membership_orders(user_id, purchased_at);

INSERT INTO membership_plans (
  plan_code, tier, title, description_text, price, currency, duration_days, is_active, sort_order
)
SELECT 'vip_monthly', 'monthly', '月 VIP', '解锁附近、推荐、无限私信、无限收一条、无限求助、分身', 28.00, 'HKD', 30, 1, 10
WHERE NOT EXISTS (
  SELECT 1 FROM membership_plans WHERE plan_code = 'vip_monthly'
);

INSERT INTO membership_plans (
  plan_code, tier, title, description_text, price, currency, duration_days, is_active, sort_order
)
SELECT 'vip_lifetime', 'lifetime', '终身 VIP', '解锁全部频道与分身能力，包含超级推荐', 148.00, 'HKD', 36500, 1, 20
WHERE NOT EXISTS (
  SELECT 1 FROM membership_plans WHERE plan_code = 'vip_lifetime'
);
