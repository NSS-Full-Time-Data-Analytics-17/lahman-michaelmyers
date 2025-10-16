--Q1.) 1871-2016
SELECT MAX(year) AS latest_year , MIN(year) AS earliest_year
FROM homegames;

--Q2.) 'Eddie Gaedel' AKA 'Edward Carl', 1 game played for the St.Louis Browns
SELECT namefirst, namelast, namegiven, g_all, t.name, MIN(height) AS smallest_player
FROM people p
INNER JOIN appearances a
USING (playerid)
INNER JOIN teams t
USING (teamid)
WHERE namegiven = 'Edward Carl'
GROUP BY namefirst, namelast, namegiven, g_all, t.name
ORDER BY smallest_player;

--Q3.) David Price earned $245,553,888.00
SELECT namefirst,namelast,namegiven,SUM(salary)::numeric::money AS total_salary
FROM people 
INNER JOIN collegeplaying
USING(playerid)
INNER JOIN schools
USING(schoolid)
INNER JOIN salaries
USING(playerid)
WHERE schoolname = 'Vanderbilt University'
GROUP BY namefirst,namelast,namegiven
ORDER BY total_salary DESC;

--Q4.) Battery 41424, Infield 58934, Outfield 29560 
SELECT 
      CASE WHEN pos = 'OF' THEN 'Outfield'
	       WHEN pos IN('SS','1B','2B','3B') THEN 'Infield'
		   WHEN pos IN('C','P') THEN 'Battery'
		   END AS pos_group, SUM(po) AS put_outs_2016
FROM fielding
WHERE yearid = 2016
GROUP BY pos_group;

--Q5.) Fromn 1920 to 2010s the HR's per game Increased and the SO's per game Increased exponentially.
SELECT ROUND(SUM(hra)::numeric / SUM(g / 2) ,2) AS hr_per_game, ROUND(SUM(soa)::numeric / SUM(g / 2),2) AS so_per_game,
      CASE WHEN yearid BETWEEN 1920 AND 1929 THEN '1920s'
	       WHEN yearid BETWEEN 1930 AND 1939 THEN '1930s'
		   WHEN yearid BETWEEN 1940 AND 1949 THEN '1940s'
		   WHEN yearid BETWEEN 1950 AND 1959 THEN '1950s'
		   WHEN yearid BETWEEN 1960 AND 1969 THEN '1960s'
		   WHEN yearid BETWEEN 1970 AND 1979 THEN '1970s'
		   WHEN yearid BETWEEN 1980 AND 1989 THEN '1980s'
		   WHEN yearid BETWEEN 1990 AND 1999 THEN '1990s'
		   WHEN yearid BETWEEN 2000 AND 2009 THEN '2000s'
		   WHEN yearid BETWEEN 2010 AND 2016 THEN '2010s'
		   ELSE 'pre 1920' END AS decades
FROM teams
GROUP BY decades
ORDER BY decades;

--Q6.) Chris Owings had a 91.30 percent success rate stealing 21 out of his 23 total attempts.
SELECT namefirst,namelast,yearid,sb,cs, 
    (sb + cs) AS stolen_base_attempts, ROUND(sb::numeric * 100 / (sb + cs), 2) AS success_percentage
FROM batting INNER JOIN people USING(playerid)
WHERE (sb + cs) >= 20 AND yearid = 2016
ORDER BY success_percentage DESC;

--Q7a.) The 2001 seattle mariners won 116 games and did not win the world series
WITH non_winners AS (
SELECT yearid,name, MAX(w) AS max_wins_non_winner
FROM teams
WHERE yearid BETWEEN 1970 AND 2016
      AND wswin = 'N'
GROUP BY yearid,name
ORDER BY max_wins_non_winner DESC 
)

SELECT *
FROM non_winners;
--Q7b.) The 1981 dodgers won 63 games and won the world series
WITH winners AS (
SELECT yearid,name, MIN(w) AS min_wins_winner
FROM teams
WHERE yearid BETWEEN 1970 AND 2016
      AND wswin = 'Y'
GROUP BY yearid,name
ORDER BY min_wins_winner  
)

SELECT *
FROM winners;
--Q7c.) 12 of the 46 years the team with the most wins won the world series, which is 26.1 percent
SELECT 
    SUM(is_match) AS ws_and_most_wins,
    ROUND(100.0 * SUM(is_match) / COUNT(*), 1) AS percentage_ws
FROM (
    SELECT yearid,
        CASE WHEN MAX(CASE WHEN wswin = 'Y' THEN w END) = MAX(w) THEN 1 ELSE 0 END AS is_match
    FROM teams
    WHERE yearid BETWEEN 1970 AND 2016
      AND yearid != 1981
    GROUP BY yearid
	ORDER BY yearid
)

