CREATE TABLE employee1 (
   emp_id INT PRIMARY KEY,
   emp_name VARCHAR(50),
   emp_address VARCHAR(100),
   emp_email VARCHAR(100),
   emp_mobile_no VARCHAR(12),
   dep_name VARCHAR(100)  
);

-- Insert employee data
INSERT INTO employee1 (emp_id, emp_name, emp_address, emp_email, emp_mobile_no, dep_name)
VALUES 
(101, 'Samruddhi Dattawadkar', 'Gadhinglaj', 'samruddhi75@gmail.com', '9876543210', 'HR'),
(102, 'Rajesh patil', 'sangali', 'rajesh@gmail.com', '9876545810', 'Finance'),
(103, 'Ramraj Mane', 'satara', 'ramraj@gmail.com', '8876543210', 'UI/UX'),
(104, 'kanika patil', 'pune', 'kanika895@gmail.com', '9876643210', 'Marketing'),
(105, 'Radhika chavan', 'Kine', 'radhika@gmail.com', '9876543210', 'Jr. Developer'),
(106, 'Amisha Deshpande', 'Gadhinglaj', 'amish75@gmail.com', '8796543210', 'Senior Developer');

-- View employee table
SELECT * FROM employee1;

-- Create attendance table
CREATE TABLE attendance1 (
    attendance_id int PRIMARY KEY,
    emp_id INT,
    attendance_date DATE,
    in_time TIME,
    out_time TIME,
    FOREIGN KEY (emp_id) REFERENCES employee1(emp_id)
);

-- Load data from CSV (ensure file path is correct for your OS)
COPY attendance1(attendance_id ,emp_id, attendance_date, in_time, out_time)
FROM 'F:/demo/employee_attendance_final.csv'
DELIMITER ',' CSV HEADER;

-- View attendance data
SELECT * FROM attendance1;

WITH daily_summary AS (
    SELECT
        emp_id,
        attendance_date,
        ROUND(EXTRACT(EPOCH FROM (out_time - in_time)) / 3600.0, 2) AS total_hours,
        CASE
            WHEN EXTRACT(EPOCH FROM (out_time - in_time)) / 3600.0 >= 6.5 THEN 'Full Day'
            WHEN EXTRACT(EPOCH FROM (out_time - in_time)) / 3600.0 >= 4 THEN 'Half Day'
            ELSE 'Absent'
        END AS day_status
    FROM attendance1
),
weekly_summary AS (
    SELECT
        emp_id,
        DATE_TRUNC('week', attendance_date)::date AS week_start,
        SUM(total_hours) AS weekly_hours,
        CASE
            WHEN SUM(total_hours) >= 35 THEN 'Completely Worked'
            ELSE 'Underworked'
        END AS week_status
    FROM daily_summary
    GROUP BY emp_id, DATE_TRUNC('week', attendance_date)
),
monthly_summary AS (
    SELECT
        emp_id,
        COUNT(DISTINCT attendance_date) FILTER (WHERE day_status IN ('Full Day', 'Half Day')) AS attended_days,
        COUNT(DISTINCT attendance_date) AS total_days,
        ROUND(
            COUNT(DISTINCT attendance_date) FILTER (WHERE day_status IN ('Full Day', 'Half Day'))::DECIMAL
            / COUNT(DISTINCT attendance_date) * 100, 2
        ) AS attendance_percentage,
        CASE
            WHEN (
                COUNT(DISTINCT attendance_date) FILTER (WHERE day_status IN ('Full Day', 'Half Day'))::DECIMAL
                / COUNT(DISTINCT attendance_date)
            ) >= 0.90 THEN 'No Fine'
            ELSE 'Fine Applied'
        END AS fine_status
    FROM daily_summary
    GROUP BY emp_id
)
SELECT 
    e.emp_id,
    e.emp_name,
    d.attendance_date,
    d.total_hours,
    d.day_status,
    w.week_start,
    w.weekly_hours,
    w.week_status,
    m.attendance_percentage,
    m.fine_status
FROM daily_summary d
JOIN employee1 e ON d.emp_id = e.emp_id
JOIN weekly_summary w 
  ON d.emp_id = w.emp_id 
 AND d.attendance_date >= w.week_start 
 AND d.attendance_date < w.week_start + INTERVAL '7 days'
JOIN monthly_summary m 
  ON d.emp_id = m.emp_id
ORDER BY e.emp_id, d.attendance_date;

--find monthly data
WITH daily_summary AS (
    SELECT
        emp_id,
        attendance_date,
        CASE
            WHEN EXTRACT(EPOCH FROM (out_time - in_time)) / 3600.0 >= 6.5 THEN 'Full Day'
            WHEN EXTRACT(EPOCH FROM (out_time - in_time)) / 3600.0 >= 4 THEN 'Half Day'
            ELSE 'Absent'
        END AS day_status
    FROM attendance1
),
monthly_summary AS (
    SELECT
        emp_id,
        COUNT(*) FILTER (WHERE day_status IN ('Full Day', 'Half Day')) AS attended_days,
        COUNT(*) AS total_days,
        ROUND(
            COUNT(*) FILTER (WHERE day_status IN ('Full Day', 'Half Day'))::DECIMAL 
            / COUNT(*) * 100, 2
        ) AS attendance_percentage,
        CASE
            WHEN COUNT(*) FILTER (WHERE day_status IN ('Full Day', 'Half Day'))::DECIMAL / COUNT(*) >= 0.90 
            THEN 'No Fine'
            ELSE 'Fine Applied'
        END AS fine_status
    FROM daily_summary
    GROUP BY emp_id
)
SELECT 
    e.emp_id,
    e.emp_name,
    m.attendance_percentage,
    m.fine_status
FROM monthly_summary m
JOIN employee1 e ON e.emp_id = m.emp_id
ORDER BY e.emp_id;

-- working days
WITH daily_summary AS (
    SELECT
        emp_id,
        CASE
            WHEN EXTRACT(EPOCH FROM (out_time - in_time)) / 3600.0 >= 6.5 THEN 'Full Day'
            WHEN EXTRACT(EPOCH FROM (out_time - in_time)) / 3600.0 >= 4 THEN 'Half Day'
            ELSE 'Absent'
        END AS day_status
    FROM attendance1
),
working_days AS (
    SELECT
        emp_id,
        COUNT(*) FILTER (WHERE day_status = 'Full Day') AS full_days,
        COUNT(*) FILTER (WHERE day_status = 'Half Day') AS half_days,
        COUNT(*) FILTER (WHERE day_status = 'Absent') AS absent_days
    FROM daily_summary
    GROUP BY emp_id
)
SELECT 
    e.emp_id,
    e.emp_name,
    w.full_days,
    w.half_days,
    w.absent_days,
    w.full_days + (w.half_days / 2) AS total_working_days
FROM employee1 e
LEFT JOIN working_days w ON e.emp_id = w.emp_id
ORDER BY e.emp_id;

