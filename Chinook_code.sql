use chinook;
-- **********************************Objective Questions*******************************

-- 1. Does any table have missing values or duplicates? If yes how would you handle it ?

-- customer Table
-- Replace NULL company with 'N/A'
SELECT *
FROM customer
WHERE company IS NULL;

UPDATE customer
SET company = 'N/A'
WHERE company IS NULL;

-- Replace NULL fax with 'N/A'
UPDATE customer
SET fax = 'N/A'
WHERE fax IS NULL;

-- Replace NULL state with 'Unknown'
UPDATE customer
SET state = 'Unknown'
WHERE state IS NULL;

-- Replace missing postal_code with '00000'
UPDATE customer
SET postal_code = '00000'
WHERE postal_code IS NULL;

-- Replace missing phone with 'Missing'
UPDATE customer
SET phone = 'Missing'
WHERE phone IS NULL;

-- Now we are checking for duplicates
SELECT email, COUNT(*) AS cnt
FROM customer
GROUP BY email
HAVING COUNT(*) > 1;

SELECT phone, COUNT(*) AS cnt
FROM customer
WHERE phone IS NOT NULL
GROUP BY phone
HAVING COUNT(*) > 1;

SELECT first_name, last_name, city, COUNT(*) AS cnt
FROM customer
GROUP BY first_name, last_name, city
HAVING COUNT(*) > 1;

-- so from all the above we can state that there are no columns which are having duplicates

-- Track Table
SELECT *
FROM track
WHERE genre_id IS NULL; -- No null vales

SELECT *
FROM track
WHERE composer IS NULL; -- we have null values

-- Replace NULL composer with 'Unknown'
UPDATE track
SET composer = 'Unknown'
WHERE composer IS NULL;
-- There are no duplicates in the track

-- album table
SELECT *
FROM album
WHERE title IS NULL; -- there are no null and duplicate values in the album table

-- artist table
SELECT *
FROM artist
WHERE name IS NULL; -- there are no null and duplicate values in the artist table

-- invoice Table
SELECT *
FROM invoice
WHERE billing_state IS NULL; -- there are no null and duplicate values in the invoice table

SELECT *
FROM invoice
WHERE billing_address IS NULL; -- there are no null and duplicate values in the invoice table

-- genre Table
SELECT *
FROM genre
WHERE name IS NULL; -- there are no null and duplicate values in the genre table

-- media_type Table
SELECT *
FROM media_type
WHERE name IS NULL; -- there are no null and duplicate values in the genre table

-- playlist Table
SELECT *
FROM playlist
WHERE name IS NULL; -- there are no null and duplicate values in the playlist table

-- employee Table
SELECT *
FROM employee
WHERE title IS NULL; -- there are no null and duplicate values in the employee table

-- ---------------------------------------------------------------------------------------------------------------

-- 2.Find the top-selling tracks and top artist in the USA and identify their most famous genres.

--  All USA sales with relevant joins
SELECT
    t.name AS track_name,
    g.name AS genre_name,
    SUM(il.unit_price * il.quantity) AS total_sales,
    SUM(il.quantity) AS total_quantity
FROM customer c
JOIN invoice i ON c.customer_id = i.customer_id
JOIN invoice_line il ON i.invoice_id = il.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN genre g ON t.genre_id = g.genre_id
JOIN album al ON t.album_id = al.album_id
JOIN artist ar ON al.artist_id = ar.artist_id
WHERE c.country = 'USA'
GROUP BY t.track_id, t.name, g.name
ORDER BY total_sales DESC
LIMIT 5;

SELECT
    ar.artist_id,
    ar.name AS artist_name,
    SUM(il.unit_price * il.quantity) AS total_sales
FROM customer c
JOIN invoice i ON c.customer_id = i.customer_id
JOIN invoice_line il ON i.invoice_id = il.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN album al ON t.album_id = al.album_id
JOIN artist ar ON al.artist_id = ar.artist_id
WHERE c.country = 'USA'
GROUP BY ar.artist_id, ar.name
ORDER BY total_sales DESC
LIMIT 1;

