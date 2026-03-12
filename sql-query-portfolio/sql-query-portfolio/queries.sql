-- ============================================================
-- SQL Query Portfolio
-- Author: Jhansi Pinninti
-- Description: Advanced SQL queries demonstrating data analysis,
-- window functions, CTEs, stored procedures, and optimization
-- ============================================================

-- ============================================================
-- 1. STUDENT ANALYTICS QUERIES
-- ============================================================

-- Top 10 students by GPA with rank
SELECT
    RANK() OVER (ORDER BY gpa DESC) AS rank,
    first_name,
    last_name,
    major,
    gpa,
    ROUND(gpa - AVG(gpa) OVER(), 2) AS gpa_vs_average
FROM students
ORDER BY gpa DESC
LIMIT 10;

-- Major performance summary with enrollment trends
SELECT
    major,
    COUNT(*) AS total_students,
    ROUND(AVG(gpa), 2) AS avg_gpa,
    ROUND(MIN(gpa), 2) AS min_gpa,
    ROUND(MAX(gpa), 2) AS max_gpa,
    COUNT(CASE WHEN gpa >= 3.5 THEN 1 END) AS honors_count,
    ROUND(COUNT(CASE WHEN gpa >= 3.5 THEN 1 END) * 100.0 / COUNT(*), 1) AS honors_percentage
FROM students
GROUP BY major
ORDER BY avg_gpa DESC;

-- ============================================================
-- 2. WINDOW FUNCTIONS
-- ============================================================

-- Running total of enrollments per month
SELECT
    DATE_TRUNC('month', enrollment_date) AS month,
    COUNT(*) AS new_enrollments,
    SUM(COUNT(*)) OVER (ORDER BY DATE_TRUNC('month', enrollment_date)) AS running_total
FROM students
GROUP BY DATE_TRUNC('month', enrollment_date)
ORDER BY month;

-- GPA percentile ranking within each major
SELECT
    first_name,
    last_name,
    major,
    gpa,
    ROUND(PERCENT_RANK() OVER (PARTITION BY major ORDER BY gpa) * 100, 1) AS percentile_in_major,
    NTILE(4) OVER (PARTITION BY major ORDER BY gpa) AS quartile
FROM students
ORDER BY major, gpa DESC;

-- Compare each student's GPA to the previous enrollment
SELECT
    student_id,
    first_name,
    last_name,
    enrollment_date,
    gpa,
    LAG(gpa) OVER (ORDER BY enrollment_date) AS prev_student_gpa,
    ROUND(gpa - LAG(gpa) OVER (ORDER BY enrollment_date), 2) AS gpa_diff
FROM students
ORDER BY enrollment_date;

-- ============================================================
-- 3. COMMON TABLE EXPRESSIONS (CTEs)
-- ============================================================

-- Find students who are above average in their major
WITH major_averages AS (
    SELECT
        major,
        AVG(gpa) AS avg_gpa,
        STDDEV(gpa) AS stddev_gpa
    FROM students
    GROUP BY major
),
above_average_students AS (
    SELECT
        s.student_id,
        s.first_name,
        s.last_name,
        s.major,
        s.gpa,
        ma.avg_gpa,
        ROUND((s.gpa - ma.avg_gpa) / NULLIF(ma.stddev_gpa, 0), 2) AS z_score
    FROM students s
    JOIN major_averages ma ON s.major = ma.major
    WHERE s.gpa > ma.avg_gpa
)
SELECT * FROM above_average_students
ORDER BY z_score DESC;

-- Recursive CTE: Organizational hierarchy
WITH RECURSIVE org_hierarchy AS (
    -- Base case: top-level managers
    SELECT
        employee_id,
        first_name,
        last_name,
        manager_id,
        department,
        1 AS level,
        first_name || ' ' || last_name AS path
    FROM employees
    WHERE manager_id IS NULL

    UNION ALL

    -- Recursive case: employees with managers
    SELECT
        e.employee_id,
        e.first_name,
        e.last_name,
        e.manager_id,
        e.department,
        oh.level + 1,
        oh.path || ' > ' || e.first_name || ' ' || e.last_name
    FROM employees e
    JOIN org_hierarchy oh ON e.manager_id = oh.employee_id
)
SELECT
    REPEAT('  ', level - 1) || first_name || ' ' || last_name AS hierarchy,
    department,
    level,
    path
