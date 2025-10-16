--Q1 
--1871-2016 (145 years)
SELECT MAX(year), MIN(year) 
FROM homegames;

--Q2 
--Eddie Gaedel, 'Edward Carl', 43 inches tall, appeared in 1 game for the St. Louis Browns
SELECT namefirst, namelast, namegiven, g_all, t.name, MIN(height) AS smallest_player
FROM people p
INNER JOIN appearances a
USING (playerid)
INNER JOIN teams t
USING (teamid)
WHERE namegiven = 'Edward Carl'
GROUP BY namefirst, namelast, namegiven, g_all, t.name
ORDER BY smallest_player;

--Q3
-- David Price
SELECT namefirst, namelast, namegiven, schoolname, SUM(salary::numeric::money) as total_salary
FROM people p
INNER JOIN collegeplaying c
USING (playerid)
INNER JOIN schools s
USING (schoolid)
INNER JOIN salaries sl
USING (playerid)
WHERE schoolname = 'Vanderbilt University'
GROUP BY namefirst, namelast, namegiven, schoolname
ORDER BY total_salary DESC;

--Q4
SELECT 
	CASE WHEN pos = 'OF' THEN 'Outfield'
	 	 WHEN pos IN ('SS', '1B', '2B', '3B') THEN 'Infield'
		 WHEN pos IN ('P', 'C') THEN 'Battery'
	END AS position_groups, yearid, SUM(po) AS put_outs
FROM fielding
WHERE yearid = 2016
GROUP BY position_groups, yearid;

--Q5 From 1920's and up, strikeouts went up and home runs went down. Pre 1920 must have had some WILD games.
SELECT ROUND(SUM(so)::numeric / SUM(g / 2), 2) AS avg_strikeouts, ROUND(SUM(hr) / SUM(g / 2)::numeric ,2) AS avg_homeruns,
	CASE WHEN yearid BETWEEN 1920 AND 1929 THEN '1920s'
		 WHEN yearid BETWEEN 1930 AND 1939 THEN '1930s'
		 WHEN yearid BETWEEN 1940 AND 1949 THEN '1940s'
		 WHEN yearid BETWEEN 1950 AND 1959 THEN '1950s'
		 WHEN yearid BETWEEN 1960 AND 1969 THEN '1960s'
		 WHEN yearid BETWEEN 1970 AND 1979 THEN '1970s'
		 WHEN yearid BETWEEN 1980 AND 1989 THEN '1980s'
		 WHEN yearid BETWEEN 1990 AND 1999 THEN '1990s'
		 WHEN yearid BETWEEN 2000 AND 2009 THEN '2000s'
		 WHEN yearid BETWEEN 2010 AND 2019 THEN '2010s'
		 ELSE 'pre-1920' END AS decade
FROM teams
GROUP BY decade
ORDER BY decade;

--Q6 Chris Owings

SELECT namefirst,namelast,yearid,sb,cs, 
    (sb + cs) AS stolen_base_attempts, ROUND(sb::numeric * 100 / (sb + cs), 2) AS success_percentage
FROM batting INNER JOIN people USING(playerid)
WHERE (sb + cs) >= 20 AND yearid = 2016
ORDER BY success_percentage DESC;

--Q7
SELECT name, yearid, MAX(w) AS wins
FROM teams
WHERE yearid BETWEEN 1970 AND 2016
AND wswin = 'N'
GROUP BY yearid, name
ORDER BY wins DESC;

---
SELECT name, yearid, MIN(w) AS wins
FROM teams
WHERE yearid BETWEEN 1970 AND 2016
AND wswin = 'Y'
GROUP BY yearid, name
ORDER BY wins;

---
SELECT name, yearid, MIN(w) AS wins
FROM teams
WHERE yearid BETWEEN 1970 AND 2016 AND yearid != 1981
AND wswin = 'Y'
GROUP BY yearid, name
ORDER BY wins;

