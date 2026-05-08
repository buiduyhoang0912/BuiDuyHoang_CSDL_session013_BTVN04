create database RikkeiClinicDB4;
use RikkeiClinicDB4;

create table Patients (
    patient_id int primary key,
    full_name varchar(100) not null,
    phone varchar(15) unique not null,
    date_of_birth date
);

create table Employees (
    employee_id int primary key,
    full_name varchar(100) not null,
    position varchar(50) not null,
    salary decimal(18,2) not null
);

create table Departments (
    dept_id int primary key,
    dept_name varchar(100) not null
);

create table Beds (
    bed_id int primary key,
    dept_id int not null,
    patient_id int default null,
    foreign key (dept_id) references Departments(dept_id),
    foreign key (patient_id) references Patients(patient_id)
);

create table Appointments (
    appointment_id int primary key,
    patient_id int not null,
    doctor_id int not null,
    appointment_date datetime not null,
    status varchar(20) not null default 'Pending',
    foreign key (patient_id) references Patients(patient_id),
    foreign key (doctor_id) references Employees(employee_id)
);

create table Inventory (
    item_id int primary key,
    item_name varchar(100) not null,
    stock_quantity int not null default 0
);

create table Medicines (
    medicine_id int primary key,
    name varchar(100) not null,
    price decimal(18,2) not null,
    stock int not null default 0
);

create table Patient_Invoices (
    patient_id int primary key,
    total_due decimal(18,2) not null default 0,
    last_updated datetime default current_timestamp,
    foreign key (patient_id) references Patients(patient_id)
);

create table Products (
    product_id int auto_increment primary key,
    name varchar(150) not null,
    price decimal(18,2) not null,
    stock int not null default 0
);

create table Services (
    service_id int primary key,
    name varchar(100) not null,
    price decimal(18,2) not null
);

create table Wallets (
    patient_id int primary key,
    balance decimal(18,2) not null default 0,
    status varchar(20) not null default 'Active',
    foreign key (patient_id) references Patients(patient_id)
);

create table Service_Usages (
    usage_id int auto_increment primary key,
    patient_id int not null,
    service_id int not null,
    actual_price decimal(18,2) default 0,
    created_at datetime default current_timestamp,
    foreign key (patient_id) references Patients(patient_id),
    foreign key (service_id) references Services(service_id)
);

insert into Patients (patient_id, full_name, phone, date_of_birth) values
(1, 'Nguyen Van An', '0901111222', '1990-05-15'),
(2, 'Tran Thi Binh', '0912222333', '1985-08-20'),
(3, 'Le Hoang Cuong', '0923333444', '2000-12-01');

insert into Employees (employee_id, full_name, position, salary) values
(101, 'Dr. Hoang Minh', 'Doctor', 20000.00),
(102, 'Dr. Lan Anh', 'Doctor', 25000.00),
(103, 'Nurse Thu Ha', 'Nurse', 12000.00);

insert into Departments (dept_id, dept_name) values
(1, 'Khoa Ngoai'),
(2, 'Khoa Noi'),
(3, 'Khoa ICU');

insert into Beds (bed_id, dept_id, patient_id) values
(101, 1, 1),
(201, 2, NULL),
(301, 3, 2);

insert into Appointments (appointment_id, patient_id, doctor_id, appointment_date, status) values
(104, 1, 101, '2026-06-10 08:30:00', 'Pending'),
(105, 2, 102, '2026-05-01 09:00:00', 'Completed'),
(106, 3, 101, '2026-05-02 10:00:00', 'Cancelled');

insert into Inventory (item_id, item_name, stock_quantity) values
(10, 'Khau trang y te N95', 1000),
(11, 'Gang tay vo trung', 500),
(12, 'Dung dich sat khuan', 200);

insert into Medicines (medicine_id, name, price, stock) values
(1, 'Amoxicillin 500mg', 15000, 100),
(2, 'Panadol Extra', 5000, 5);

insert into Patient_Invoices (patient_id, total_due) values
(1, 1500000.00),
(2, 0),
(3, 0);

insert into Products (name, price, stock) values
('May do huyet ap Omron', 850000.00, 20),
('May do duong huyet', 450000.00, 15);

insert into Services (service_id, name, price) values
(1, 'Sieu am o bung', 200000.00),
(2, 'Xet nghiem mau', 150000.00),
(3, 'Chup X-Quang', 250000.00);

insert into Wallets (patient_id, balance, status) values
(1, 500000.00, 'Active'),
(2, 50000.00, 'Active'),
(3, 1000000.00, 'Inactive');

/* PHÂN TÍCH & GIẢI PHÁP:
- Số lượng Trigger: 02 (before insert và before update) để chặn sớm các hành vi gây trùng lịch.
- Giải quyết Ngoại lệ 1: Lọc bỏ các bản ghi có status = 'Cancelled' khi đếm số ca trùng giờ.
- Giải quyết Ngoại lệ 2: Trong trigger update, thêm điều kiện appointment_id <> NEW.appointment_id để không tự đối soát trùng với chính nó.
- Logic xử lý: Truy vấn đếm số lượng bản ghi thỏa mãn đồng thời: cùng bác sĩ, cùng khung giờ, khác ID hiện tại và trạng thái không phải hủy. Nếu COUNT > 0 thì SIGNAL báo lỗi.
*/

delimiter //
create trigger trg_CheckDoubleBookingInsert
before insert on Appointments
for each row
begin
    if (select count(*) from Appointments 
        where doctor_id = NEW.doctor_id 
        and appointment_date = NEW.appointment_date 
        and status <> 'Cancelled') > 0 then
        signal sqlstate '45000' set message_text = 'Lỗi: Bác sĩ đã có lịch hẹn vào khung giờ này';
    end if;
end //
delimiter ;

delimiter //
create trigger trg_CheckDoubleBookingUpdate
before update on Appointments
for each row
begin
    if (select count(*) from Appointments 
        where doctor_id = NEW.doctor_id 
        and appointment_date = NEW.appointment_date 
        and status <> 'Cancelled'
        and appointment_id <> NEW.appointment_id) > 0 then
        signal sqlstate '45000' set message_text = 'Lỗi: Bác sĩ đã có lịch hẹn vào khung giờ này';
    end if;
end //
delimiter ;

insert into Appointments (appointment_id, patient_id, doctor_id, appointment_date, status) 
values (1, 1, 101, '2026-05-20 10:00:00', 'Pending');

insert into Appointments (appointment_id, patient_id, doctor_id, appointment_date, status) 
values (2, 2, 101, '2026-05-02 10:00:00', 'Pending');

update Appointments 
set status = 'Completed' 
where appointment_id = 104;

select * from Appointments;