--Q8a.) Highest AVG attendance was Dodger Stadium at 45719 fans per game
SELECT p.park_name, t.name, (SUM(h.attendance) / SUM(h.games)) AS avg_attendance
FROM homegames AS h
   INNER JOIN parks AS p ON h.park = p.park
   INNER JOIN teams AS t ON t.teamid = h.team AND t.yearid = h.year
WHERE h.year = 2016 AND h.games >= 10
GROUP BY p.park_name, t.name
ORDER BY avg_attendance DESC
LIMIT 5;
--Q8b.) Lowest AVG attendance was Tropicana Field at 15878 fans per game
SELECT p.park_name, t.name, (SUM(h.attendance) / SUM(h.games)) AS avg_attendance
FROM homegames AS h
INNER JOIN parks AS p ON h.park = p.park
INNER JOIN teams AS t ON t.teamid = h.team AND t.yearid = h.year
WHERE h.year = 2016 AND h.games >= 10
GROUP BY p.park_name, t.name
ORDER BY avg_attendance 
LIMIT 5;

--Q9.) Davey Johnson Managed the Baltimore Orioles and Washington Nationals, Jim Leyland Managed the Pittsburgh Pirates and the Detroit Tigers. 
WITH qualifying_managers AS (
    SELECT playerid
    FROM awardsmanagers
    WHERE awardid = 'TSN Manager of the Year'
      AND lgid IN ('AL', 'NL')
    GROUP BY playerid
    HAVING COUNT(DISTINCT lgid) = 2
)
SELECT p.namefirst, p.namelast, a.yearid, a.lgid, t.name
FROM qualifying_managers AS q
     INNER JOIN people AS p ON q.playerid = p.playerid
     INNER JOIN awardsmanagers AS a ON q.playerid = a.playerid
     INNER JOIN managers AS m ON a.playerid = m.playerid AND a.yearid = m.yearid
     INNER JOIN teams AS t ON m.yearid = t.yearid AND m.teamid = t.teamid AND m.lgid = t.lgid
WHERE a.awardid = 'TSN Manager of the Year'
ORDER BY p.namefirst, p.namelast, a.yearid;

--Q10.) 9 players had their careeer high hr in 2016
WITH hr_qualified AS(
   SELECT playerid, SUM(hr) AS hr_2016
   FROM batting
   WHERE yearid = 2016
   GROUP BY playerid
   HAVING SUM(hr) >= 1 
),
max_hr AS(
   SELECT playerid,MAX(hr) AS max_hr_szn
   FROM batting
   GROUP BY playerid
),
num_years_played AS(
   SELECT playerid, COUNT(DISTINCT yearid) AS years_played
   FROM (SELECT playerid, yearid FROM batting
          UNION 
		 SELECT playerid, yearid FROM appearances) AS combined
   GROUP BY playerid
   HAVING COUNT(DISTINCT yearid) >= 10
)
SELECT namefirst, namelast, hr_2016
FROM hr_qualified AS h
   INNER JOIN max_hr AS m ON h.playerid = m.playerid
   INNER JOIN num_years_played AS n ON h.playerid = n.playerid
   INNER JOIN people AS p ON h.playerid = p.playerid
WHERE hr_2016 = max_hr_szn
ORDER BY hr_2016 DESC, namelast, namefirst;

--Q11.) No Correlation directly between wins and salary
WITH num_of_wins AS(
    SELECT teamid,yearid, SUM(w) AS num_wins
	FROM teams 
	WHERE yearid >= 2000
	GROUP BY teamid,yearid
),
team_salaries AS(
    SELECT teamid, yearid, SUM(salary)::numeric::money AS team_salary
	FROM salaries
	WHERE yearid >= 2000
	GROUP BY teamid, yearid
)
SELECT n.teamid, n.yearid, num_wins, team_salary
FROM num_of_wins AS n
INNER JOIN team_salaries AS ts ON n.teamid = ts.teamid AND n.yearid = ts.yearid
GROUP BY n.teamid, n.yearid, num_wins, team_salary
ORDER BY yearid, team_salary DESC

--Q12a.) Yes, there is a correlation between number of wins and attendance per season. Note that larger market size teams have more fans during win highs and win lows.
WITH home_attendance AS(
    SELECT name,yearid,(SUM(attendance) / SUM(ghome)) AS attendance_per_game
	FROM teams
	WHERE yearid >= 2000
	GROUP BY name, yearid
)
SELECT t.name, h.yearid, t.w, attendance_per_game
FROM teams AS t
    INNER JOIN home_attendance AS h ON t.name = h.name AND t.yearid = h.yearid
