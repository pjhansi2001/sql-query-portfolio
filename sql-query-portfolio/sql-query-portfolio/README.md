# 🗄️ SQL Query Portfolio

A collection of advanced SQL queries demonstrating real-world data analysis skills including **window functions, CTEs, stored procedures, query optimization**, and data transformation techniques.

## 📋 What's Included

| Category | Description |
|---|---|
| 📊 Analytics Queries | Rankings, aggregations, summary statistics |
| 🪟 Window Functions | RANK, LAG, PERCENT_RANK, NTILE, running totals |
| 🔗 CTEs | Common Table Expressions including recursive CTEs |
| ⚙️ Stored Procedures | PostgreSQL PL/pgSQL with validation and error handling |
| ⚡ Performance | Index strategy, EXPLAIN ANALYZE, partial indexes |
| 🧹 Data Cleaning | Normalization, deduplication, pivot tables |

## 🛠️ Databases Supported

- ✅ **PostgreSQL** (primary — all features)
- ✅ **MySQL** (analytics + basic queries)
- ✅ **Oracle** (analytics + stored procedures)
- ✅ **SQL Server** (with minor syntax adjustments)

## 🚀 Query Highlights

### Window Functions
```sql
-- GPA percentile ranking within each major
SELECT
    first_name, last_name, major, gpa,
    ROUND(PERCENT_RANK() OVER (PARTITION BY major ORDER BY gpa) * 100, 1) AS percentile_in_major,
    NTILE(4) OVER (PARTITION BY major ORDER BY gpa) AS quartile
FROM students;
```

### Recursive CTE — Org Hierarchy
```sql
WITH RECURSIVE org_hierarchy AS (
    SELECT employee_id, first_name, manager_id, 1 AS level
    FROM employees WHERE manager_id IS NULL
    UNION ALL
    SELECT e.employee_id, e.first_name, e.manager_id, oh.level + 1
    FROM employees e JOIN org_hierarchy oh ON e.manager_id = oh.employee_id
)
SELECT * FROM org_hierarchy ORDER BY level;
```

### Smart Indexing
```sql
-- Partial index for high-selectivity honors queries
CREATE INDEX CONCURRENTLY idx_honors_students
ON students(gpa, major) WHERE gpa >= 3.5;
```

## 📁 Files

```
sql-query-portfolio/
├── queries.sql          # All SQL queries with comments
├── schema.sql           # Table definitions and sample data
└── README.md
```

## 👩‍💻 Author

**Jhansi Pinninti** — Software Engineer  
[LinkedIn](https://www.linkedin.com/in/jhansi-pinninti-a3a35b36a/) | [Portfolio](https://pjhansi2001.github.io/jhansi-pinninti.github.io/)