SELECT
    ar.name AS artist_name,
    g.name AS genre_name,
    SUM(il.unit_price * il.quantity) AS genre_sales
FROM invoice i
JOIN invoice_line il ON il.invoice_id = i.invoice_id
JOIN track t         ON t.track_id    = il.track_id
JOIN genre g         ON g.genre_id    = t.genre_id
JOIN album al        ON al.album_id   = t.album_id
JOIN artist ar       ON ar.artist_id  = al.artist_id
WHERE i.billing_country = 'USA'
  AND ar.artist_id = 152
GROUP BY ar.name, g.name
ORDER BY genre_sales DESC;

-- ---------------------------------------------------------

-- 3. What is the customer demographic breakdown (age, gender, location) of Chinook's customer base?

-- so as in the question they gave (age, gender and location) 
-- but as per the data we only have location we we are 
-- considering as below By Country
SELECT country, COUNT(*) AS customer_count
FROM customer
GROUP BY country
ORDER BY customer_count DESC;

-- By State (for US customers)
SELECT state, COUNT(*) AS customer_count
FROM customer
WHERE country = 'USA'
GROUP BY state
ORDER BY customer_count DESC;

-- By City
SELECT city, COUNT(*) AS customer_count
FROM customer
GROUP BY city
ORDER BY customer_count DESC;

-- ----------------------------------------------------------------------

-- 4. Calculate the total revenue and number of invoices for each country, state, and city:

-- Revenue & Invoices by Country
SELECT 
    billing_country AS country,
    COUNT(invoice_id) AS total_invoices,
    SUM(total) AS total_revenue
FROM invoice 
GROUP BY billing_country
ORDER BY total_revenue DESC;

-- Revenue & Invoices by state
SELECT 
    billing_state AS state,
    COUNT(invoice_id) AS total_invoices,
    SUM(total) AS total_revenue
FROM invoice 
GROUP BY billing_state
ORDER BY total_revenue DESC;

-- Revenue & Invoices by city
SELECT 
    billing_city AS city,
    COUNT(invoice_id) AS total_invoices,
    SUM(total) AS total_revenue
FROM invoice 
GROUP BY billing_city
ORDER BY total_revenue DESC;

-- -------------------------------------------------------------

-- 5. Find the top 5 customers by total revenue in each country
WITH customer_sales AS (
    SELECT
        c.customer_id,
        c.first_name,
        c.last_name,
        c.country,
        SUM(i.total) AS total_revenue
    FROM customer c
    JOIN invoice i ON c.customer_id = i.customer_id
    GROUP BY c.customer_id, c.first_name, c.last_name, c.country
),
ranked_sales AS (
    SELECT
        country,
        customer_id,
        CONCAT(first_name, ' ', last_name) AS customer_name,
        total_revenue,
        RANK() OVER (PARTITION BY country ORDER BY total_revenue DESC) AS rank_in_country
    FROM customer_sales
)
SELECT *
FROM ranked_sales
WHERE rank_in_country <= 5
ORDER BY country, rank_in_country, total_revenue DESC;

-- --------------------------------------------------------------------------------

-- 6. Identify the top-selling track for each customer
WITH customer_track_sales AS (
    SELECT 
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        t.track_id,
        t.name AS track_name,
        SUM(il.unit_price * il.quantity) AS total_revenue,
        SUM(il.quantity) AS total_units
    FROM customer c
    JOIN invoice i     ON c.customer_id = i.customer_id
    JOIN invoice_line il ON i.invoice_id = il.invoice_id
    JOIN track t       ON il.track_id = t.track_id
    GROUP BY c.customer_id, c.first_name, c.last_name, t.track_id, t.name
),
ranked_tracks AS (
    SELECT 
        customer_id,
        customer_name,
        track_id,
        track_name,
        total_revenue,
        total_units,
        RANK() OVER (PARTITION BY customer_id ORDER BY total_revenue DESC, total_units DESC) AS track_rank
    FROM customer_track_sales
)
SELECT *
FROM ranked_tracks
WHERE track_rank = 1
ORDER BY total_revenue DESC;