GROUP BY t.name, h.yearid, t.w, attendance_per_game
ORDER BY t.w DESC
--Q12b.)After a World Series win attendence seems to increase. After a Divisional Playoff win or a Wildcard win, attendence stays relatively similar in the next year.
WITH home_attendance AS (
    SELECT name, yearid, (SUM(attendance) / SUM(ghome)) AS attendance_per_game
    FROM teams
    WHERE yearid >= 2000
    GROUP BY name, yearid
),
next_year_attendance AS (
    SELECT t.name, t.yearid,
        LEAD(h.attendance_per_game) OVER (PARTITION BY t.name ORDER BY t.yearid) AS next_year_attendance_per_game
    FROM teams AS t
    INNER JOIN home_attendance AS h 
        ON t.name = h.name AND t.yearid = h.yearid
    WHERE t.yearid >= 2000
      AND t.yearid < (SELECT MAX(yearid) FROM teams) 
)
SELECT n.name, n.yearid, t.w,h.attendance_per_game, n.next_year_attendance_per_game
FROM next_year_attendance AS n
     INNER JOIN teams AS t ON n.name = t.name AND n.yearid = t.yearid
	 INNER JOIN home_attendance AS h ON h.name = n.name ANd h.yearid = n.yearid
WHERE t.wswin = 'Y'
ORDER BY n.yearid DESC;
    
--Q13a.) Around 72.46 percent of pitchers are righties and 27.49 are lefties post 2000s era.
WITH pitcher_hands AS (
    SELECT p.playerid, pe.throws, SUM(p.ipouts) AS total_ipouts
    FROM pitching AS p
         INNER JOIN people AS pe ON p.playerid = pe.playerid
    WHERE p.yearid BETWEEN 2000 AND 2016
      AND p.g >= 10  
    GROUP BY p.playerid, pe.throws
    HAVING SUM(p.ipouts) > 0 
)
SELECT throws AS handing, COUNT(*) AS num_pitchers, ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percent_pitchers,
    SUM(total_ipouts) AS total_ipouts, ROUND(100.0 * SUM(total_ipouts) / SUM(SUM(total_ipouts)) OVER (), 2) AS pct_innings
FROM pitcher_hands
GROUP BY throws
ORDER BY percent_pitchers DESC;
--Q13b.) Lefties have a slightly lower AVG ERA than righties.
WITH qualified_pitchers AS (
    SELECT p.playerid, pe.throws, SUM(p.ipouts) / 3.0 AS total_ip, SUM(p.er) / NULLIF(SUM(p.ipouts) / 27.0, 0) AS career_era 
    FROM pitching AS p
        INNER JOIN people AS pe ON p.playerid = pe.playerid
    WHERE p.yearid >= 1950
    GROUP BY p.playerid, pe.throws
    HAVING SUM(p.ipouts) / 3.0 >= 500
)
SELECT throws AS handing, COUNT(*) AS num_pitchers, ROUND(AVG(career_era), 3) AS avg_career_era
FROM qualified_pitchers
GROUP BY throws
ORDER BY avg_career_era ASC;
--Q13c.) Its slighly more probable that lefties win the Cy young award with 31.17 percent of winners being left handed, however only making up 27.49 percent of all pitchers
WITH cy_winners AS (
    SELECT a.playerid, p.throws, COUNT(*) AS num_awards
    FROM awardsplayers AS a
       INNER JOIN people AS p ON a.playerid = p.playerid
    WHERE a.awardid = 'Cy Young Award'
      AND a.yearid >= 1956
    GROUP BY a.playerid, p.throws
)
SELECT throws AS handing, COUNT(*) AS num_winners, SUM(num_awards) AS total_awards,
   ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percent_winners
FROM cy_winners
GROUP BY throws
ORDER BY percent_winners DESC;
--Q13d.) Lefty pitchers make up about 22.22 percent of HOF pitchers so its considerably less than the total percentage of lefty pitchers.
WITH hof_pitchers AS (
    SELECT DISTINCT h.playerid, pe.throws
    FROM halloffame AS h
       INNER JOIN people AS pe ON h.playerid = pe.playerid
       INNER JOIN pitching AS p ON h.playerid = p.playerid 
    WHERE h.category = 'Player'
      AND h.inducted = 'Y'
    GROUP BY h.playerid, pe.throws
    HAVING SUM(p.ipouts) >= 1000 
)
SELECT throws AS handing, COUNT(*) AS num_hof_pitchers,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percent_hof
FROM hof_pitchers
GROUP BY throws
ORDER BY percent_hof DESC;