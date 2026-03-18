# 1) Cписок клиентов с непрерывной историей за год, 
# то есть каждый месяц на регулярной основе без пропусков за указанный годовой период.

WITH transactions AS (
    SELECT
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m') AS month_key
    FROM Transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
)

SELECT
    ID_client
FROM transactions
GROUP BY ID_client
HAVING COUNT(DISTINCT month_key) = 12
ORDER BY ID_client;

# средний чек за период с 01.06.2015 по 01.06.2016

SELECT 
ID_client,
ROUND(AVG(Sum_payment),2) AS avg_check
FROM Transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY ID_client;

# Cредняя сумма покупок за месяц.

SELECT 
ID_client,
ROUND(AVG(month_sum),2) AS avg_monthly_sum
FROM
(
    SELECT
    ID_client,
    DATE_FORMAT(date_new,'%Y-%m') AS month,
    SUM(Sum_payment) AS month_sum
    FROM Transactions
    WHERE date_new >= '2015-06-01'
    AND date_new < '2016-06-01'
    GROUP BY ID_client, month
) t
GROUP BY ID_client;

# Количество всех операций по клиенту за период.

SELECT 
ID_client,
COUNT(*) AS total_operations
FROM Transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY ID_client;

# Информация в разрезе месяцев:
# 1) средняя сумма чека в месяц

SELECT
DATE_FORMAT(date_new,'%Y-%m') AS month,
ROUND(AVG(Sum_payment),2) AS avg_check_month
FROM Transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY month
ORDER BY month;

# Cреднее количество операций в месяц

SELECT
ID_client,
ROUND(AVG(month_operations),2) AS avg_operations_month
FROM
(
    SELECT
    ID_client,
    DATE_FORMAT(date_new,'%Y-%m') AS month,
    COUNT(*) AS month_operations
    FROM Transactions
    WHERE date_new >= '2015-06-01'
    AND date_new < '2016-06-01'
    GROUP BY ID_client, month
) t
GROUP BY ID_client;

# Cреднее количество клиентов, которые совершали операции

SELECT
ROUND(AVG(month_clients),2) AS avg_clients_per_month
FROM
(
    SELECT
    DATE_FORMAT(date_new,'%Y-%m') AS month,
    COUNT(DISTINCT ID_client) AS month_clients
    FROM Transactions
    WHERE date_new >= '2015-06-01'
    AND date_new < '2016-06-01'
    GROUP BY month
) t;

# Долю от общего количества операций за год и долю в месяц от общей суммы операций

SELECT
ID_client,
COUNT(*) AS client_operations,
COUNT(*) / (SELECT COUNT(*) 
            FROM Transactions
            WHERE date_new >= '2015-06-01'
            AND date_new < '2016-06-01') AS share_of_year_operations
FROM Transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY ID_client;

# Долю в месяц от общей суммы операций
SELECT
ID_client,
DATE_FORMAT(date_new,'%Y-%m') AS month,
SUM(Sum_payment) AS client_month_sum,
SUM(Sum_payment) /
SUM(SUM(Sum_payment)) OVER (PARTITION BY DATE_FORMAT(date_new,'%Y-%m')) 
AS monthly_share
FROM Transactions
WHERE date_new >= '2015-06-01'
AND date_new < '2016-06-01'
GROUP BY ID_client, month
ORDER BY ID_client, month;

# вывести % соотношение M/F/NA в каждом месяце с их долей затрат

SELECT
DATE_FORMAT(t.date_new,'%Y-%m') AS month,
c.Gender,

COUNT(DISTINCT t.ID_client) /
SUM(COUNT(DISTINCT t.ID_client)) OVER (PARTITION BY DATE_FORMAT(t.date_new,'%Y-%m')) 
AS gender_percent,

SUM(t.Sum_payment) /
SUM(SUM(t.Sum_payment)) OVER (PARTITION BY DATE_FORMAT(t.date_new,'%Y-%m')) 
AS spending_share

FROM Transactions t
JOIN customers c
ON t.ID_client = c.ID_client

WHERE t.date_new >= '2015-06-01'
AND t.date_new < '2016-06-01'

GROUP BY month, c.Gender
ORDER BY month, c.Gender;