-- ------------------------------------------------------------------------------------------

-- 7.Are there any patterns or trends in customer purchasing behavior (e.g., frequency of purchases, preferred payment methods, average order value)?
-- Frequency of Purchases per Customer
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    COUNT(i.invoice_id) AS total_purchases,
    MIN(i.invoice_date) AS first_purchase,
    MAX(i.invoice_date) AS last_purchase,
    DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)) / NULLIF(COUNT(i.invoice_id),0) AS avg_days_between_purchases
FROM customer c
JOIN invoice i ON c.customer_id = i.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY total_purchases DESC;

-- Average Order Value per Customer
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    COUNT(i.invoice_id) AS num_invoices,
    SUM(i.total) AS total_spent,
    AVG(i.total) AS avg_order_value
FROM customer c
JOIN invoice i ON c.customer_id = i.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY total_spent DESC;

-- Country Trends
SELECT 
    i.billing_country,
    COUNT(DISTINCT i.customer_id) AS unique_customers,
    COUNT(i.invoice_id) AS total_invoices,
    SUM(i.total) AS total_revenue,
    AVG(i.total) AS avg_order_value
FROM invoice i
GROUP BY i.billing_country
ORDER BY total_revenue DESC;

-- Most Popular Tracks
SELECT 
    t.name AS track_name,
    COUNT(il.invoice_line_id) AS times_purchased,
    SUM(il.unit_price * il.quantity) AS revenue_generated
FROM invoice_line il
JOIN track t ON il.track_id = t.track_id
GROUP BY t.name
ORDER BY revenue_generated DESC
LIMIT 10;

-- ---------------------------------------------------------------------------------

-- 8. What is the customer churn rate?

-- Define Customer Lifetime
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    MIN(i.invoice_date) AS first_purchase,
    MAX(i.invoice_date) AS last_purchase,
    COUNT(i.invoice_id) AS total_invoices
FROM customer c
JOIN invoice i ON c.customer_id = i.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY total_invoices DESC;

-- One-Time vs Repeat Customers
SELECT 
    CASE WHEN invoice_count = 1 THEN 'Churned (One-Time)' ELSE 'Retained (Repeat)' END AS customer_type,
    COUNT(*) AS num_customers,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM customer), 2) AS percent_of_customers
FROM (
    SELECT c.customer_id, COUNT(i.invoice_id) AS invoice_count
    FROM customer c
    LEFT JOIN invoice i ON c.customer_id = i.customer_id
    GROUP BY c.customer_id
) sub
GROUP BY customer_type;

-- Churn by Year
WITH customer_activity AS (
    SELECT 
        c.customer_id,
        YEAR(i.invoice_date) AS purchase_year,
        COUNT(i.invoice_id) AS num_invoices
    FROM customer c
    JOIN invoice i ON c.customer_id = i.customer_id
    GROUP BY c.customer_id, YEAR(i.invoice_date)
)
SELECT 
    purchase_year,
    COUNT(DISTINCT customer_id) AS active_customers
FROM customer_activity
GROUP BY purchase_year
ORDER BY purchase_year;

-- -------------------------------------------------------------------------------------

-- 9. Calculate the percentage of total sales contributed by each genre

CREATE VIEW usa_track_sales AS
SELECT
  il.invoice_line_id,
  il.unit_price * il.quantity AS revenue,
  il.track_id,
  t.name AS track_name,
  g.name AS genre_name,
  a.name AS artist_name
FROM invoice i
JOIN customer c ON i.customer_id = c.customer_id
JOIN invoice_line il ON i.invoice_id = il.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN genre g ON t.genre_id = g.genre_id
JOIN album al ON t.album_id = al.album_id
JOIN artist a ON al.artist_id = a.artist_id
WHERE c.country = 'USA';

-- Genre Percentage
SELECT genre_name,
ROUND(SUM(revenue) / (SELECT SUM(revenue) FROM usa_track_sales) * 100, 2) AS genre_percentage
FROM usa_track_sales
GROUP BY genre_name
ORDER BY genre_percentage DESC;

