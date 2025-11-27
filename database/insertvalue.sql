-- USER
INSERT INTO users (id, username, password_hash, email, role, status, created_at, updated_at)
VALUES
('11111111-1111-1111-1111-111111111111', 'khoa.student@hcmut.edu.vn',  SHA2('password123', 256), 'khoa.student@hcmut.edu.vn', 'student', 'active', NOW(), NOW()),
('22222222-2222-2222-2222-222222222222', 'anh.tutor@hcmut.edu.vn', SHA2('password123', 256), 'anh.tutor@hcmut.edu.vn', 'tutor', 'active', NOW(), NOW()),
('33333333-3333-3333-3333-333333333333', 'tuan.thirdparty@hcmut.edu.vn', SHA2('adminpass', 256), 'tuan.thirdparty@hcmut.edu.vn', 'thirdparty', 'active', NOW(), NOW());

INSERT INTO user_profiles (id, user_id, name, hcmut_id, birthday, gender, location, phone, faculty, class, gpa, avatar_url, bio, created_at, updated_at)
VALUES
('p-1111', '11111111-1111-1111-1111-111111111111',
 'Nguyen Van Khoa', '2053123', '2002-05-20', 'male', 'HCM', '0909123456',
 'Computer Science', 'CS20A', 3.2, NULL, 'Student looking for tutor', NOW(), NOW()),

('p-2222', '22222222-2222-2222-2222-222222222222',
 'Tran Minh Anh', '1952212', '2001-03-10', 'female', 'HCM', '0909222444',
 'Computer Engineering', 'CE19B', 3.7, NULL, 'Tutor available for Math & Physics', NOW(), NOW()),

('p-3333', '33333333-3333-3333-3333-333333333333',
 'Tuan Third Party', '0000000', '1998-01-01', 'male', 'HCM', '0911001100',
 'Admin', 'ADM', 4.0, NULL, 'System administrator', NOW(), NOW());

 INSERT INTO user_tags (id, user_id, tag_name, created_at)
VALUES
('tag-001', '11111111-1111-1111-1111-111111111111', 'Frontend', NOW()),
('tag-002', '22222222-2222-2222-2222-222222222222', 'Math Expert', NOW());

INSERT INTO matching_requests (id, student_id, tutor_id, subject, message, status, created_at, updated_at)
VALUES
('req-001', 
 '11111111-1111-1111-1111-111111111111',
 '22222222-2222-2222-2222-222222222222',
 'Calculus',
 'Em muốn học tích phân trong 2 tuần',
 'pending',
 NOW(), NOW());
INSERT INTO matches (id, student_id, tutor_id, subject, status, matched_at, created_at, updated_at)
VALUES
('match-001',
 '11111111-1111-1111-1111-111111111111',
 '22222222-2222-2222-2222-222222222222',
 'Calculus', 'active', NOW(), NOW(), NOW());

-- lỗiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii
INSERT INTO sessions (id, match_id, tutor_id, student_id, subject, start_at, end_at, duration_minutes, mode, location, meeting_link, status, rating, feedback, attended, created_at, updated_at)
VALUES
('sess-001', 'match-001', 
 '22222222-2222-2222-2222-222222222222',
 '11111111-1111-1111-1111-111111111111',
 'Calculus', '09:00:00', '10:00:00', 60,
 'online', NULL, 'https://meet.example.com/abc',
 'completed', 5, 'Tutor rất nhiệt tình', TRUE,
 NOW(), NOW());
INSERT INTO student_wishlist (id, student_id, tutor_id, added_at)
VALUES
('wish-001', 
 '11111111-1111-1111-1111-111111111111',
 '22222222-2222-2222-2222-222222222222',
 NOW());
INSERT INTO tutor_subjects (id, tutor_id, subject_name, created_at)
VALUES
('ts-001', '22222222-2222-2222-2222-222222222222', 'Calculus', NOW()),
('ts-002', '22222222-2222-2222-2222-222222222222', 'Linear Algebra', NOW());
INSERT INTO tutor_ratings (id, tutor_id, average_rating, total_reviews, updated_at)
VALUES
('rate-001', '22222222-2222-2222-2222-222222222222', 5.0, 1, NOW());
INSERT INTO learning_resource_categories (id, title, description, icon, visible_to_roles, created_at, updated_at)
VALUES
('cat-001', 'Math Resources', 'Documents for math learning', 'math_icon.png',
 JSON_ARRAY('student','tutor'), NOW(), NOW());
INSERT INTO learning_resource_files 
(id, category_id, name, description, file_url, file_type, file_size, uploaded_by_user_id, download_count, uploaded_at, updated_at)
VALUES
('file-001', 'cat-001', 'Calculus Notes', 'Full calculus summary', 'https://example.com/files/calculus.pdf',
 'pdf', 2048, '33333333-3333-3333-3333-333333333333', 0, NOW(), NOW());
INSERT INTO notifications (id, user_id, type, title, message, is_read, related_entity_type, related_entity_id, created_at)
VALUES
('noti-001',
 '11111111-1111-1111-1111-111111111111',
 'session_reminder',
 'Nhắc lịch học',
 'Bạn có buổi học lúc 9h sáng mai',
 FALSE,
 'session',
 'sess-001',
 NOW());
INSERT INTO password_reset_tokens (id, user_id, token, expires_at, used, created_at)
VALUES
('reset-001', '11111111-1111-1111-1111-111111111111',
 'RST-123456', DATE_ADD(NOW(), INTERVAL 1 HOUR), FALSE, NOW());
INSERT INTO student_performance (id, student_id, subject, semester, sessions_completed, average_score, progress_percentage, updated_at)
VALUES
('perf-001',
 '11111111-1111-1111-1111-111111111111',
 'Calculus', '2025A', 3, 85, 60, NOW());

