DROP DATABASE IF EXISTS RikkeiClinicDB;

CREATE DATABASE RikkeiClinicDB;

USE RikkeiClinicDB;

CREATE TABLE Medicines (
    medicine_id int PRIMARY KEY,
    name varchar(100) NOT NULL,
    price DECIMAL(18, 2) NOT NULL,
    stock int NOT NULL DEFAULT 0
);

CREATE TABLE Patient_Invoices (
    patient_id int PRIMARY KEY,
    total_due DECIMAL(18, 2) NOT NULL DEFAULT 0,
    last_updated DATETIME DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO Medicines (medicine_id, name, price, stock)
VALUES
    (1, 'Amoxicillin 500mg', 15000, 100),
    (2, 'Panadol Extra', 5000, 5);

INSERT INTO Patient_Invoices (patient_id, total_due)
VALUES
    (1, 1500000),
    (2, 0),
    (3, 0);

DROP PROCEDURE IF EXISTS ProcessPrescription;

DELIMITER //
CREATE PROCEDURE ProcessPrescription (IN inPatientId int, IN inMedicineId int, IN inQuantity int, IN inDiscountCode varchar(50), OUT outMessage varchar(100))
BEGIN
DECLARE
    currentStock int DEFAULT 0;
    DECLARE medicinePrice DECIMAL(18, 2)
    DEFAULT 0;
    DECLARE baseAmount DECIMAL(18, 2)
    DEFAULT 0;
    DECLARE finalAmount DECIMAL(18, 2)
    DEFAULT 0;
    DECLARE medicineCount int DEFAULT 0;
    DECLARE invoiceCount int DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
BEGIN
    ROLLBACK;
    SET outMessage = 'Thất bại: Giao dịch bị hủy';

END;

START TRANSACTION;

IF inQuantity <= 0 THEN
    ROLLBACK;

SET outMessage = 'Thất bại: Số lượng không hợp lệ';

ELSE
    SELECT
        COUNT(*) INTO medicineCount
    FROM
        Medicines
    WHERE
        medicine_id = inMedicineId;

IF medicineCount = 0 THEN
    ROLLBACK;

SET outMessage = 'Thất bại: Thuốc không tồn tại';

ELSE
    SELECT
        price,
        stock INTO medicinePrice,
        currentStock
    FROM
        Medicines
    WHERE
        medicine_id = inMedicineId
    FOR UPDATE;

IF inQuantity > currentStock THEN
    ROLLBACK;

SET outMessage = 'Thất bại: Kho không đủ thuốc';

ELSE
    SELECT
        COUNT(*) INTO invoiceCount
    FROM
        Patient_Invoices
    WHERE
        patient_id = inPatientId;

IF invoiceCount = 0 THEN
    ROLLBACK;

SET outMessage = 'Thất bại: Bệnh nhân chưa có hồ sơ công nợ';

ELSE
    SET baseAmount = inQuantity * medicinePrice;

IF inDiscountCode = 'NV-RIKKEI' THEN
    SET finalAmount = baseAmount * 0.5;

ELSE
    SET finalAmount = baseAmount;

END IF;

UPDATE
    Medicines
SET
    stock = stock - inQuantity
WHERE
    medicine_id = inMedicineId;

UPDATE
    Patient_Invoices
SET
    total_due = total_due + finalAmount,
    last_updated = CURRENT_TIMESTAMP
WHERE
    patient_id = inPatientId;

COMMIT;

SET outMessage = 'Thành công: Đã xử lý đơn thuốc';

END IF;

END IF;

END IF;

END IF;

END //
DELIMITER ;

CALL ProcessPrescription (1, 1, 2, NULL, @message);

SELECT
    @message AS message;

SELECT
    *
FROM
    Medicines
WHERE
    medicine_id = 1;

SELECT
    *
FROM
    Patient_Invoices
WHERE
    patient_id = 1;

CALL ProcessPrescription (2, 1, 2, 'NV-RIKKEI', @message);

SELECT
    @message AS message;

SELECT
    *
FROM
    Medicines
WHERE
    medicine_id = 1;

SELECT
    *
FROM
    Patient_Invoices
WHERE
    patient_id = 2;

CALL ProcessPrescription (3, 2, 10, NULL, @message);

SELECT
    @message AS message;

SELECT
    *
FROM
    Medicines
WHERE
    medicine_id = 2;

SELECT
    *
FROM
    Patient_Invoices
WHERE
    patient_id = 3;