
DROP DATABASE IF EXISTS RikkeiClinicDB;
CREATE DATABASE RikkeiClinicDB;
USE RikkeiClinicDB;

-- ======================
-- 1. MASTER TABLES (KHÔNG PHỤ THUỘC)
-- ======================

-- Patients
CREATE TABLE Patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    phone VARCHAR(15) UNIQUE NOT NULL,
    date_of_birth DATE
);

-- Employees
CREATE TABLE Employees (
    employee_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    position VARCHAR(50) NOT NULL,
    salary DECIMAL(18,2) NOT NULL
);

-- Departments
CREATE TABLE Departments (
    dept_id INT PRIMARY KEY,
    dept_name VARCHAR(100) NOT NULL
);

-- Medicines
CREATE TABLE Medicines (
    medicine_id INT PRIMARY KEY,
    name VARCHAR(100),
    price DECIMAL(18,2),
    stock INT DEFAULT 0
);

-- Services
CREATE TABLE Services (
    service_id INT PRIMARY KEY,
    name VARCHAR(100),
    price DECIMAL(18,2)
);

-- Inventory
CREATE TABLE Inventory (
    item_id INT PRIMARY KEY,
    item_name VARCHAR(100) NOT NULL,
    stock_quantity INT DEFAULT 0
);

-- ======================
-- 2. DERIVED TABLES (PHỤ THUỘC 1 BẢNG)
-- ======================

-- Doctors (tách từ Employees)
CREATE TABLE Doctors (
    doctor_id INT PRIMARY KEY,
    FOREIGN KEY (doctor_id) REFERENCES Employees(employee_id)
);

-- Wallets
CREATE TABLE Wallets (
    patient_id INT PRIMARY KEY,
    balance DECIMAL(18,2) DEFAULT 0,
    status VARCHAR(20) DEFAULT 'Active',
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

-- ======================
-- 3. RELATION TABLES (PHỤ THUỘC NHIỀU BẢNG)
-- ======================

-- Beds
CREATE TABLE Beds (
    bed_id INT PRIMARY KEY,
    dept_id INT NOT NULL,
    patient_id INT UNIQUE,
    FOREIGN KEY (dept_id) REFERENCES Departments(dept_id),
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

-- Appointments
CREATE TABLE Appointments (
    appointment_id INT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    appointment_date DATETIME NOT NULL,
    status VARCHAR(20) DEFAULT 'Pending',
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES Doctors(doctor_id)
);

-- Service Usage
CREATE TABLE Service_Usages (
    usage_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT,
    service_id INT,
    actual_price DECIMAL(18,2),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id),
    FOREIGN KEY (service_id) REFERENCES Services(service_id)
);

-- ======================
-- 4. BILLING SYSTEM
-- ======================

-- Invoices
CREATE TABLE Invoices (
    invoice_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT,
    total_amount DECIMAL(18,2) DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id)
);

-- Invoice Details
CREATE TABLE Invoice_Details (
    id INT AUTO_INCREMENT PRIMARY KEY,
    invoice_id INT,
    service_id INT,
    medicine_id INT,
    quantity INT DEFAULT 1,
    price DECIMAL(18,2),
    FOREIGN KEY (invoice_id) REFERENCES Invoices(invoice_id),
    FOREIGN KEY (service_id) REFERENCES Services(service_id),
    FOREIGN KEY (medicine_id) REFERENCES Medicines(medicine_id)
);

-- ======================
-- 5. INSERT DATA
-- ======================

INSERT INTO Patients VALUES
(1,'Nguyen Van An','0901111222','1990-05-15'),
(2,'Tran Thi Binh','0912222333','1985-08-20'),
(3,'Le Hoang Cuong','0923333444','2000-12-01');

INSERT INTO Employees VALUES
(101,'Dr. Hoang Minh','Doctor',20000),
(102,'Dr. Lan Anh','Doctor',25000),
(103,'Nurse Thu Ha','Nurse',12000);

INSERT INTO Doctors VALUES (101),(102);

INSERT INTO Departments VALUES
(1,'Khoa Ngoai'),
(2,'Khoa Noi'),
(3,'Khoa ICU');

INSERT INTO Beds VALUES
(101,1,1),
(201,2,NULL),
(301,3,2);

INSERT INTO Services VALUES
(1,'Sieu am',200000),
(2,'Xet nghiem',150000);

INSERT INTO Medicines VALUES
(1,'Amoxicillin',15000,100),
(2,'Panadol',5000,5);

INSERT INTO Wallets VALUES
(1,500000,'Active'),
(2,50000,'Active'),
(3,1000000,'Inactive');

-- ======================
-- 6. TRIGGER
-- ======================

DELIMITER $$

CREATE TRIGGER after_service_usage
AFTER INSERT ON Service_Usages
FOR EACH ROW
BEGIN
    DECLARE wallet_balance DECIMAL(18,2);
    DECLARE wallet_status VARCHAR(20);

    SELECT balance, status INTO wallet_balance, wallet_status
    FROM Wallets
    WHERE patient_id = NEW.patient_id;

    IF wallet_status = 'Active' AND wallet_balance >= NEW.actual_price THEN
        
        UPDATE Wallets
        SET balance = balance - NEW.actual_price
        WHERE patient_id = NEW.patient_id;

        INSERT INTO Invoices(patient_id, total_amount)
        VALUES (NEW.patient_id, NEW.actual_price);

    END IF;
END$$

DELIMITER ;