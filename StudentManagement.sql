-- Active: 1775370362160@@127.0.0.1@3306@studentmanagement
CREATE DATABASE StudentManagement;
DROP DATABASE StudentManagement;
USE StudentManagement;

CREATE TABLE Students (
    student_id VARCHAR(5) PRIMARY KEY,
    full_name VARCHAR(50) NOT NULL,
    total_debt DECIMAL(10, 2) DEFAULT 0.00
);

CREATE TABLE subjects (
    subject_id VARCHAR(5) PRIMARY KEY,
    subject_name VARCHAR(50) NOT NULL,
    credits INT NOT NULL CHECK (credits > 0)
);

CREATE TABLE grades (
    student_id VARCHAR(5),
    subject_id VARCHAR(5),
    score DECIMAL(4,2) CHECK (score BETWEEN 0 AND 10)
);

CREATE TABLE grade_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id VARCHAR(5),
    old_score DECIMAL(4,2),
    new_score DECIMAL(4,2),
    change_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (student_id) REFERENCES Students(student_id)
);

-- PHẦN A – CƠ BẢN (40 điểm)
-- Câu 1 (Trigger - 20đ): Nhà trường yêu cầu điểm số (score) nhập vào hệ thống phải luôn hợp lệ (từ 0 đến 10). Hãy viết một Trigger có tên tg_check_score chạy trước khi thêm (BEFORE INSERT) dữ liệu vào bảng grades.
-- Nếu người dùng nhập score < 0 thì tự động gán về 0.
-- Nếu người dùng nhập score > 10 thì tự động gán về 10.
DELIMITER //
CREATE TRIGGER tg_check_score
    BEFORE INSERT ON grades
    FOR EACH ROW
BEGIN
    IF NEW.score < 0 THEN
        SET NEW.score = 0;
    ELSEIF NEW.score > 10 THEN
        SET NEW.score = 10;
    END IF;
END //
DELIMITER ;

-- Câu 2 (Transaction - 20đ): Viết một đoạn script sử dụng Transaction để thêm một sinh viên mới. Yêu cầu đảm bảo tính trọn vẹn "All or Nothing" của dữ liệu:
-- Bắt đầu Transaction.
-- Thêm sinh viên mới vào bảng students: student_id = 'SV02', full_name = 'Ha Bich Ngoc'.
-- Cập nhật nợ học phí (total_debt) cho sinh viên này là 5,000,000.
-- Xác nhận (COMMIT) Transaction.
START TRANSACTION;
INSERT INTO Students (student_id, full_name) VALUES ('SV02', 'Ha Bich Ngoc');
UPDATE Students SET total_debt = 5000000 WHERE student_id = 'SV02';
COMMIT;


-- PHẦN B – KHÁ (30 điểm)
-- Câu 3 (Trigger - 15đ): Để chống tiêu cực trong thi cử, mọi hành động sửa đổi điểm số cần được ghi lại. Hãy viết Trigger tên tg_log_grade_update chạy sau khi cập nhật (AFTER UPDATE) trên bảng grades.
-- Yêu cầu: Khi điểm số thay đổi, hãy tự động chèn một dòng vào bảng grade_log với các thông tin: student_id, old_score (lấy từ OLD), new_score (lấy từ NEW), và change_date là thời gian hiện tại (NOW()).
DELIMITER //
CREATE TRIGGER tg_log_grade_update
    AFTER UPDATE ON grades
    FOR EACH ROW
BEGIN
    IF OLD.score <> NEW.score THEN
        INSERT INTO grade_log (student_id, old_score, new_score, change_date)
        VALUES (OLD.student_id, OLD.score, NEW.score, NOW());
    END IF;
END //
DELIMITER;


-- Câu 4 (Transaction & Procedure cơ bản - 15đ): Viết một Stored Procedure đơn giản tên sp_pay_tuition thực hiện việc đóng học phí cho sinh viên 'SV01' với số tiền 2,000,000.
-- Bắt đầu Transaction.
-- Trừ 2,000,000 trong cột total_debt của bảng students (student_id = 'SV01').
-- Kiểm tra logic: Nếu sau khi trừ, total_debt < 0, hãy ROLLBACK để hủy bỏ. Ngược lại, hãy COMMIT.
-- PHẦN C – GIỎI (30 điểm)
DELIMITER //
CREATE PROCEDURE sp_pay_tuition()
BEGIN
    DECLARE current_debt DECIMAL(10, 2);

    START TRANSACTION;
    SELECT total_debt INTO current_debt FROM Students WHERE student_id = 'SV01';
    SET current_debt = current_debt - 2000000;
    IF current_debt < 0 THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Số tiền thanh toán vượt quá tổng nợ. Giao dịch đã bị hủy bỏ.';
    ELSE
        UPDATE Students SET total_debt = current_debt WHERE student_id = 'SV01';
        COMMIT;
    END IF;
END //
DELIMITER;

CALL sp_pay_tuition();

-- Câu 5 (Trigger nâng cao - 30đ): Viết Trigger tên tg_prevent_pass_update.
-- Quy tắc nghiệp vụ: Sinh viên đã qua môn (Điểm cũ >= 4.0) thì không được phép sửa điểm nữa để đảm bảo tính minh bạch.
-- Yêu cầu: Viết trigger BEFORE UPDATE trên bảng grades. Nếu điểm cũ (OLD.score) >= 4.0, hãy hủy thao tác cập nhật bằng cách phát sinh lỗi (Sử dụng SIGNAL SQLSTATE với thông báo lỗi tùy ý)
DELIMITER //
CREATE TRIGGER tg_prevent_pass_update
    BEFORE UPDATE ON grades
    FOR EACH ROW
BEGIN
    IF OLD.score >= 4.0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Không được phép sửa điểm của sinh viên đã qua môn.';
    END IF;
END //
DELIMITER;

INSERT INTO Students (student_id, full_name, total_debt) VALUES 
('SV01', 'Nguyen Van A', 10000000),
('SV03', 'Tran Thi B', 8000000),
('SV04', 'Le Van C', 5000000);

INSERT INTO subjects (subject_id, subject_name, credits) VALUES 
('MH01', 'Toán Cao Cấp', 3),
('MH02', 'Lập Trình C', 4),
('MH03', 'Cơ Sở Dữ Liệu', 3);

INSERT INTO grades (student_id, subject_id, score) VALUES 
('SV01', 'MH01', 8.5),
('SV01', 'MH02', -2),
('SV01', 'MH03', 12),
('SV03', 'MH01', 4.5),
('SV03', 'MH02', 3.8),
('SV04', 'MH01', 5.0);
