-- EduSynapse AI - MySQL 8 schema (milestone 1)
-- Usage: mysql -u root -p < database/schema.sql
CREATE DATABASE IF NOT EXISTS edusynapse_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE edusynapse_db;

CREATE TABLE IF NOT EXISTS branches (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(20) NOT NULL UNIQUE,
  name VARCHAR(120) NOT NULL,
  city VARCHAR(80) NOT NULL,
  state VARCHAR(80),
  address VARCHAR(255),
  phone VARCHAR(20),
  email VARCHAR(150),
  manager_name VARCHAR(100),
  capacity INT NOT NULL DEFAULT 100,
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
  established_on DATE,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_branches_city (city),
  INDEX idx_branches_status (status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS users (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE,
  password_hash VARCHAR(100) NOT NULL,
  role VARCHAR(20) NOT NULL,            -- ADMIN | BRANCH_MANAGER | FACULTY
  branch_id BIGINT NULL,
  active TINYINT(1) NOT NULL DEFAULT 1,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_users_branch FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS courses (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(20) NOT NULL UNIQUE,
  name VARCHAR(150) NOT NULL,
  description TEXT,
  duration_months INT NOT NULL,
  fee DECIMAL(10,2) NOT NULL DEFAULT 0,
  level VARCHAR(20) NOT NULL DEFAULT 'BEGINNER',
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_courses_status (status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS faculty (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  employee_code VARCHAR(20) NOT NULL UNIQUE,
  name VARCHAR(100) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE,
  phone VARCHAR(20),
  specialization VARCHAR(120),
  designation VARCHAR(80),
  branch_id BIGINT NOT NULL,
  joined_on DATE,
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_faculty_branch FOREIGN KEY (branch_id) REFERENCES branches(id),
  INDEX idx_faculty_branch (branch_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS students (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  enrollment_no VARCHAR(30) NOT NULL UNIQUE,
  name VARCHAR(100) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE,
  phone VARCHAR(20),
  date_of_birth DATE,
  gender VARCHAR(10),
  address VARCHAR(255),
  guardian_name VARCHAR(100),
  guardian_email VARCHAR(150),
  guardian_phone VARCHAR(20),
  branch_id BIGINT NOT NULL,
  admission_date DATE,
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_students_branch FOREIGN KEY (branch_id) REFERENCES branches(id),
  INDEX idx_students_branch (branch_id),
  INDEX idx_students_status (status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS enrollments (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  student_id BIGINT NOT NULL,
  course_id BIGINT NOT NULL,
  enrolled_on DATE NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
  CONSTRAINT fk_enr_student FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
  CONSTRAINT fk_enr_course FOREIGN KEY (course_id) REFERENCES courses(id),
  UNIQUE KEY uq_enrollment (student_id, course_id),
  INDEX idx_enr_course (course_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS attendance (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  student_id BIGINT NOT NULL,
  attendance_date DATE NOT NULL,
  status VARCHAR(20) NOT NULL,          -- PRESENT | ABSENT | LATE | EXCUSED
  remarks VARCHAR(255),
  marked_by BIGINT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_att_student FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
  CONSTRAINT fk_att_user FOREIGN KEY (marked_by) REFERENCES users(id) ON DELETE SET NULL,
  UNIQUE KEY uq_attendance (student_id, attendance_date),
  INDEX idx_att_date (attendance_date)
) ENGINE=InnoDB;
-- Attendance email and SMS notification history
CREATE TABLE IF NOT EXISTS attendance_notifications (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  attendance_id BIGINT NOT NULL,
  student_id BIGINT NOT NULL,
  channel VARCHAR(10) NOT NULL,
  recipient VARCHAR(150),
  status VARCHAR(20) NOT NULL,
  message TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_notification_attendance
    FOREIGN KEY (attendance_id) REFERENCES attendance(id),
  CONSTRAINT fk_notification_student
    FOREIGN KEY (student_id) REFERENCES students(id),
  CONSTRAINT uq_attendance_channel
    UNIQUE (attendance_id, channel)
) ENGINE=InnoDB;

-- ---- Foundational tables for later milestones (no module uses them yet) ----
CREATE TABLE IF NOT EXISTS assessments (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  student_id BIGINT NOT NULL,
  course_id BIGINT NOT NULL,
  title VARCHAR(150) NOT NULL,
  assessment_type VARCHAR(30) NOT NULL,
  max_score DECIMAL(6,2) NOT NULL,
  score DECIMAL(6,2),
  assessed_on DATE,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_asm_student FOREIGN KEY (student_id) REFERENCES students(id) ON DELETE CASCADE,
  CONSTRAINT fk_asm_course FOREIGN KEY (course_id) REFERENCES courses(id),
  INDEX idx_asm_student (student_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS resources (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  branch_id BIGINT NOT NULL,
  resource_type VARCHAR(40) NOT NULL,
  name VARCHAR(120) NOT NULL,
  quantity INT NOT NULL DEFAULT 0,
  available_quantity INT NOT NULL DEFAULT 0,
  status VARCHAR(20) NOT NULL DEFAULT 'AVAILABLE',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_res_branch FOREIGN KEY (branch_id) REFERENCES branches(id),
  INDEX idx_res_branch (branch_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS admissions (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  branch_id BIGINT NOT NULL,
  course_id BIGINT NOT NULL,
  applicant_name VARCHAR(100) NOT NULL,
  email VARCHAR(150),
  phone VARCHAR(20),
  status VARCHAR(20) NOT NULL DEFAULT 'APPLIED',
  applied_on DATE NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_adm_branch FOREIGN KEY (branch_id) REFERENCES branches(id),
  CONSTRAINT fk_adm_course FOREIGN KEY (course_id) REFERENCES courses(id),
  INDEX idx_adm_status (status)
) ENGINE=InnoDB;

-- Activity feed. Milestone 1: written by the platform on CRUD events.
-- Later milestones: AI agents write here (agent_name = agent identifier).
CREATE TABLE IF NOT EXISTS agent_activities (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  agent_name VARCHAR(60) NOT NULL,
  activity_type VARCHAR(60) NOT NULL,
  description VARCHAR(500) NOT NULL,
  branch_id BIGINT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_act_branch FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE SET NULL,
  INDEX idx_act_created (created_at)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS ai_recommendations (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  branch_id BIGINT NULL,
  agent_name VARCHAR(60) NOT NULL,
  recommendation_type VARCHAR(60) NOT NULL,
  title VARCHAR(200) NOT NULL,
  details TEXT,
  priority VARCHAR(20) NOT NULL DEFAULT 'MEDIUM',
  status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_rec_branch FOREIGN KEY (branch_id) REFERENCES branches(id) ON DELETE SET NULL,
  INDEX idx_rec_status (status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS simulation_results (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  scenario_name VARCHAR(150) NOT NULL,
  parameters JSON,
  results JSON,
  created_by BIGINT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_sim_user FOREIGN KEY (created_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;
