Create database `world wide energy consumption`;
use `world wide energy consumption`;

CREATE TABLE country (
    CID VARCHAR(10) PRIMARY KEY,
    Country VARCHAR(100) UNIQUE
);
desc country;

CREATE TABLE emission_3 (
    country VARCHAR(100),
    energy_type VARCHAR(50),
    year INT,
    emission INT,
    per_capita_emission DOUBLE,
    FOREIGN KEY (country) REFERENCES country(Country)
);
desc emission_3;
CREATE TABLE population (
    countries VARCHAR(100),
    year INT,
    Value DOUBLE,
    FOREIGN KEY (countries) REFERENCES country(Country)
);
desc population;
CREATE TABLE production (
    country VARCHAR(100),
    energy VARCHAR(50),
    year INT,
    production INT,
    FOREIGN KEY (country) REFERENCES country(Country)
);
desc production;
CREATE TABLE gdp_3 (
    Country VARCHAR(100),
    year INT,
    Value DOUBLE,
    FOREIGN KEY (Country) REFERENCES country(Country)
);
desc gdp_3;
CREATE TABLE consumption (
    country VARCHAR(100),
    energy VARCHAR(50),
    year INT,
    consumption INT,
    FOREIGN KEY (country) REFERENCES country(Country)
);
desc consumption;
select * from gdp_3;
  
-- 1.
select * from emission_3;
SELECT e.country,
       SUM(e.emission) AS total_emission,
       latest.latest_year
FROM emission_3 e
JOIN (
    SELECT country, MAX(year) AS latest_year
    FROM emission_3
    GROUP BY country
) latest
  ON e.country = latest.country
 AND e.year = latest.latest_year
GROUP BY e.country, latest.latest_year
ORDER BY total_emission DESC;
 -- 2
 select * from gdp_3;
 SELECT g.Country
FROM gdp_3 g
JOIN (
    SELECT MAX(year) AS latest_year
    FROM gdp_3
) latest
  ON g.year = latest.latest_year
ORDER BY g.Value DESC  
LIMIT 5;

-- 3
SELECT 
    c.country,
    c.year,
    SUM(c.consumption) AS total_consumption,
    SUM(p.production)  AS total_production
FROM consumption c
JOIN production p 
    ON p.country = c.country 
   AND p.year = c.year
GROUP BY c.country, c.year;
-- 4
select * from emission_3;
select distinct energy_type from emission_3;
SELECT energy_type, SUM(emission) AS total_emissions
FROM emission_3
GROUP BY energy_type
ORDER BY total_emissions DESC;
-- 5
SELECT 
    year, 
    SUM(emission) AS total_global_emissions
FROM 
    emission_3
GROUP BY 
    year
ORDER BY 
    year ASC;
    -- 6
    select * from gdp_3;
SELECT
    country,
    year,
    value,
    LAG(value) OVER (PARTITION BY country ORDER BY year) AS prev_year_gdp,
    CASE
        WHEN value > LAG(value) OVER (PARTITION BY country ORDER BY year) THEN 'Increasing'
        WHEN value < LAG(value) OVER (PARTITION BY country ORDER BY year) THEN 'Decreasing'
        ELSE 'No Change'
    END AS gdp_trend
FROM gdp_3
ORDER BY country, year;

-- 7
select * from population;
SHOW COLUMNS FROM population;
SELECT 
    p.countries,
    p.year,
    p.Value AS population,   
    e.emission AS emissions  
FROM population p
JOIN emission_3 e
    ON p.countries = e.country
    AND p.year = e.year
ORDER BY p.countries, p.year;
-- 8
SELECT 
    country,
    year,
    SUM(consumption) AS total_consumption
FROM consumption
WHERE country IN ('USA', 'China', 'India', 'Germany', 'Japan')  -- major economies
GROUP BY country, year
ORDER BY country, year;
-- 9
SHOW COLUMNS FROM emission_3;
SELECT
    sub.countries,
    AVG(sub.emissions_per_capita - sub.prev_emissions_per_capita) AS avg_yearly_change
FROM (
    SELECT
        p.countries,
        p.year,
        (e.emission / p.Value) AS emissions_per_capita,
        LAG(e.emission / p.Value) OVER (PARTITION BY p.countries ORDER BY p.year) AS prev_emissions_per_capita
    FROM population p
    JOIN emission_3 e
        ON p.countries = e.country
       AND p.year = e.year
) sub
WHERE sub.prev_emissions_per_capita IS NOT NULL
GROUP BY sub.countries
ORDER BY avg_yearly_change DESC;
-- 10
SHOW COLUMNS FROM emission_3;
SHOW COLUMNS FROM gdp_3;

SELECT
    e.country,
    e.year,
    e.emission AS emission_3,
    g.Value AS gdp,
    (e.emission / g.Value) AS emission_to_gdp_ratio
FROM emission_3 e
JOIN gdp_3 g
    ON e.country = g.country
   AND e.year = g.year
ORDER BY e.country, e.year;
-- 11
SELECT
    c.country,
    c.year,
    (c.consumption / p.Value) AS consumption_per_capita
FROM consumption c
JOIN population p
    ON c.country = p.countries
   AND c.year = p.year