FROM org_hierarchy
ORDER BY path;

-- ============================================================
-- 4. STORED PROCEDURES (PostgreSQL)
-- ============================================================

-- Procedure to enroll a student and check for duplicates
CREATE OR REPLACE PROCEDURE enroll_student(
    p_first_name VARCHAR,
    p_last_name VARCHAR,
    p_email VARCHAR,
    p_major VARCHAR,
    p_gpa DECIMAL(3,2)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_student_count INT;
BEGIN
    -- Check for duplicate email
    SELECT COUNT(*) INTO v_student_count
    FROM students WHERE email = p_email;

    IF v_student_count > 0 THEN
        RAISE EXCEPTION 'Student with email % already exists', p_email;
    END IF;

    -- Validate GPA range
    IF p_gpa < 0.0 OR p_gpa > 4.0 THEN
        RAISE EXCEPTION 'GPA must be between 0.0 and 4.0. Received: %', p_gpa;
    END IF;

    -- Insert the new student
    INSERT INTO students (first_name, last_name, email, major, gpa, enrollment_date)
    VALUES (p_first_name, p_last_name, p_email, p_major, p_gpa, CURRENT_DATE);

    RAISE NOTICE 'Student % % enrolled successfully in %', p_first_name, p_last_name, p_major;

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
$$;

-- ============================================================
-- 5. PERFORMANCE OPTIMIZATION
-- ============================================================

-- Indexes for common query patterns
CREATE INDEX CONCURRENTLY idx_students_major ON students(major);
CREATE INDEX CONCURRENTLY idx_students_gpa ON students(gpa DESC);
CREATE INDEX CONCURRENTLY idx_students_email ON students(email);
CREATE INDEX CONCURRENTLY idx_students_enrollment ON students(enrollment_date DESC);

-- Composite index for major + GPA queries
CREATE INDEX CONCURRENTLY idx_students_major_gpa ON students(major, gpa DESC);

-- Partial index for honors students only (high-selectivity)
CREATE INDEX CONCURRENTLY idx_honors_students ON students(gpa, major)
WHERE gpa >= 3.5;

-- Query with EXPLAIN ANALYZE to verify index usage
EXPLAIN ANALYZE
SELECT first_name, last_name, gpa
FROM students
WHERE major = 'Information Technology'
  AND gpa >= 3.5
ORDER BY gpa DESC;

-- ============================================================
-- 6. DATA CLEANING & TRANSFORMATION
-- ============================================================

-- Normalize email addresses to lowercase
UPDATE students
SET email = LOWER(TRIM(email))
WHERE email != LOWER(TRIM(email));

-- Find and report duplicate emails
SELECT
    email,
    COUNT(*) AS duplicate_count,
    STRING_AGG(first_name || ' ' || last_name, ', ') AS student_names
FROM students
GROUP BY email
HAVING COUNT(*) > 1
ORDER BY duplicate_count DESC;

-- Monthly enrollment report pivot
SELECT
    major,
    SUM(CASE WHEN EXTRACT(MONTH FROM enrollment_date) = 1 THEN 1 ELSE 0 END) AS jan,
    SUM(CASE WHEN EXTRACT(MONTH FROM enrollment_date) = 2 THEN 1 ELSE 0 END) AS feb,
    SUM(CASE WHEN EXTRACT(MONTH FROM enrollment_date) = 3 THEN 1 ELSE 0 END) AS mar,
    SUM(CASE WHEN EXTRACT(MONTH FROM enrollment_date) = 4 THEN 1 ELSE 0 END) AS apr,
    SUM(CASE WHEN EXTRACT(MONTH FROM enrollment_date) = 8 THEN 1 ELSE 0 END) AS aug,
    SUM(CASE WHEN EXTRACT(MONTH FROM enrollment_date) = 9 THEN 1 ELSE 0 END) AS sep,
    COUNT(*) AS total
FROM students
GROUP BY major
ORDER BY total DESC;