-- Best-Selling Artist 
SELECT artist_name,
SUM(revenue) AS artist_revenue
FROM usa_track_sales
GROUP BY artist_name
ORDER BY artist_revenue DESC;

-- -----------------------------------------------
-- Part 1: Genre Percentage
SELECT 
    g.name AS category,
    ROUND(SUM(il.unit_price * il.quantity) / 
          (SELECT SUM(il2.unit_price * il2.quantity)
           FROM invoice i2
           JOIN customer c2 ON i2.customer_id = c2.customer_id
           JOIN invoice_line il2 ON i2.invoice_id = il2.invoice_id
           WHERE c2.country = 'USA'), 2) * 100 AS value,
    'Genre Percentage' AS metric_type
FROM invoice i
JOIN customer c ON i.customer_id = c.customer_id
JOIN invoice_line il ON i.invoice_id = il.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN genre g ON t.genre_id = g.genre_id
WHERE c.country = 'USA'
GROUP BY g.name
ORDER BY metric_type, value DESC;

-- UNION ALL (if we need the result in a single coulum then we can use this union all and get the output)

-- Part 2: Best-Selling Artist
SELECT 
    a.name AS category,
    SUM(il.unit_price * il.quantity) AS value,
    'Best-Selling Artist (Revenue)' AS metric_type
FROM invoice i
JOIN customer c ON i.customer_id = c.customer_id
JOIN invoice_line il ON i.invoice_id = il.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN album al ON t.album_id = al.album_id
JOIN artist a ON al.artist_id = a.artist_id
WHERE c.country = 'USA'
GROUP BY a.name
ORDER BY metric_type, value DESC;


-- -------------------------------------------------------------------------

-- 10. Find customers who have purchased tracks from at least 3 different genres

SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    COUNT(DISTINCT t.genre_id) AS genres_purchased
FROM customer c
JOIN invoice i ON c.customer_id = i.customer_id
JOIN invoice_line il ON i.invoice_id = il.invoice_id
JOIN track t ON il.track_id = t.track_id
WHERE t.genre_id IS NOT NULL
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING COUNT(DISTINCT t.genre_id) >= 3
ORDER BY genres_purchased DESC;

-- -------------------------------------------------------------------------

-- 11. Rank genres based on their sales performance in the USA
WITH base_sales AS (
    SELECT
        i.invoice_id,
        il.track_id,
        il.quantity,
        il.unit_price,
        (il.quantity * il.unit_price) AS line_revenue,
        t.genre_id,
        g.name AS genre_name
    FROM invoice i
    JOIN invoice_line il ON il.invoice_id = i.invoice_id
    JOIN track t ON il.track_id = t.track_id
    JOIN genre g ON t.genre_id = g.genre_id
    WHERE i.billing_country = 'USA'
),

genre_sales AS (
    SELECT
        genre_name,
        SUM(line_revenue) AS total_sales
    FROM base_sales
    GROUP BY genre_name
)
SELECT
    genre_name,
    total_sales,
    RANK() OVER (ORDER BY total_sales DESC) AS sales_rank
FROM genre_sales
ORDER BY sales_rank;

-- ---------------------------------------------------------------------

-- 12. Identify customers who have not made a purchase in the last 3 months
SELECT
    c.customer_id,
    c.first_name,
    c.last_name,
    MAX(i.invoice_date) AS last_purchase_date
FROM customer c
LEFT JOIN invoice i ON c.customer_id = i.customer_id
GROUP BY c.customer_id, c.first_name, c.last_name
HAVING MAX(i.invoice_date) < DATE_SUB(CURDATE(), INTERVAL 3 MONTH)
    OR MAX(i.invoice_date) IS NULL
ORDER BY last_purchase_date;

-- -------------------------------------------------------------------------------------------
-- ------------------------Subjective-------------------------------------------------
-- -------------------------------------------------------------------------------------------

