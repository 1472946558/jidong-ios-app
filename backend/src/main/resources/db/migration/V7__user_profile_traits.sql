ALTER TABLE users
  ADD COLUMN age TINYINT UNSIGNED NULL AFTER city,
  ADD COLUMN gender VARCHAR(16) NOT NULL DEFAULT '保密' AFTER age,
  ADD COLUMN profile_tags VARCHAR(255) NOT NULL DEFAULT '' AFTER tagline;

UPDATE users
SET age = COALESCE(age, 25),
    gender = CASE
      WHEN gender IS NULL OR gender = '' THEN '保密'
      ELSE gender
    END,
    profile_tags = CASE
      WHEN profile_tags IS NULL OR profile_tags = '' THEN '慢热,认真聊天'
      ELSE profile_tags
    END;