---
SELECT 
SUM(is_match) AS ws_and_most_wins, ROUND(100.0 * SUM(is_match) / COUNT(*), 1) AS percentage_ws
FROM (
SELECT yearid,
CASE WHEN MAX(CASE WHEN wswin = 'Y' THEN w END) = MAX(w) THEN 1 ELSE 0 END AS is_match
FROM teams
WHERE yearid BETWEEN 1970 AND 2016
AND yearid != 1981
GROUP BY yearid
ORDER BY yearid
)

--SELECT yearid,
--        teamid,
--		SUM(w) AS total_wins
--FROM teams
--WHERE yearid BETWEEN 1970 AND 2016 AND wswin = 'Y'
--GROUP BY yearid,teamid
--HAVING SUM(w) = MAX(w)

---8
SELECT SUM(h.attendance) / SUM(h.games) as avg_attendance, h.year, t.name, p.park_name
FROM homegames h
INNER JOIN parks p
USING(park)
INNER JOIN teams t 
ON h.team = t.teamid AND h.year = t.yearid
WHERE year = 2016 AND h.games > 10
GROUP BY h.year, t.name, p.park_name
ORDER BY avg_attendance DESC
LIMIT 5;

SELECT SUM(h.attendance) / SUM(h.games) as avg_attendance, h.year, t.name, p.park_name
FROM homegames h
INNER JOIN parks p
USING(park)
INNER JOIN teams t 
ON h.team = t.teamid AND h.year = t.yearid
WHERE year = 2016 AND h.games > 10
GROUP BY h.year, t.name, p.park_name
ORDER BY avg_attendance 
LIMIT 5;

---9 Jim Leyland and Davey Johnson

WITH winners AS (
SELECT playerid
FROM awardsmanagers
WHERE awardid = 'TSN Manager of the Year'
AND lgid IN ('AL', 'NL')
GROUP BY playerid
HAVING COUNT(DISTINCT lgid) = 2
)

SELECT am.yearid, m.lgid, am.awardid, t.name, p.namefirst, p.namelast
FROM winners w
INNER JOIN people p
ON w.playerid = p.playerid
INNER JOIN awardsmanagers am
ON w.playerid = am.playerid
INNER JOIN managers m
ON am.playerid = m.playerid AND am.yearid = m.yearid
INNER JOIN teams t 
ON m.yearid = t.yearid AND m.teamid = t.teamid AND m.lgid = t.lgid
WHERE awardid = 'TSN Manager of the Year'
ORDER BY p.namefirst, p.namelast, am.yearid;

---Q10
WITH years_played AS 
(SELECT DISTINCT playerid, namefirst, namelast, EXTRACT(YEAR FROM AGE(finalgame::date, debut::date)) AS years_total
FROM people
INNER JOIN batting
USING (playerid)
WHERE EXTRACT(YEAR FROM AGE(finalgame::date, debut::date)) >= 10
ORDER BY years_total DESC),

hr_total AS 
(SELECT playerid, SUM(hr) as hr_2016
FROM batting
WHERE yearid = 2016
GROUP BY playerid
HAVING SUM(hr) >= 1),

max_2016 AS 
(SELECT playerid, MAX(hr) AS max_hr
FROM batting
GROUP BY playerid)

SELECT p.namefirst, p.namelast, hr_2016 
from hr_total ht
INNER JOIN max_2016 m
ON ht.playerid = m.playerid
INNER JOIN years_played yp
ON ht.playerid = yp.playerid
INNER JOIN people p
ON ht.playerid = p.playerid
WHERE max_hr = hr_2016
ORDER BY hr_2016 DESC, namelast, namefirst;

---Q11 No correlation between wins and salaries
WITH num_of_wins AS(
SELECT teamid, yearid, SUM(w) as num_wins
FROM teams
WHERE yearid >= 2000
GROUP BY teamid, yearid
),
team_salaries AS(
SELECT yearid, teamid, SUM(salary::integer::money) as total_salary
FROM salaries
GROUP BY yearid, teamid
ORDER BY yearid
)

SELECT * 
FROM num_of_wins
INNER JOIN team_salaries
USING (teamid, yearid)
WHERE teamid = 'NYN'