-- 1Q. Recommend the three albums from the new record label that should be prioritised 
--     for advertising and promotion in the USA based on genre sales analysis.

-- Step 1: top 3 genres in the USA by revenue
SELECT
    g.name AS genre_name,
    SUM(il.unit_price * il.quantity) AS total_revenue
FROM invoice_line il
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN genre g ON t.genre_id = g.genre_id
WHERE i.billing_country = 'USA'
GROUP BY g.name
ORDER BY total_revenue DESC
LIMIT 3;

-- Step 2: top artists within a specific top genre ('Rock')
SELECT
    ar.name AS artist_name,
    al.title AS album_title,
    SUM(il.unit_price * il.quantity) AS album_revenue
FROM invoice_line il
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN genre g ON t.genre_id = g.genre_id
JOIN album al ON t.album_id = al.album_id
JOIN artist ar ON al.artist_id = ar.artist_id
WHERE i.billing_country = 'USA' AND g.name = 'Rock'
GROUP BY ar.name, al.title
ORDER BY album_revenue DESC
LIMIT 5;

-- --------------------------------------------------------------------------------------------------

-- 2.Determine the top-selling genres in countries other than the USA and identify any commonalities or differences.

SELECT
    i.billing_country,
    g.name AS genre_name,
    SUM(il.unit_price * il.quantity) AS total_sales,
    RANK() OVER(PARTITION BY i.billing_country ORDER BY SUM(il.unit_price * il.quantity) DESC) as genre_rank
FROM invoice_line il
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN genre g ON t.genre_id = g.genre_id
WHERE i.billing_country != 'USA'
GROUP BY i.billing_country, g.name
ORDER BY i.billing_country, total_sales DESC;

-- --------------------------------------------------------------------------------------------
-- 3.Customer Purchasing Behavior Analysis: How do the purchasing habits (frequency, basket size, spending amount)
--   of long-term customers differ from those of new customers? What insights can these patterns provide about customer
--   loyalty and retention strategies?

WITH customer_stats AS (
  -- Calculating detailed stats for each customer first
  SELECT
    c.customer_id,
    MIN(i.invoice_date) AS first_purchase,
    COUNT(i.invoice_id) AS total_orders,
    SUM(i.total) AS total_spent
  FROM customer c
  JOIN invoice i ON c.customer_id = i.customer_id
  GROUP BY c.customer_id
),
classified_customers AS (
  -- Classifying customers based on a 2-year cutoff from the latest date
  SELECT
    cs.*,
    CASE
      WHEN cs.first_purchase <= DATE_SUB((SELECT MAX(invoice_date) FROM invoice), INTERVAL 2 YEAR)
      THEN 'Long-Term'
      ELSE 'New'
    END AS customer_type
  FROM customer_stats cs
)
-- Aggregating the stats for each customer type
SELECT
  customer_type,
  COUNT(customer_id) AS number_of_customers,
  ROUND(AVG(total_orders), 2) AS avg_purchase_frequency,
  ROUND(AVG(total_spent), 2) AS avg_total_spending,
  ROUND(AVG(total_spent / total_orders), 2) AS avg_basket_size
FROM classified_customers
GROUP BY customer_type;

-- --------------------------------------------------------------------------------------------------------------
-- 4. Product Affinity Analysis: Which music genres, 
--    artists, or albums are frequently purchased together 
--    by customers? How can this information guide product 
--    recommendations and cross-selling initiatives?

-- Query 1: Product Affinity (Genres)
-- This query finds which genres are most frequently 
-- found in the purchase history of the same customer.
WITH customer_genre_purchases AS (
  SELECT c.customer_id, g.name AS genre_name
  FROM customer c
  JOIN invoice i ON c.customer_id = i.customer_id
  JOIN invoice_line il ON i.invoice_id = il.invoice_id
  JOIN track t ON il.track_id = t.track_id
  JOIN genre g ON t.genre_id = g.genre_id
  GROUP BY c.customer_id, g.name
),
genre_pairs AS (
  SELECT
    a.genre_name AS genre1,
    b.genre_name AS genre2,
    COUNT(*) AS times_purchased_together
  FROM customer_genre_purchases a
  JOIN customer_genre_purchases b ON a.customer_id = b.customer_id AND a.genre_name < b.genre_name
  GROUP BY a.genre_name, b.genre_name
)
SELECT * FROM genre_pairs
ORDER BY times_purchased_together DESC
LIMIT 3;

