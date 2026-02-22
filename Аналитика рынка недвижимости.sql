--Ad hoc задача № 1. Время активности объявлений
WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),
filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    ),
category AS (
    SELECT f.id,
        f.total_area,
        f.rooms,
        f.balcony,
        f.floor,
        f.ceiling_height,
        a.last_price,
        a.days_exposition,  
CASE 
	WHEN c.city='Санкт-Петербург' THEN 'Санкт-Петербург' 
ELSE 'ЛенОбл' 
END AS "Регион",
 CASE
            WHEN a.days_exposition BETWEEN 1 AND 30 THEN 'до месяца'
            WHEN a.days_exposition BETWEEN 31 AND 90 THEN 'до трех месяцев'
            WHEN a.days_exposition BETWEEN 91 AND 180 THEN 'до полугода'
            WHEN a.days_exposition > 180 THEN 'более полугода'
            ELSE 'без активности'   
END AS "Сегмент активности",
a.last_price / f.total_area AS price_per_metr
FROM real_estate.advertisement AS a
JOIN real_estate.flats AS f USING (id)
JOIN real_estate.city AS c USING (city_id)
JOIN real_estate.type AS t USING (type_id)
WHERE t.type = 'город' 
        AND a.days_exposition IS NOT NULL
  AND f.id IN (SELECT id FROM filtered_id) 
  AND f.total_area > 0
  )
  SELECT 
    "Регион",
   "Сегмент активности",
    COUNT(*) AS "Количество объявлений",
    ROUND(AVG(price_per_metr)::numeric, 2) AS "Средняя стоимость кв. метра",
    ROUND(AVG(total_area)::numeric, 2) AS "Средняя площадь",
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY rooms) AS "Мед. кол-ва комнат",
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY balcony) AS "Мед. кол-ва балконов",
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY floor) AS "Мед. этажности"
FROM category
GROUP BY "Регион", "Сегмент активности"
ORDER BY 
    "Регион",
    CASE "Сегмент активности"
        WHEN 'до месяца' THEN 1
        WHEN 'до трех месяцев' THEN 2
        WHEN 'до полугода' THEN 3
        WHEN 'более полугода' THEN 4
        ELSE 5
    END;

--Ad hoc задача № 2. Сезонность объявлений

-- Выводим информацию о публикациях объявлений по месяцам 
WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),
filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    )
    SELECT 
    EXTRACT(MONTH FROM a.first_day_exposition) AS month_start,
    COUNT (f.id) AS total_adv,
     (COUNT (a.id)/SUM(COUNT(a.id)) OVER () *100)::numeric (4,2) AS adv_share,
     ROUND (AVG (a.last_price / f.total_area)::numeric,2) AS avg_metr_cost,
     ROUND(AVG(f.total_area)::numeric, 2) AS avg_area,
     DENSE_RANK() OVER(ORDER BY COUNT (a.id) DESC) AS activ_rank 
    FROM real_estate.flats AS f     
LEFT JOIN real_estate.advertisement AS a USING (id)
LEFT JOIN real_estate.type AS t USING (type_id) 
    WHERE t.type = 'город' 
  AND f.id IN (SELECT id FROM filtered_id)
GROUP BY month_start
ORDER BY month_start;

-- Выводим информацию по месяцам об объявлелниях, снятых с публикации

WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),
filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    )
    SELECT 
 EXTRACT (MONTH FROM (a.first_day_exposition::timestamp) + '1 day'::INTERVAL * a.days_exposition) AS month_end,
    COUNT (f.id) AS total_adv,
     (COUNT (a.id)/SUM(COUNT(a.id)) OVER () *100)::numeric (4,2) AS adv_share,
     ROUND (AVG (a.last_price / f.total_area)::numeric,2) AS avg_metr_cost,
     ROUND(AVG(f.total_area)::numeric, 2) AS avg_area,
     DENSE_RANK() OVER(ORDER BY COUNT (a.id) DESC) AS activ_rank 
    FROM real_estate.flats AS f     
LEFT JOIN real_estate.advertisement AS a USING (id)
LEFT JOIN real_estate.type AS t USING (type_id) 
   WHERE t.type = 'город' 
        AND a.days_exposition IS NOT NULL
  AND f.id IN (SELECT id FROM filtered_id)
GROUP BY month_end
ORDER BY month_end;

--Ad hoc задача № 3. Анализ рынка недвижимости Ленобласти

WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),
filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
  ),
  adv_count AS (
  SELECT c.city,
  COUNT (a.id) AS total_adv,
  ROUND (AVG (a.last_price / f.total_area)::numeric,2) AS avg_metr_cost,
  ROUND(AVG(f.total_area)::numeric, 2) AS avg_area,
  ROUND (AVG (a.days_exposition/30)::numeric, 2) AS adv_duration
  FROM real_estate.advertisement AS a
  LEFT JOIN real_estate.flats AS f USING (id)
  LEFT JOIN real_estate.city AS c USING (city_id)
  WHERE  c.city <> 'Санкт-Петербург' AND a.id IN (SELECT * FROM filtered_id)
  GROUP BY c.city
  ),
  adv_end_count AS (
  SELECT c.city,
  COUNT (a.id) AS total_adv_end
  FROM real_estate.advertisement AS a
  LEFT JOIN real_estate.flats AS f USING (id)
  LEFT JOIN real_estate.city AS c USING (city_id)
  WHERE  c.city <> 'Санкт-Петербург' AND a.id IN (SELECT * FROM filtered_id) AND a.days_exposition IS NOT NULL
  GROUP BY c.city
  )
  SELECT ac.city,
  ac.total_adv,
  aec.total_adv_end,
  ROUND ((aec.total_adv_end/ac.total_adv::numeric)*100,2) AS end_adv_share,
  ac.avg_metr_cost,
  ac.avg_area,
  ac.adv_duration,
  NTILE(100) OVER(ORDER BY  ac.total_adv DESC) AS rank_adv
  FROM adv_count AS ac 
  LEFT JOIN adv_end_count AS aec USING (city)
  WHERE aec.total_adv_end IS NOT NULL
  ORDER BY  ac.total_adv DESC
  LIMIT 15;
