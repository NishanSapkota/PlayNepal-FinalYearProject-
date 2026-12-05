-- PlayNepal Database Schema & Seed Script for Docker Initialization

CREATE DATABASE IF NOT EXISTS `playnepal_db` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `playnepal_db`;

-- 1. Users Table (Mobile Players)
CREATE TABLE IF NOT EXISTS `users` (
  `user_id` INT NOT NULL AUTO_INCREMENT,
  `full_name` VARCHAR(100) NOT NULL,
  `email` VARCHAR(150) NOT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `phone` VARCHAR(20) DEFAULT NULL,
  `profile_image` VARCHAR(255) DEFAULT NULL,
  `role` ENUM('player','venue_owner','admin') DEFAULT 'player',
  `created_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`user_id`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Admins Table
CREATE TABLE IF NOT EXISTS `admins` (
  `admin_id` INT NOT NULL AUTO_INCREMENT,
  `full_name` VARCHAR(100) NOT NULL,
  `email` VARCHAR(150) NOT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `role` VARCHAR(50) DEFAULT 'admin',
  `created_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`admin_id`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 3. Venue Owners Table
CREATE TABLE IF NOT EXISTS `venue_owners` (
  `owner_id` INT NOT NULL AUTO_INCREMENT,
  `full_name` VARCHAR(100) NOT NULL,
  `email` VARCHAR(150) NOT NULL,
  `password_hash` VARCHAR(255) NOT NULL,
  `phone` VARCHAR(20) NOT NULL,
  `business_name` VARCHAR(150) DEFAULT NULL,
  `status` ENUM('active','pending','suspended') DEFAULT 'active',
  `created_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`owner_id`),
  UNIQUE KEY `email` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 4. Venues Table
CREATE TABLE IF NOT EXISTS `venues` (
  `venue_id` INT NOT NULL AUTO_INCREMENT,
  `owner_id` INT NOT NULL,
  `name` VARCHAR(150) NOT NULL,
  `location` VARCHAR(150) NOT NULL,
  `contact` VARCHAR(20) NOT NULL,
  `opening_time` TIME NOT NULL,
  `closing_time` TIME NOT NULL,
  `image_url` TEXT,
  `description` TEXT,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`venue_id`),
  KEY `fk_venue_owner` (`owner_id`),
  CONSTRAINT `fk_venue_owner` FOREIGN KEY (`owner_id`) REFERENCES `venue_owners` (`owner_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 5. Courts Table
CREATE TABLE IF NOT EXISTS `courts` (
  `court_id` INT NOT NULL AUTO_INCREMENT,
  `venue_id` INT NOT NULL,
  `name` VARCHAR(100) NOT NULL,
  `sport_type` VARCHAR(50) NOT NULL,
  `price_per_hour` DECIMAL(10,2) NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`court_id`),
  KEY `fk_court_venue` (`venue_id`),
  CONSTRAINT `fk_court_venue` FOREIGN KEY (`venue_id`) REFERENCES `venues` (`venue_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 6. Time Slots Table
CREATE TABLE IF NOT EXISTS `time_slots` (
  `slot_id` INT NOT NULL AUTO_INCREMENT,
  `court_id` INT NOT NULL,
  `slot_date` DATE NOT NULL,
  `start_time` TIME NOT NULL,
  `end_time` TIME NOT NULL,
  `is_available` TINYINT(1) NOT NULL DEFAULT '1',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`slot_id`),
  UNIQUE KEY `uq_court_slot` (`court_id`,`slot_date`,`start_time`),
  CONSTRAINT `fk_slot_court` FOREIGN KEY (`court_id`) REFERENCES `courts` (`court_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 7. Bookings Table
CREATE TABLE IF NOT EXISTS `bookings` (
  `booking_id` INT NOT NULL AUTO_INCREMENT,
  `slot_id` INT NOT NULL,
  `user_id` INT NOT NULL,
  `status` ENUM('confirmed','cancelled') NOT NULL DEFAULT 'confirmed',
  `total_amount` DECIMAL(10,2) DEFAULT '0.00',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `payment_status` ENUM('unpaid','paid') DEFAULT 'paid',
  `payment_method` VARCHAR(50) DEFAULT 'esewa',
  `transaction_id` VARCHAR(100) DEFAULT NULL,
  PRIMARY KEY (`booking_id`),
  UNIQUE KEY `slot_id` (`slot_id`),
  KEY `fk_booking_user` (`user_id`),
  CONSTRAINT `fk_booking_slot` FOREIGN KEY (`slot_id`) REFERENCES `time_slots` (`slot_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_booking_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 8. Tournaments Table
CREATE TABLE IF NOT EXISTS `tournaments` (
  `tournament_id` INT NOT NULL AUTO_INCREMENT,
  `creator_type` ENUM('admin','venue_owner') NOT NULL DEFAULT 'venue_owner',
  `creator_id` INT NOT NULL,
  `venue_id` INT DEFAULT NULL,
  `name` VARCHAR(150) NOT NULL,
  `sport_type` VARCHAR(50) NOT NULL,
  `location` VARCHAR(150) NOT NULL,
  `tournament_date` DATE NOT NULL,
  `entry_fee` DECIMAL(10,2) NOT NULL DEFAULT '0.00',
  `esewa_phone` VARCHAR(20) DEFAULT '9765833867',
  `reg_deadline` DATE NOT NULL,
  `description` TEXT,
  `banner_url` TEXT,
  `max_teams` INT NOT NULL DEFAULT '16',
  `status` ENUM('upcoming','ongoing','completed','cancelled') NOT NULL DEFAULT 'upcoming',
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`tournament_id`),
  KEY `fk_tourn_venue` (`venue_id`),
  CONSTRAINT `fk_tourn_venue` FOREIGN KEY (`venue_id`) REFERENCES `venues` (`venue_id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 9. Tournament Registrations Table
CREATE TABLE IF NOT EXISTS `tournament_registrations` (
  `registration_id` INT NOT NULL AUTO_INCREMENT,
  `tournament_id` INT NOT NULL,
  `user_id` INT NOT NULL,
  `team_name` VARCHAR(100) NOT NULL,
  `contact_phone` VARCHAR(20) NOT NULL,
  `status` ENUM('registered','confirmed','cancelled') NOT NULL DEFAULT 'registered',
  `registered_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `payment_status` ENUM('unpaid','paid') DEFAULT 'paid',
  `payment_method` VARCHAR(50) DEFAULT 'esewa',
  `transaction_id` VARCHAR(100) DEFAULT NULL,
  `amount_paid` DECIMAL(10,2) DEFAULT '0.00',
  PRIMARY KEY (`registration_id`),
  UNIQUE KEY `uq_tourn_user` (`tournament_id`,`user_id`),
  KEY `fk_treg_user` (`user_id`),
  CONSTRAINT `fk_treg_tournament` FOREIGN KEY (`tournament_id`) REFERENCES `tournaments` (`tournament_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_treg_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 10. Activities Table (Player Matching Feed)
CREATE TABLE IF NOT EXISTS `activities` (
  `activity_id` INT NOT NULL AUTO_INCREMENT,
  `creator_id` INT NOT NULL,
  `title` VARCHAR(150) NOT NULL,
  `sport_type` VARCHAR(50) NOT NULL,
  `activity_date` DATE NOT NULL,
  `activity_time` TIME NOT NULL,
  `location` VARCHAR(255) NOT NULL,
  `players_needed` INT NOT NULL,
  `description` TEXT,
  `status` VARCHAR(20) DEFAULT 'open',
  `created_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`activity_id`),
  KEY `creator_id` (`creator_id`),
  CONSTRAINT `activities_ibfk_1` FOREIGN KEY (`creator_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 11. Activity Requests Table (Join Requests)
CREATE TABLE IF NOT EXISTS `activity_requests` (
  `request_id` INT NOT NULL AUTO_INCREMENT,
  `activity_id` INT NOT NULL,
  `user_id` INT NOT NULL,
  `status` ENUM('pending','accepted','rejected') DEFAULT 'pending',
  `created_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`request_id`),
  UNIQUE KEY `unique_activity_user` (`activity_id`,`user_id`),
  KEY `fk_req_user` (`user_id`),
  CONSTRAINT `fk_req_activity` FOREIGN KEY (`activity_id`) REFERENCES `activities` (`activity_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `fk_req_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 12. Notifications Table
CREATE TABLE IF NOT EXISTS `notifications` (
  `notification_id` INT NOT NULL AUTO_INCREMENT,
  `recipient_type` ENUM('user','venue_owner','admin') NOT NULL,
  `recipient_id` INT NOT NULL,
  `title` VARCHAR(150) NOT NULL,
  `message` TEXT NOT NULL,
  `type` VARCHAR(50) NOT NULL,
  `reference_id` INT DEFAULT NULL,
  `is_read` TINYINT(1) DEFAULT '0',
  `created_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`notification_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 13. Payments Table (eSewa Gateway)
CREATE TABLE IF NOT EXISTS `payments` (
  `payment_id` INT NOT NULL AUTO_INCREMENT,
  `transaction_id` VARCHAR(100) NOT NULL,
  `user_id` INT NOT NULL,
  `payment_type` ENUM('court_booking','tournament_entry') NOT NULL,
  `reference_id` INT NOT NULL,
  `amount` DECIMAL(10,2) NOT NULL,
  `payment_method` VARCHAR(50) DEFAULT 'esewa',
  `merchant_phone` VARCHAR(20) DEFAULT '9765833867',
  `esewa_ref_id` VARCHAR(100) DEFAULT NULL,
  `status` ENUM('pending','completed','failed','refunded') DEFAULT 'completed',
  `created_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`payment_id`),
  UNIQUE KEY `transaction_id` (`transaction_id`),
  KEY `user_id` (`user_id`),
  CONSTRAINT `payments_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 14. Match Chat Groups Table
CREATE TABLE IF NOT EXISTS `chat_groups` (
  `group_id` INT NOT NULL AUTO_INCREMENT,
  `activity_id` INT NOT NULL,
  `name` VARCHAR(150) NOT NULL,
  `created_by` INT NOT NULL,
  `created_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`group_id`),
  UNIQUE KEY `uq_chat_activity` (`activity_id`),
  KEY `fk_chat_creator` (`created_by`),
  CONSTRAINT `fk_chat_activity` FOREIGN KEY (`activity_id`) REFERENCES `activities` (`activity_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_chat_creator` FOREIGN KEY (`created_by`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 15. Match Chat Group Members Table
CREATE TABLE IF NOT EXISTS `chat_group_members` (
  `member_id` INT NOT NULL AUTO_INCREMENT,
  `group_id` INT NOT NULL,
  `user_id` INT NOT NULL,
  `role` ENUM('host','member') DEFAULT 'member',
  `joined_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`member_id`),
  UNIQUE KEY `uq_group_user` (`group_id`,`user_id`),
  KEY `fk_cgm_user` (`user_id`),
  CONSTRAINT `fk_cgm_group` FOREIGN KEY (`group_id`) REFERENCES `chat_groups` (`group_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_cgm_user` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 16. Match Chat Messages Table
CREATE TABLE IF NOT EXISTS `chat_messages` (
  `message_id` INT NOT NULL AUTO_INCREMENT,
  `group_id` INT NOT NULL,
  `sender_id` INT NOT NULL,
  `message` TEXT NOT NULL,
  `message_type` ENUM('text','system') DEFAULT 'text',
  `created_at` TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`message_id`),
  KEY `fk_cm_group` (`group_id`),
  KEY `fk_cm_sender` (`sender_id`),
  CONSTRAINT `fk_cm_group` FOREIGN KEY (`group_id`) REFERENCES `chat_groups` (`group_id`) ON DELETE CASCADE,
  CONSTRAINT `fk_cm_sender` FOREIGN KEY (`sender_id`) REFERENCES `users` (`user_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ==========================================================
-- SEED DATA (Idempotent: INSERT IGNORE)
-- ==========================================================

-- Admin Account: admin@playnepal.com / PlayNepalAdmin1
INSERT IGNORE INTO `admins` (`admin_id`, `full_name`, `email`, `password_hash`, `role`)
VALUES (1, 'PlayNepal Super Admin', 'admin@playnepal.com', '$2b$12$3k9XvgyLcFG/YfB7c1cTHewErfNuaWBOiNn/J97VRdx3WwdO5bSsi', 'super_admin');

-- Venue Owner Account: owner@playnepal.com / PlayNepalOwner1
INSERT IGNORE INTO `venue_owners` (`owner_id`, `full_name`, `email`, `password_hash`, `phone`, `business_name`, `status`)
VALUES (1, 'Ramesh Sharma (Venue Owner)', 'owner@playnepal.com', '$2b$12$OSAcdEmce05XX0DKTgwTt.UxwKFwEu3PHsZ25P88/WqA4Wz6rJQq6', '+9779841234567', 'Kathmandu Sports Arena', 'active');

-- Demo Player: demo@playnepal.com / PlayNepal1
INSERT IGNORE INTO `users` (`user_id`, `full_name`, `email`, `password_hash`, `phone`, `role`)
VALUES (1, 'Nishan Sapkota', 'demo@playnepal.com', '$2b$10$3HwNbColjOVb3wFgxxkvneFtrH1rZ/Rn5Exl5Lpijb7dhDPBVZqUC', '+9779812345678', 'player');

-- Demo Venue: Kathmandu Futsal & Sports Arena
INSERT IGNORE INTO `venues` (`venue_id`, `owner_id`, `name`, `location`, `contact`, `opening_time`, `closing_time`, `image_url`, `description`)
VALUES (1, 1, 'Kathmandu Futsal & Sports Arena', 'Chabahil, Ring Road, Kathmandu', '+9779841234567', '06:00:00', '22:00:00', 'https://images.unsplash.com/photo-1574629810360-7efbbe195018?auto=format&fit=crop&w=800&q=80', 'Premier indoor futsal and badminton complex featuring FIFA-standard artificial turf, LED floodlights, shower/changing facilities, and cafeteria.');

-- Demo Courts
INSERT IGNORE INTO `courts` (`court_id`, `venue_id`, `name`, `sport_type`, `price_per_hour`)
VALUES
(1, 1, 'Court 1 (Futsal - 5v5)', 'Futsal', 1400.00),
(2, 1, 'Court 2 (Badminton Court)', 'Badminton', 600.00);

-- Demo Tournaments
INSERT IGNORE INTO `tournaments` (`tournament_id`, `creator_type`, `creator_id`, `venue_id`, `name`, `sport_type`, `location`, `tournament_date`, `entry_fee`, `reg_deadline`, `description`, `banner_url`, `max_teams`, `status`)
VALUES
(1, 'venue_owner', 1, 1, 'Kathmandu Valley Futsal Championship 2026', 'Futsal', 'Chabahil, Kathmandu', '2026-12-10', 5000.00, '2026-12-05', 'Official 5v5 knockout futsal tournament. Cash prize: Winner Rs. 50,000 | Runner-up Rs. 25,000. Medals, trophies, and MVP awards included.', 'https://images.unsplash.com/photo-1518091043644-c1d4457512c6?auto=format&fit=crop&w=800&q=80', 16, 'upcoming'),
(2, 'admin', 1, NULL, 'All Nepal 3x3 Streetball Basketball Tournament', 'Basketball', 'National Sports Council Grounds, Tripureshwor', '2026-12-20', 3000.00, '2026-12-15', '3x3 FIBA rules open basketball tournament. Trophy, certificates, and prize money Rs. 30,000 for championship team.', 'https://images.unsplash.com/photo-1546519638-68e109498ffc?auto=format&fit=crop&w=800&q=80', 8, 'upcoming');

-- Demo Activity (Player feed)
INSERT IGNORE INTO `activities` (`activity_id`, `creator_id`, `title`, `sport_type`, `activity_date`, `activity_time`, `location`, `players_needed`, `description`, `status`)
VALUES
(1, 1, 'Casual Evening 5v5 Futsal Match', 'Futsal', '2026-12-01', '17:00:00', 'Kathmandu Futsal Arena, Chabahil', 4, 'Looking for 4 players for friendly 5v5 game. All skill levels welcome!', 'open');