# 3. возрастные группы клиентов с шагом 10 лет и отдельно клиентов, 
# у которых нет данной информации, с параметрами сумма и количество операций за весь период

SELECT 
CASE
    WHEN c.Age IS NULL THEN 'No Age'
    WHEN c.Age BETWEEN 0 AND 9 THEN '0-9'
    WHEN c.Age BETWEEN 10 AND 19 THEN '10-19'
    WHEN c.Age BETWEEN 20 AND 29 THEN '20-29'
    WHEN c.Age BETWEEN 30 AND 39 THEN '30-39'
    WHEN c.Age BETWEEN 40 AND 49 THEN '40-49'
    WHEN c.Age BETWEEN 50 AND 59 THEN '50-59'
    WHEN c.Age BETWEEN 60 AND 69 THEN '60-69'
    WHEN c.Age BETWEEN 70 AND 79 THEN '70-79'
    ELSE '80+'
END AS age_group,
    ROUND(SUM(t.Sum_payment), 2) AS total_sum,
    COUNT(*) AS total_operations
FROM Transactions t
JOIN customers c
    ON t.ID_client = c.ID_client
WHERE t.date_new >= '2015-06-01'
  AND t.date_new < '2016-06-01'
GROUP BY age_group
ORDER BY age_group;

# поквартально - средние показатели и %
SELECT
    q.quarter_key,
    q.age_group,
    q.avg_check,
    q.operations_cnt,
    q.total_sum,
    q.clients_cnt,
    ROUND(q.total_sum * 100 / qt.quarter_sum, 2) AS pct_of_quarter_sum,
    ROUND(q.operations_cnt * 100 / qt.quarter_operations, 2) AS pct_of_quarter_operations
FROM
(
    SELECT
        CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) AS quarter_key,
        CASE
            WHEN c.Age IS NULL THEN 'No Age'
            WHEN c.Age BETWEEN 0 AND 9 THEN '0-9'
            WHEN c.Age BETWEEN 10 AND 19 THEN '10-19'
            WHEN c.Age BETWEEN 20 AND 29 THEN '20-29'
            WHEN c.Age BETWEEN 30 AND 39 THEN '30-39'
            WHEN c.Age BETWEEN 40 AND 49 THEN '40-49'
            WHEN c.Age BETWEEN 50 AND 59 THEN '50-59'
            WHEN c.Age BETWEEN 60 AND 69 THEN '60-69'
            WHEN c.Age BETWEEN 70 AND 79 THEN '70-79'
            ELSE '80+'
        END AS age_group,
        ROUND(AVG(t.Sum_payment), 2) AS avg_check,
        COUNT(*) AS operations_cnt,
        ROUND(SUM(t.Sum_payment), 2) AS total_sum,
        COUNT(DISTINCT t.ID_client) AS clients_cnt
    FROM Transactions t
    JOIN customers c
        ON t.ID_client = c.ID_client
    WHERE t.date_new >= '2015-06-01'
      AND t.date_new < '2016-06-01'
    GROUP BY
        CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)),
        CASE
            WHEN c.Age IS NULL THEN 'No Age'
            WHEN c.Age BETWEEN 0 AND 9 THEN '0-9'
            WHEN c.Age BETWEEN 10 AND 19 THEN '10-19'
            WHEN c.Age BETWEEN 20 AND 29 THEN '20-29'
            WHEN c.Age BETWEEN 30 AND 39 THEN '30-39'
            WHEN c.Age BETWEEN 40 AND 49 THEN '40-49'
            WHEN c.Age BETWEEN 50 AND 59 THEN '50-59'
            WHEN c.Age BETWEEN 60 AND 69 THEN '60-69'
            WHEN c.Age BETWEEN 70 AND 79 THEN '70-79'
            ELSE '80+'
        END
) q
JOIN
(
    SELECT
        CONCAT(YEAR(date_new), '-Q', QUARTER(date_new)) AS quarter_key,
        SUM(Sum_payment) AS quarter_sum,
        COUNT(*) AS quarter_operations
    FROM Transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY CONCAT(YEAR(date_new), '-Q', QUARTER(date_new))
) qt
    ON q.quarter_key = qt.quarter_key
ORDER BY q.quarter_key, q.age_group;


