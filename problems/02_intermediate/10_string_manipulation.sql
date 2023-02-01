-- ============================================
-- Problem 10: String Manipulation
-- Difficulty: Medium
-- Topics: CONCAT, SUBSTRING, REGEXP, SPLIT_PART, string aggregation
-- ============================================

-- PROBLEM 10a:
-- Parse customer emails to extract the domain and analyze which email
-- providers are most common. Show provider, count, and percentage.

-- SCHEMA REFERENCE:
-- customers(customer_id, first_name, last_name, email, ...)

-- HINT:
-- Use SPLIT_PART to extract the domain from email addresses.
-- Or use SUBSTRING with a pattern.

-- SOLUTION:
SELECT
    SPLIT_PART(email, '@', 2) AS email_domain,
    COUNT(*) AS customer_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS percentage
FROM customers
GROUP BY SPLIT_PART(email, '@', 2)
ORDER BY customer_count DESC;

-- EXPLANATION:
-- SPLIT_PART(string, delimiter, field_number) splits a string and returns the Nth part.
-- SPLIT_PART(email, '@', 2) returns everything after the @.
-- SUM(COUNT(*)) OVER () uses a window function to get the grand total for percentage calc.
-- Alternative: SUBSTRING(email FROM '@(.+)$') uses a regex to capture the domain.


-- ============================================

-- PROBLEM 10b:
-- Create a standardized display name for each employee in the format:
-- "LAST, First M." where M is the first letter of their last name
-- (simulating a middle initial). Also create a username from their email.

-- HINT:
-- Use UPPER, LOWER, LEFT, SUBSTRING, and string concatenation.

-- SOLUTION:
SELECT
    UPPER(last_name) || ', ' || INITCAP(first_name) || ' ' || LEFT(last_name, 1) || '.' AS display_name,
    SPLIT_PART(email, '@', 1) AS username,
    LOWER(LEFT(first_name, 1) || last_name) AS generated_username,
    LENGTH(first_name || last_name) AS name_length,
    REPLACE(LOWER(first_name || '.' || last_name), '''', '') AS clean_email_prefix
FROM employees
ORDER BY last_name, first_name;

-- EXPLANATION:
-- UPPER/LOWER change case. INITCAP capitalizes the first letter of each word.
-- LEFT(string, n) returns the first n characters.
-- REPLACE removes or substitutes characters (handling names like O'Brien).
-- LENGTH returns the character count of a string.


-- ============================================

-- PROBLEM 10c:
-- Aggregate product names by category into a comma-separated list.
-- Also find the longest and shortest product name per category.

-- HINT:
-- STRING_AGG concatenates values with a delimiter.
-- Use LENGTH for name comparisons.

-- SOLUTION:
SELECT
    cat.name AS category,
    COUNT(p.product_id) AS product_count,
    STRING_AGG(p.name, ', ' ORDER BY p.name) AS product_list,
    MAX(p.name) FILTER (WHERE LENGTH(p.name) = (
        SELECT MAX(LENGTH(p2.name))
        FROM products p2
        WHERE p2.category_id = cat.category_id
    )) AS longest_name,
    MIN(LENGTH(p.name)) AS shortest_name_length,
    MAX(LENGTH(p.name)) AS longest_name_length
FROM categories cat
INNER JOIN products p ON cat.category_id = p.category_id
WHERE p.is_active = TRUE
GROUP BY cat.category_id, cat.name
ORDER BY product_count DESC;

-- EXPLANATION:
-- STRING_AGG(expression, delimiter ORDER BY ...) concatenates values into one string.
-- It's PostgreSQL's version of GROUP_CONCAT (MySQL) or LISTAGG (Oracle).
-- The ORDER BY inside STRING_AGG controls the concatenation order.
-- FILTER (WHERE ...) is PostgreSQL-specific syntax for conditional aggregation,
-- cleaner than CASE WHEN inside the aggregate function.


-- ============================================

-- PROBLEM 10d:
-- Use regex to find customers whose phone numbers don't match the
-- expected format (555-XXXX). Also extract area code if present.

-- HINT:
-- PostgreSQL uses ~ for regex matching. ~* for case-insensitive.

-- SOLUTION:
SELECT
    first_name || ' ' || last_name AS customer,
    phone,
    phone ~ '^\d{3}-\d{4}$' AS matches_format,
    CASE
        WHEN phone ~ '^\d{3}-\d{3}-\d{4}$'
        THEN SUBSTRING(phone FROM '^(\d{3})')
        ELSE NULL
    END AS area_code,
    REGEXP_REPLACE(phone, '[^0-9]', '', 'g') AS digits_only
FROM customers
WHERE phone IS NOT NULL
  AND phone !~ '^\d{3}-\d{4}$'  -- find non-matching phones
ORDER BY customer
LIMIT 20;

-- EXPLANATION:
-- ~ is the regex match operator (returns boolean).
-- !~ is the negated regex match (does NOT match).
-- SUBSTRING(string FROM pattern) extracts the first regex capture group.
-- REGEXP_REPLACE with 'g' flag replaces all occurrences (global).
-- These functions are essential for data cleaning and validation.