-- Query 2: Product Affinity (Artists)
-- This query finds which artists are most frequently 
-- found in the purchase history of the same customer.
WITH customer_artists AS (
  SELECT DISTINCT c.customer_id, ar.name AS artist_name
  FROM customer c
  JOIN invoice i ON c.customer_id = i.customer_id
  JOIN invoice_line il ON i.invoice_id = il.invoice_id
  JOIN track t ON il.track_id = t.track_id
  JOIN album al ON t.album_id = al.album_id
  JOIN artist ar ON al.artist_id = ar.artist_id
),
artist_combinations AS (
  SELECT
    a.artist_name AS artist1,
    b.artist_name AS artist2,
    COUNT(*) AS pair_count
  FROM customer_artists a
  JOIN customer_artists b ON a.customer_id = b.customer_id AND a.artist_name < b.artist_name
  GROUP BY a.artist_name, b.artist_name
)
SELECT * FROM artist_combinations
ORDER BY pair_count DESC
LIMIT 3;

-- Query 3: Product Affinity (Albums)
-- This query finds which albums are most frequently 
-- found in the purchase history of the same customer.
WITH customer_albums AS (
  SELECT DISTINCT c.customer_id, al.title AS album_title
  FROM customer c
  JOIN invoice i ON c.customer_id = i.customer_id
  JOIN invoice_line il ON i.invoice_id = il.invoice_id
  JOIN track t ON il.track_id = t.track_id
  JOIN album al ON t.album_id = al.album_id
),
album_combinations AS (
  SELECT
    a.album_title AS album1,
    b.album_title AS album2,
    COUNT(*) AS pair_count
  FROM customer_albums a
  JOIN customer_albums b ON a.customer_id = b.customer_id AND a.album_title < b.album_title
  GROUP BY a.album_title, b.album_title
)
SELECT * FROM album_combinations
ORDER BY pair_count DESC
LIMIT 3;

-- 5. Regional Market Analysis: Do customer purchasing behaviors and churn rates
-- vary across different geographic regions or store locations? How might these 
-- correlate with local demographic or economic factors?

WITH customer_stats AS (
  SELECT
    c.country,
    c.customer_id,
    COUNT(DISTINCT i.invoice_id) AS total_orders,
    SUM(il.unit_price * il.quantity) AS total_spent,
    MAX(i.invoice_date) AS last_purchase
  FROM customer c
  JOIN invoice i ON c.customer_id = i.customer_id
  JOIN invoice_line il ON i.invoice_id = il.invoice_id
  GROUP BY c.country, c.customer_id
),
summary_per_country AS (
  SELECT
    country,
    ROUND(AVG(total_orders), 2) AS avg_order_count,
    ROUND(AVG(total_spent), 2) AS avg_spending,
    COUNT(*) AS total_customers,
    SUM(CASE
          WHEN last_purchase < DATE_SUB((SELECT MAX(invoice_date) FROM invoice), INTERVAL 3 MONTH)
          THEN 1 ELSE 0
        END) AS churned_customers
  FROM customer_stats
  GROUP BY country
)
SELECT
  country,
  total_customers,
  churned_customers,
  ROUND((churned_customers / total_customers) * 100, 2) AS churn_rate_percent,
  avg_order_count,
  avg_spending
FROM summary_per_country
ORDER BY churn_rate_percent DESC;

-- 6. Customer Risk Profiling: Based on customer profiles (age, gender, location, purchase history), 
-- which customer segments are more likely to churn or pose a higher risk of reduced spending? What factors contribute to this risk?

