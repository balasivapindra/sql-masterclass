# SQL Masterclass -- 50+ Problems from Basics to Advanced

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-15-336791?logo=postgresql&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-Educational-blue)
![AWS Athena](https://img.shields.io/badge/AWS-Athena-FF9900?logo=amazon-aws&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)
![Problems](https://img.shields.io/badge/Problems-50%2B-brightgreen)

A comprehensive SQL curriculum with **50+ hands-on problems** covering everything from basic SELECT statements to real-world data engineering scenarios. Each problem includes a clear statement, hints, a complete solution, and a detailed explanation.

Built for PostgreSQL 15. Practice locally with Docker or deploy to AWS RDS.

---

## Table of Contents

- [Setup](#setup)
- [How to Use](#how-to-use)
- [Problem Sections](#problem-sections)
  - [01 Basics](#01-basics-beginner) (Beginner)
  - [02 Intermediate](#02-intermediate-intermediate) (Intermediate)
  - [03 Window Functions](#03-window-functions-intermediate--advanced) (Intermediate / Advanced)
  - [04 CTEs and Recursion](#04-ctes-and-recursion-intermediate--advanced) (Intermediate / Advanced)
  - [05 Advanced](#05-advanced-advanced) (Advanced)
  - [06 Optimization](#06-optimization-advanced) (Advanced)
  - [07 Real-World Scenarios](#07-real-world-scenarios-advanced) (Advanced)
- [Database Schema](#database-schema)
- [Infrastructure](#infrastructure)
- [Reference Docs](#reference-docs)

---

## Setup

### Option 1: Docker (Recommended)

```bash
cd setup/
docker compose up -d

# Connect to the database
psql -h localhost -p 5432 -U student -d masterclass
# Password: sqlmaster2023

# Or use pgAdmin at http://localhost:8080
# Email: admin@sqlmasterclass.com / Password: admin
```

### Option 2: AWS RDS

```bash
cd infra/terraform/
terraform init
terraform apply -var="db_password=YourSecurePassword"

# Connect using the output endpoint
psql -h <rds-endpoint> -p 5432 -U masterclass -d masterclass
```

### Option 3: Existing PostgreSQL

```bash
psql -h your-host -U your-user -d your-db -f setup/create_tables.sql
psql -h your-host -U your-user -d your-db -f setup/seed_data.sql
```

---

## How to Use

Each `.sql` file follows this format:

```sql
-- PROBLEM:    Clear statement with expected output
-- HINT:       A nudge in the right direction
-- SOLUTION:   Complete SQL with inline comments
-- EXPLANATION: Why this works, alternatives, complexity
```

**Recommended workflow:**

1. Read only the **PROBLEM** section
2. Write your own query and test it
3. If stuck, read the **HINT**
4. Compare your solution to the provided **SOLUTION**
5. Read the **EXPLANATION** to learn trade-offs and alternatives
6. Move to the next problem

Problems are ordered by difficulty and build on previous concepts.

---

## Problem Sections

### 01 Basics `Beginner`

| # | Problem | Topics |
|---|---------|--------|
| 1 | [SELECT and Filtering](problems/01_basics/01_select_filtering.sql) | WHERE, AND/OR, IN, BETWEEN, LIKE, IS NULL |
| 2 | [Introduction to JOINs](problems/01_basics/02_joins_intro.sql) | INNER, LEFT, RIGHT, FULL OUTER JOIN |
| 3 | [Aggregations](problems/01_basics/03_aggregations.sql) | GROUP BY, HAVING, COUNT, SUM, AVG |
| 4 | [Subqueries](problems/01_basics/04_subqueries.sql) | Scalar, IN, EXISTS, derived tables |
| 5 | [Set Operations](problems/01_basics/05_set_operations.sql) | UNION, INTERSECT, EXCEPT |

### 02 Intermediate `Intermediate`

| # | Problem | Topics |
|---|---------|--------|
| 6 | [Complex Joins](problems/02_intermediate/06_complex_joins.sql) | Self-joins, cross joins, anti-joins |
| 7 | [Correlated Subqueries](problems/02_intermediate/07_correlated_subqueries.sql) | Correlated subqueries, LATERAL |
| 8 | [CASE Expressions](problems/02_intermediate/08_case_expressions.sql) | Conditional logic, pivot with CASE |
| 9 | [Date Functions](problems/02_intermediate/09_date_functions.sql) | DATE_TRUNC, EXTRACT, AGE, INTERVAL |
| 10 | [String Manipulation](problems/02_intermediate/10_string_manipulation.sql) | SPLIT_PART, REGEXP, STRING_AGG |

### 03 Window Functions `Intermediate / Advanced`

| # | Problem | Topics |
|---|---------|--------|
| 11 | [ROW_NUMBER and RANK](problems/03_window_functions/11_row_number_rank.sql) | ROW_NUMBER, RANK, DENSE_RANK |
| 12 | [LEAD and LAG](problems/03_window_functions/12_lead_lag.sql) | Consecutive row comparison, gap analysis |
| 13 | [Running Totals](problems/03_window_functions/13_running_totals.sql) | Cumulative SUM, frame specifications |
| 14 | [Moving Averages](problems/03_window_functions/14_moving_averages.sql) | AVG OVER, trailing/centered windows |
| 15 | [NTILE and Percentiles](problems/03_window_functions/15_ntile_percentiles.sql) | NTILE, PERCENT_RANK, PERCENTILE_CONT |
| 16 | [FIRST_VALUE / LAST_VALUE](problems/03_window_functions/16_first_last_value.sql) | FIRST_VALUE, LAST_VALUE, NTH_VALUE |
| 17 | [PARTITION BY Patterns](problems/03_window_functions/17_partition_by_patterns.sql) | Multiple partitions, gaps and islands |

### 04 CTEs and Recursion `Intermediate / Advanced`

| # | Problem | Topics |
|---|---------|--------|
| 18 | [Basic CTEs](problems/04_cte_recursive/18_basic_ctes.sql) | WITH clause, multi-step queries |
| 19 | [Multiple CTEs](problems/04_cte_recursive/19_multiple_ctes.sql) | CTE chaining, dashboards, funnels |
| 20 | [Recursive Hierarchy](problems/04_cte_recursive/20_recursive_hierarchy.sql) | Org charts, category trees, cost rollup |
| 21 | [Recursive Dates](problems/04_cte_recursive/21_recursive_dates.sql) | Date generation, gap filling, calendars |
| 22 | [CTE vs Subquery](problems/04_cte_recursive/22_cte_vs_subquery.sql) | MATERIALIZED, performance trade-offs |

### 05 Advanced `Advanced`

| # | Problem | Topics |
|---|---------|--------|
| 23 | [Pivot and Unpivot](problems/05_advanced/23_pivot_unpivot.sql) | Conditional aggregation, CROSSTAB |
| 24 | [LATERAL Joins](problems/05_advanced/24_lateral_joins.sql) | Top-N per group, correlated FROM |
| 25 | [GROUPING SETS](problems/05_advanced/25_grouping_sets.sql) | GROUPING SETS, CUBE, ROLLUP |
| 26 | [MERGE / UPSERT](problems/05_advanced/26_merge_upsert.sql) | ON CONFLICT, conditional upserts |
| 27 | [JSON Functions](problems/05_advanced/27_json_functions.sql) | JSONB operators, json_agg, extraction |
| 28 | [Array Operations](problems/05_advanced/28_array_operations.sql) | UNNEST, array_agg, @>, && operators |
| 29 | [Materialized Views](problems/05_advanced/29_materialized_views.sql) | CREATE, REFRESH, CONCURRENTLY |

### 06 Optimization `Advanced`

| # | Problem | Topics |
|---|---------|--------|
| 30 | [EXPLAIN Plans](problems/06_optimization/30_explain_plans.sql) | EXPLAIN ANALYZE, scan types, costs |
| 31 | [Index Strategies](problems/06_optimization/31_index_strategies.sql) | B-tree, composite, partial, covering |
| 32 | [Query Rewriting](problems/06_optimization/32_query_rewriting.sql) | Anti-patterns, sargability, refactoring |
| 33 | [Partitioning](problems/06_optimization/33_partitioning.sql) | Range, list, hash partitioning |
| 34 | [Statistics and Hints](problems/06_optimization/34_statistics_hints.sql) | ANALYZE, pg_stats, extended statistics |

### 07 Real-World Scenarios `Advanced`

| # | Problem | Topics |
|---|---------|--------|
| 35 | [Revenue Reporting](problems/07_real_world/35_revenue_reporting.sql) | MoM/YoY growth, Pareto analysis |
| 36 | [User Retention](problems/07_real_world/36_user_retention.sql) | Cohort retention, retention triangle |
| 37 | [Funnel Analysis](problems/07_real_world/37_funnel_analysis.sql) | Conversion funnels, drop-off rates |
| 38 | [Session Analysis](problems/07_real_world/38_session_analysis.sql) | Bounce rate, sessionization |
| 39 | [Inventory Management](problems/07_real_world/39_inventory_management.sql) | ABC analysis, reorder points, turnover |
| 40 | [Customer Segmentation](problems/07_real_world/40_customer_segmentation.sql) | RFM analysis, behavioral segments |
| 41 | [Time Series Gaps](problems/07_real_world/41_time_series_gaps.sql) | Gap detection, missing data |
| 42 | [Ranking Leaderboards](problems/07_real_world/42_ranking_leaderboards.sql) | Dynamic rankings, rank changes |
| 43 | [A/B Test Analysis](problems/07_real_world/43_ab_test_analysis.sql) | Statistical significance, z-scores |
| 44 | [Fraud Detection](problems/07_real_world/44_fraud_detection.sql) | Anomaly detection, velocity checks |
| 45 | [Supply Chain Metrics](problems/07_real_world/45_supply_chain_metrics.sql) | Lead times, supplier reliability |
| 46 | [Cohort Retention](problems/07_real_world/46_cohort_retention.sql) | LTV estimation, cohort curves |
| 47 | [Marketplace Matching](problems/07_real_world/47_marketplace_matching.sql) | Collaborative filtering, recommendations |
| 48 | [Event Sequence](problems/07_real_world/48_event_sequence.sql) | Path analysis, navigation patterns |
| 49 | [Data Quality Checks](problems/07_real_world/49_data_quality_checks.sql) | Validation framework, profiling |
| 50 | [Interview Questions](problems/07_real_world/50_interview_questions.sql) | 10 classic SQL interview problems |

---

## Database Schema

The practice database models an e-commerce platform:

```
departments ──< employees (self-referencing: manager_id)
categories (self-referencing: parent_id) ──< products
customers ──< orders ──< order_items >── products
customers ──< sessions ──< page_events (JSONB event_data)
ab_tests ──< ab_test_assignments >── customers
suppliers ──< shipments >── orders
products ──< inventory_logs
```

**Tables and approximate row counts:**

| Table | Rows | Description |
|-------|------|-------------|
| departments | 8 | Company departments |
| employees | 60 | Employees with org hierarchy |
| categories | 15 | Product categories (hierarchical) |
| products | 80 | Products with pricing |
| customers | 200+ | Customer profiles |
| orders | 500 | Orders with status tracking |
| order_items | 1200 | Line items per order |
| sessions | 400 | Web/mobile sessions |
| page_events | 2000 | Clickstream data (JSONB) |
| ab_tests | 5 | A/B test definitions |
| ab_test_assignments | 300 | Test variant assignments |
| suppliers | 10 | Supplier profiles |
| inventory_logs | 400 | Stock change events |
| shipments | 350 | Order shipments |

---

## Infrastructure

The `infra/terraform/` directory provisions:

- **RDS PostgreSQL 15** (db.t3.micro) with Performance Insights
- **Athena Workgroup** with S3 results bucket and cost controls
- VPC, subnets, and security groups
- IAM roles for Athena access

---

## Reference Docs

- [SQL Cheatsheet](docs/sql_cheatsheet.md) -- Quick syntax reference for PostgreSQL
- [Optimization Guide](docs/optimization_guide.md) -- EXPLAIN plans, indexes, and anti-patterns

---

## License

MIT

<!-- updated -->