---Q12 Yes, it looks as if when you are winning or win the previous season, you get a boost of fans. When losing or having a bad record
--- the previous year, fans drop and take a few years to recover in some cases. 
SELECT yearid, ghome, w, name, (attendance / ghome) AS per_game_avg_att
FROM teams
WHERE yearid >= 1980
AND name = 'New York Yankees'

---Q12b Yes, after winning a World Series, there is almost always a slight increase in fans

WITH wswin_att AS (
SELECT yearid, teamid, franchid, name, ghome, w, wswin, (attendance / ghome) AS per_game_avg_att
FROM teams
WHERE yearid >= 2000
AND wswin = 'Y'
),

next_year AS (
SELECT t.yearid, t.teamid, t.franchid, t.name, t.ghome, t.w, t.wswin, (t.attendance / t.ghome) AS per_game_avg_att
FROM teams t
INNER JOIN wswin_att w
ON t.franchid = w.franchid
AND t.yearid = w.yearid + 1)

SELECT *
FROM wswin_att
UNION ALL
SELECT *
FROM next_year
ORDER BY yearid, name;

---Q12C No correlation on increase in fans, if anything a lot of them decrease or are similar.

WITH playoff_att AS (
SELECT yearid, teamid, franchid, name, divwin, wcwin, (attendance / ghome) AS per_game_avg_att
FROM teams
WHERE yearid >= 2000
AND divwin = 'Y'
OR wcwin = 'Y'
),

next_year AS (
SELECT t.yearid, t.teamid, t.franchid, t.name, t.divwin, t.wcwin, (t.attendance / t.ghome) AS per_game_avg_att
FROM teams t
INNER JOIN playoff_att w
ON t.franchid = w.franchid
AND t.yearid = w.yearid + 1
WHERE t.yearid >= 2000)

SELECT *
FROM playoff_att
UNION ALL
SELECT *
FROM next_year
ORDER BY yearid, name;

---Q13 28% of pitchers are lefties. 
WITH rightthrowers AS 
(SELECT COUNT(p.throws) AS throws_right
FROM pitching pt
INNER JOIN people p
USING (playerid)
WHERE throws = 'R'
AND BFP >= 25),

leftthrowers AS 
(SELECT COUNT(p.throws) AS throws_left
FROM pitching pt
INNER JOIN people p
USING (playerid)
WHERE throws = 'L'
AND BFP >= 25)


SELECT playerid, (b.h + b.h2b + b.h3b + b.hr)  AS effectiveness
FROM batting b
INNER JOIN people p
USING (playerid)
INNER JOIN pitching pt
USING (playerid)
WHERE throws = 'L'

---Q13B Lefties gain a slight bump in Cy Young awards (33% wr) but righties are more likely to win it based off sheer numbers.
SELECT namefirst, namelast, awardid, yearid, throws
FROM awardsplayers a
INNER JOIN people p
USING (playerid)
WHERE awardid = 'Cy Young Award'
AND throws = 'L'

---Q13C At a 23% rate, Lefties do not seem to have any advantage to getting to the HOF. 
SELECT DISTINCT h.yearid, namefirst, namelast, inducted, throws
FROM halloffame h
INNER JOIN people p
USING (playerid)
INNER JOIN pitching pt
USING (playerid)
WHERE inducted = 'Y'
AND throws = 'R'
AND category = 'Player'
ORDER BY yearid

SELECT DISTINCT h.yearid, namefirst, namelast, inducted, throws
FROM halloffame h
INNER JOIN people p
USING (playerid)
INNER JOIN pitching pt
USING (playerid)
WHERE inducted = 'Y'
AND throws = 'L'
AND category = 'Player'
ORDER BY yearid

SELECT namefirst, namelast, weight, height
FROM people
ORDER BY weight DESC NULLS LAST


---Bonus
---Q1
SELECT DISTINCT lgid, teamid, (SELECT MAX(w) AS max_wins 
FROM teams 
WHERE lgid IN ('AL', 'NL'))
AND yearid = 2016