WITH customer_rfm AS (
  SELECT
    customer_id,
    MAX(invoice_date) AS last_purchase_date,
    DATEDIFF((SELECT MAX(invoice_date) FROM invoice), MAX(invoice_date)) AS recency, -- Days since last purchase
    COUNT(invoice_id) AS frequency, -- Total number of purchases
    SUM(total) AS monetary -- Total money spent
  FROM invoice
  GROUP BY customer_id
),
risk_profiles AS (
  SELECT
    c.customer_id,
    c.country,
    rfm.recency,
    rfm.frequency,
    rfm.monetary,
    CASE
      WHEN rfm.recency > 180 THEN 'High Risk (Inactive)'
      WHEN rfm.frequency <= 2 THEN 'Medium Risk (Infrequent Buyer)'
      ELSE 'Low Risk (Loyal Customer)'
    END AS risk_profile
  FROM customer c
  JOIN customer_rfm rfm ON c.customer_id = rfm.customer_id
)
SELECT *
FROM risk_profiles
ORDER BY recency DESC;

-- 7. Customer Lifetime Value Modeling: How can you leverage customer data (tenure, purchase history, engagement) 
-- to predict the lifetime value of different customer segments? Can you observe any common characteristics or 
-- purchase patterns among customers who have stopped purchasing?

-- Part 1: Calculate Historical CLV and Engagement Metrics
WITH customer_clv AS (
    SELECT
        c.customer_id,
        c.first_name,
        c.last_name,
        c.country,
        MIN(i.invoice_date) AS first_purchase_date,
        MAX(i.invoice_date) AS last_purchase_date,
        DATEDIFF(MAX(i.invoice_date), MIN(i.invoice_date)) AS customer_tenure_days,
        COUNT(i.invoice_id) AS number_of_purchases,
        SUM(i.total) AS historical_clv
    FROM customer c
    JOIN invoice i ON c.customer_id = i.customer_id
    GROUP BY c.customer_id, c.first_name, c.last_name, c.country
)
SELECT *
FROM customer_clv
ORDER BY historical_clv DESC;

-- Part 2: Analyze Purchase Patterns of Churned Customers
-- Churned is defined as customers whose last purchase was over 1 year ago
WITH churned_customers AS (
    SELECT customer_id
    FROM invoice
    GROUP BY customer_id
    HAVING MAX(invoice_date) < DATE_SUB((SELECT MAX(invoice_date) FROM invoice), INTERVAL 365 DAY)
),
churned_customer_genres AS (
    SELECT
        g.name AS genre_name,
        COUNT(il.track_id) AS tracks_purchased
    FROM invoice_line il
    JOIN track t ON il.track_id = t.track_id
    JOIN genre g ON t.genre_id = g.genre_id
    JOIN invoice i ON il.invoice_id = il.invoice_id
    WHERE i.customer_id IN (SELECT customer_id FROM churned_customers)
    GROUP BY g.name
)
SELECT *
FROM churned_customer_genres
ORDER BY tracks_purchased DESC;

-- 10. How can you alter the "Albums" table to add a new column named "ReleaseYear" of type INTEGER to store the release year of each album?

ALTER TABLE album
ADD COLUMN ReleaseYear INT;

-- 11. Chinook is interested in understanding the purchasing behavior of customers based on 
-- their geographical location. They want to know the average total amount spent by customers 
-- from each country, along with the number of customers and the average number of tracks purchased 
-- per customer. Write an SQL query to provide this information.

WITH customer_geography_behavior AS (
    SELECT
        c.country,
        COUNT(DISTINCT c.customer_id) AS number_of_customers,
        SUM(i.total) / COUNT(DISTINCT c.customer_id) AS avg_total_spent_per_customer,
        SUM(il.quantity) / COUNT(DISTINCT c.customer_id) AS avg_tracks_purchased_per_customer
    FROM customer c
    JOIN invoice i ON c.customer_id = i.customer_id
    JOIN invoice_line il ON i.invoice_id = il.invoice_id
    GROUP BY c.country
)
SELECT *
FROM customer_geography_behavior
ORDER BY number_of_customers DESC;

