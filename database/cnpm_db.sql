-- Use/ tạo database
DROP DATABASE IF EXISTS cnpm_db;
create database cnpm_db
CHARACTER SET = utf8mb4
COLLATE = utf8mb4_unicode_ci;
USE cnpm_db;

-- Bật event scheduler (yêu cầu quyền)
SET GLOBAL event_scheduler = ON;

-- -----------------------------------------------------
-- 1) Core users
-- -----------------------------------------------------
CREATE TABLE users (
  id CHAR(36) NOT NULL PRIMARY KEY,
  username VARCHAR(100) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  email VARCHAR(255) NOT NULL UNIQUE,
  role ENUM('student','tutor','thirdparty') NOT NULL DEFAULT 'student',
  status ENUM('active','inactive','suspended') NOT NULL DEFAULT 'active',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- helper: default UUID on insert (client can supply UUID). If you want DB default:
DELIMITER $$
CREATE TRIGGER trg_users_set_uuid BEFORE INSERT ON users
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 2) user_profiles (kèm availability để thỏa rule "Available")
-- -----------------------------------------------------
CREATE TABLE user_profiles (
  id CHAR(36) NOT NULL PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  name VARCHAR(255),
  hcmut_id VARCHAR(100),
  birthday DATE,
  gender ENUM('male','female','other'),
  location VARCHAR(255),
  phone VARCHAR(50),
  faculty VARCHAR(255),
  class VARCHAR(100),
  gpa DECIMAL(3,2),
  avatar_url VARCHAR(500),
  bio TEXT,
  availability ENUM('available','unavailable') NOT NULL DEFAULT 'available',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_userprofiles_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_user_profiles_set_uuid BEFORE INSERT ON user_profiles
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 3) user_tags
-- -----------------------------------------------------
CREATE TABLE user_tags (
  id CHAR(36) NOT NULL PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  tag_name VARCHAR(100) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_usertags_user FOREIGN KEY (user_id) REFERENCES user_profiles(user_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_user_tags_set_uuid BEFORE INSERT ON user_tags
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 4) matches
-- -----------------------------------------------------
CREATE TABLE matches (
  id CHAR(36) NOT NULL PRIMARY KEY,
  student_id CHAR(36) NOT NULL,
  tutor_id CHAR(36) NOT NULL,
  subject VARCHAR(255),
  status ENUM('active','completed','cancelled') NOT NULL DEFAULT 'active',
  matched_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  cancelled_at TIMESTAMP NULL,
  cancellation_reason TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_matches_student FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE RESTRICT,
  CONSTRAINT fk_matches_tutor FOREIGN KEY (tutor_id) REFERENCES users(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_matches_set_uuid BEFORE INSERT ON matches
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 5) matching_requests
-- -----------------------------------------------------
CREATE TABLE matching_requests (
  id CHAR(36) NOT NULL PRIMARY KEY,
  student_id CHAR(36) NOT NULL,
  tutor_id CHAR(36) NOT NULL,
  subject VARCHAR(255),
  message TEXT,
  status ENUM('pending','approved','rejected','expired') NOT NULL DEFAULT 'pending',
  rejection_reason TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  expires_at TIMESTAMP NOT NULL DEFAULT (CURRENT_TIMESTAMP + INTERVAL 7 DAY),
  CONSTRAINT fk_req_student FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE RESTRICT,
  CONSTRAINT fk_req_tutor FOREIGN KEY (tutor_id) REFERENCES users(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_matching_requests_set_uuid BEFORE INSERT ON matching_requests
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- Enforce: Student can only request tutor with availability = 'available'
DELIMITER $$
CREATE TRIGGER trg_matching_requests_check_tutor_availability
BEFORE INSERT ON matching_requests
FOR EACH ROW
BEGIN
  DECLARE t_avail ENUM('available','unavailable');
  SELECT availability INTO t_avail FROM user_profiles WHERE user_id = NEW.tutor_id LIMIT 1;
  IF t_avail IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tutor profile not found';
  END IF;
  IF t_avail <> 'available' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tutor not available for matching requests';
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 6) sessions
-- Use start_at and end_at DATETIME for simple enforcement.
-- -----------------------------------------------------
CREATE TABLE sessions (
  id CHAR(36) NOT NULL PRIMARY KEY,
  match_id CHAR(36) NOT NULL,
  tutor_id CHAR(36) NOT NULL,
  student_id CHAR(36) NOT NULL,
  subject VARCHAR(255),
  start_at DATETIME NOT NULL,
  end_at DATETIME NOT NULL,
  duration_minutes INT GENERATED ALWAYS AS (TIMESTAMPDIFF(MINUTE, start_at, end_at)) VIRTUAL,
  mode ENUM('online','offline') NOT NULL DEFAULT 'online',
  location VARCHAR(500),
  meeting_link VARCHAR(1000),
  status ENUM('booked','completed','cancelled') NOT NULL DEFAULT 'booked',
  rating TINYINT UNSIGNED NULL, -- 1..5
  rating_by_user_id CHAR(36) NULL,
  rating_at TIMESTAMP NULL,
  feedback TEXT,
  attended BOOLEAN NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_sessions_match FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE RESTRICT,
  CONSTRAINT fk_sessions_tutor FOREIGN KEY (tutor_id) REFERENCES users(id) ON DELETE RESTRICT,
  CONSTRAINT fk_sessions_student FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE RESTRICT,
  CONSTRAINT chk_sessions_rating_range CHECK (rating IS NULL OR (rating BETWEEN 1 AND 5)),
  CONSTRAINT chk_session_duration CHECK (duration_minutes BETWEEN 30 AND 240)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_sessions_set_uuid BEFORE INSERT ON sessions
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
  -- Basic sanity: end_at > start_at
  IF NEW.end_at <= NEW.start_at THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'end_at must be after start_at';
  END IF;
END$$
DELIMITER ;

-- Prevent cancelling session within 2 hours of start
DELIMITER $$
CREATE TRIGGER trg_sessions_prevent_cancel BEFORE UPDATE ON sessions
FOR EACH ROW
BEGIN
  IF NEW.status = 'cancelled' AND OLD.status <> 'cancelled' THEN
    IF (NEW.start_at <= (NOW() + INTERVAL 2 HOUR)) THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Cannot cancel session within 2 hours of start_time (penalty)';
    END IF;
  END IF;
END$$
DELIMITER ;

-- Rating rules:
-- - Only student (session.student_id) can set rating (we check rating_by_user_id)
-- - Only allowed when session.status = 'completed'
-- - Rating cannot be edited once set
DELIMITER $$
CREATE TRIGGER trg_sessions_rating_rules BEFORE UPDATE ON sessions
FOR EACH ROW
BEGIN
  -- If rating being set (was NULL -> now not NULL)
  IF OLD.rating IS NULL AND NEW.rating IS NOT NULL THEN
    -- session must be completed
    IF NEW.status <> 'completed' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Can only rate after session is completed';
    END IF;
    -- check rating_by_user_id is student_id
    IF NEW.rating_by_user_id IS NULL OR NEW.rating_by_user_id <> OLD.student_id THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only the student who attended may rate the session';
    END IF;
    -- rating value range already checked by CHECK constraint
  END IF;

  -- Prevent editing rating (once set cannot change)
  IF OLD.rating IS NOT NULL AND NEW.rating <> OLD.rating THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Rating cannot be edited once submitted';
  END IF;
END$$
DELIMITER ;

-- After inserting/updating a rating, update tutor_ratings aggregate
DELIMITER $$
CREATE TRIGGER trg_sessions_update_tutor_ratings AFTER UPDATE ON sessions
FOR EACH ROW
BEGIN
  -- If a new rating was inserted
  IF OLD.rating IS NULL AND NEW.rating IS NOT NULL THEN
    -- Recalculate aggregate for tutor
    INSERT INTO tutor_ratings (id, tutor_id, average_rating, total_reviews, updated_at)
    VALUES ((SELECT UUID()), NEW.tutor_id, NEW.rating, 1, NOW())
    ON DUPLICATE KEY UPDATE
      total_reviews = total_reviews + 1,
      average_rating = ( (average_rating * (total_reviews) ) + NEW.rating ) / (total_reviews + 1),
      updated_at = NOW();
    -- Note: formula above relies on previous total_reviews; ON DUPLICATE KEY semantics in MySQL require careful ordering:
    -- To avoid off-by-one, do a more robust recompute:
    UPDATE tutor_ratings tr
    JOIN (
      SELECT tutor_id, AVG(rating) AS avg_r, COUNT(*) AS cnt
      FROM sessions WHERE rating IS NOT NULL AND tutor_id = NEW.tutor_id
      GROUP BY tutor_id
    ) s ON s.tutor_id = tr.tutor_id
    SET tr.average_rating = s.avg_r, tr.total_reviews = s.cnt, tr.updated_at = NOW()
    WHERE tr.tutor_id = NEW.tutor_id;
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 7) student_wishlist
-- -----------------------------------------------------
CREATE TABLE student_wishlist (
  id CHAR(36) NOT NULL PRIMARY KEY,
  student_id CHAR(36) NOT NULL,
  tutor_id CHAR(36) NOT NULL,
  added_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_wishlist_student FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_wishlist_tutor FOREIGN KEY (tutor_id) REFERENCES users(id) ON DELETE CASCADE,
  UNIQUE KEY uniq_student_tutor (student_id, tutor_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_wishlist_set_uuid BEFORE INSERT ON student_wishlist
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 8) tutor_ratings (aggregate)
-- -----------------------------------------------------
CREATE TABLE tutor_ratings (
  id CHAR(36) NOT NULL PRIMARY KEY,
  tutor_id CHAR(36) NOT NULL UNIQUE,
  average_rating DECIMAL(3,2) NOT NULL DEFAULT 0.00,
  total_reviews INT NOT NULL DEFAULT 0,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_tutor_ratings_tutor FOREIGN KEY (tutor_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_tutor_ratings_set_uuid BEFORE INSERT ON tutor_ratings
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 9) learning_resource_categories
-- -----------------------------------------------------
CREATE TABLE learning_resource_categories (
  id CHAR(36) NOT NULL PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  description TEXT,
  icon VARCHAR(255),
  visible_to_roles JSON NULL, -- e.g. ["student","tutor","thirdparty"]
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_lr_categories_set_uuid BEFORE INSERT ON learning_resource_categories
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 10) learning_resource_files
-- -----------------------------------------------------
CREATE TABLE learning_resource_files (
  id CHAR(36) NOT NULL PRIMARY KEY,
  category_id CHAR(36) NOT NULL,
  name VARCHAR(500) NOT NULL,
  description TEXT,
  file_url VARCHAR(1000) NOT NULL,
  file_type ENUM('pdf','doc','docx','ppt','pptx','xls','xlsx','zip') NOT NULL,
  file_size BIGINT UNSIGNED NOT NULL, -- bytes
  uploaded_by_user_id CHAR(36) NOT NULL,
  download_count BIGINT UNSIGNED NOT NULL DEFAULT 0,
  uploaded_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_lrf_category FOREIGN KEY (category_id) REFERENCES learning_resource_categories(id) ON DELETE RESTRICT,
  CONSTRAINT fk_lrf_uploader FOREIGN KEY (uploaded_by_user_id) REFERENCES users(id) ON DELETE RESTRICT,
  CONSTRAINT chk_file_size CHECK (file_size <= 52428800) -- 50MB
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_lr_files_set_uuid BEFORE INSERT ON learning_resource_files
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- Enforce only thirdparty can upload/edit/delete files
DELIMITER $$
CREATE TRIGGER trg_lr_files_uploader_is_thirdparty BEFORE INSERT ON learning_resource_files
FOR EACH ROW
BEGIN
  DECLARE uploader_role ENUM('student','tutor','thirdparty');
  SELECT role INTO uploader_role FROM users WHERE id = NEW.uploaded_by_user_id LIMIT 1;
  IF uploader_role IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Uploader user not found';
  END IF;
  IF uploader_role <> 'thirdparty' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only thirdparty users may upload learning resources';
  END IF;
END$$
DELIMITER ;

-- To also prevent non-thirdparty updates/deletes, create triggers for UPDATE and DELETE:
DELIMITER $$
CREATE TRIGGER trg_lr_files_update_check BEFORE UPDATE ON learning_resource_files
FOR EACH ROW
BEGIN
  DECLARE uploader_role ENUM('student','tutor','thirdparty');
  SELECT role INTO uploader_role FROM users WHERE id = OLD.uploaded_by_user_id LIMIT 1;
  IF uploader_role <> 'thirdparty' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only thirdparty can modify learning resource files';
  END IF;
END$$
DELIMITER ;

-- Delete check
DELIMITER $$
CREATE TRIGGER trg_lr_files_delete_check BEFORE DELETE ON learning_resource_files
FOR EACH ROW
BEGIN
  DECLARE uploader_role ENUM('student','tutor','thirdparty');
  SELECT role INTO uploader_role FROM users WHERE id = OLD.uploaded_by_user_id LIMIT 1;
  IF uploader_role <> 'thirdparty' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only thirdparty can delete learning resource files';
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 11) notifications
-- -----------------------------------------------------
CREATE TABLE notifications (
  id CHAR(36) NOT NULL PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  type VARCHAR(100) NOT NULL,
  title VARCHAR(255),
  message TEXT,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  related_entity_type ENUM('session','match','request','other') DEFAULT 'other',
  related_entity_id CHAR(36) NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_notifications_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_notifications_set_uuid BEFORE INSERT ON notifications
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 12) password_reset_tokens
-- -----------------------------------------------------
CREATE TABLE password_reset_tokens (
  id CHAR(36) NOT NULL PRIMARY KEY,
  user_id CHAR(36) NOT NULL,
  token VARCHAR(255) NOT NULL,
  expires_at TIMESTAMP NOT NULL,
  used BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_prt_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_prt_set_uuid BEFORE INSERT ON password_reset_tokens
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 13) student_performance
-- -----------------------------------------------------
CREATE TABLE student_performance (
  id CHAR(36) NOT NULL PRIMARY KEY,
  student_id CHAR(36) NOT NULL,
  subject VARCHAR(255),
  semester VARCHAR(50),
  sessions_completed INT DEFAULT 0,
  average_score DECIMAL(5,2) DEFAULT 0.00,
  progress_percentage DECIMAL(5,2) DEFAULT 0.00,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_sp_student FOREIGN KEY (student_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_sp_set_uuid BEFORE INSERT ON student_performance
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- 14) tutor_subjects
-- -----------------------------------------------------
CREATE TABLE tutor_subjects (
  id CHAR(36) NOT NULL PRIMARY KEY,
  tutor_id CHAR(36) NOT NULL,
  subject_name VARCHAR(255) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_tutor_subjects_tutor FOREIGN KEY (tutor_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

DELIMITER $$
CREATE TRIGGER trg_tutor_subjects_set_uuid BEFORE INSERT ON tutor_subjects
FOR EACH ROW
BEGIN
  IF NEW.id IS NULL OR NEW.id = '' THEN
    SET NEW.id = (SELECT UUID());
  END IF;
END$$
DELIMITER ;

-- -----------------------------------------------------
-- Indexes to speed up queries
-- -----------------------------------------------------
CREATE INDEX idx_users_role ON users(role);
CREATE INDEX idx_userprofiles_userid ON user_profiles(user_id);
CREATE INDEX idx_sessions_tutor ON sessions(tutor_id);
CREATE INDEX idx_sessions_student ON sessions(student_id);
CREATE INDEX idx_matching_requests_status ON matching_requests(status);
CREATE INDEX idx_learning_files_category ON learning_resource_files(category_id);

-- -----------------------------------------------------
-- Event: auto-expire matching_requests older than expires_at
-- Runs every 1 hour (adjust as needed)
-- -----------------------------------------------------
DELIMITER $$
CREATE EVENT IF NOT EXISTS ev_expire_matching_requests
ON SCHEDULE EVERY 1 HOUR
DO
BEGIN
  UPDATE matching_requests
  SET status = 'expired'
  WHERE status = 'pending' AND expires_at <= NOW();
END$$
DELIMITER ;

-- -----------------------------------------------------
-- NOTES:
-- - Some business rules (session confirmation within 24h after end, preventing rating by non-students via app-side user auth) are best enforced
--   at application/service layer. DB triggers help but cannot send reminders or enforce time-windowed user interactions elegantly.
-- - For average rating we recompute from sessions table on each new rating to keep accuracy.
-- - You may want to create scheduled jobs in the app to remind students to confirm attendance, and to clean up old tokens, files etc.
-- -----------------------------------------------------