WHERE c.year >= YEAR(CURDATE()) - 10
ORDER BY c.country, c.year;
-- 12
SHOW COLUMNS FROM production;
SELECT
    pr.country,
    pr.year,
    pr.production AS total_production,
    p.Value AS population,
    (pr.production / p.Value) AS production_per_capita
FROM production pr
JOIN population p
    ON pr.country = p.countries
   AND pr.year = p.year
ORDER BY pr.country, pr.year;
-- 13
SELECT
    c.country,
    c.year,
    c.consumption AS total_consumption,
    g.Value AS gdp,
    (c.consumption / g.Value) AS consumption_to_gdp_ratio
FROM consumption c
JOIN gdp_3 g
    ON c.country = g.country
   AND c.year = g.year
WHERE g.Value > 0  -- avoid division by zero
ORDER BY consumption_to_gdp_ratio DESC;
-- 14
WITH gdp_growth AS (
    SELECT
        country,
        year,
        ((Value - LAG(Value) OVER (PARTITION BY country ORDER BY year)) 
         / LAG(Value) OVER (PARTITION BY country ORDER BY year)) AS gdp_growth_rate
    FROM gdp_3
),
production_growth AS (
    SELECT
        country,
        year,
        ((production - LAG(production) OVER (PARTITION BY country ORDER BY year)) 
         / LAG(production) OVER (PARTITION BY country ORDER BY year)) AS prod_growth_rate
    FROM production
),
combined AS (
    SELECT
        g.country,
        g.year,
        g.gdp_growth_rate,
        p.prod_growth_rate
    FROM gdp_growth g
    JOIN production_growth p
        ON g.country = p.country
       AND g.year = p.year
    WHERE g.gdp_growth_rate IS NOT NULL
      AND p.prod_growth_rate IS NOT NULL
),
stats AS (
    SELECT
        country,
        COUNT(*) AS n,
        SUM(gdp_growth_rate) AS sum_x,
        SUM(prod_growth_rate) AS sum_y,
        SUM(gdp_growth_rate * prod_growth_rate) AS sum_xy,
        SUM(POW(gdp_growth_rate, 2)) AS sum_x2,
        SUM(POW(prod_growth_rate, 2)) AS sum_y2
    FROM combined
    GROUP BY country
)
SELECT
    country,
    (n * sum_xy - sum_x * sum_y) /
    SQRT((n * sum_x2 - POW(sum_x, 2)) * (n * sum_y2 - POW(sum_y, 2))) AS correlation
FROM stats
ORDER BY correlation DESC;
-- 15
select * from population;
WITH common_year AS (
    SELECT MAX(year) AS latest_year
    FROM population
    WHERE year IN (SELECT DISTINCT year FROM emission_3)
),
top10 AS (
    SELECT
        p.countries,
        p.year,
        p.Value AS population
    FROM population p
    JOIN common_year cy ON p.year = cy.latest_year
    ORDER BY p.Value DESC
    LIMIT 10
)
SELECT
    t.countries,
    t.year,
    t.population,
    e.emission AS total_emissions,
    (e.emission / t.population) AS emissions_per_capita
FROM top10 t
JOIN emission_3 e
    ON t.countries = e.country
   AND t.year = e.year
ORDER BY t.population DESC;
 -- 16
 SHOW COLUMNS FROM emission_3;
 select * from population;
 select * from emission_3;
 select distinct year from emission_3;
WITH per_capita AS (
    SELECT
        e.country,
        e.year,
        e.emission / p.value AS per_capita_emission
    FROM emission_3 e
    JOIN population p
        ON e.country = p.countries
       AND e.year = p.year
),
year_bounds AS (
    SELECT
        country,
        MIN(year) AS first_year,
        MAX(year) AS last_year
    FROM per_capita
    GROUP BY country
),
change_calc AS (
    SELECT
        y.country,
        pc_first.per_capita_emission AS first_year_value,
        pc_last.per_capita_emission AS last_year_value,
        (pc_first.per_capita_emission - pc_last.per_capita_emission) AS reduction
    FROM year_bounds y
    JOIN per_capita pc_first
        ON y.country = pc_first.country
       AND y.first_year = pc_first.year
    JOIN per_capita pc_last
        ON y.country = pc_last.country
       AND y.last_year = pc_last.year
)
SELECT
    country,
    first_year_value,
    last_year_value,
    reduction
FROM change_calc
ORDER BY reduction DESC;
-- 17 
WITH total_by_country AS (
    SELECT
        country,
        SUM(emission) AS country_total
    FROM emission_3
    WHERE year = (SELECT MAX(year) FROM emission_3)
    GROUP BY country
),
global_total AS (
    SELECT SUM(country_total) AS world_total
    FROM total_by_country
)
SELECT
    t.country,
    t.country_total,
    ROUND(t.country_total / g.world_total * 100, 2) AS global_share_percent
FROM total_by_country t
CROSS JOIN global_total g
ORDER BY global_share_percent DESC;
-- 18
SELECT
    e.year,
    ROUND(AVG(e.emission), 2) AS avg_emission,
    ROUND(AVG(p.value), 2) AS avg_population
FROM emission_3 e
JOIN population p
    ON e.country = p.countries
   AND e.year = p.year
GROUP BY e.year
ORDER BY e.year;




