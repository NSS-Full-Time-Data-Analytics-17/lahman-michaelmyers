--1. What range of years for baseball games played does the provided database cover? 

SELECT MIN (yearid),MAX(yearid)
FROM teams;    --1871 till 2016

--2. Find the name and height of the shortest player in the database. How many games did he play in? What is the name of the team for which he played?
SELECT DISTINCT namefirst,
       namelast,
	   height AS height_inches,
	   name AS team,
	   g_all AS total_games
FROM people
INNER JOIN
appearances
USING (playerid)
INNER JOIN
teams
USING (teamid)
WHERE height = (SELECT MIN(height)
                FROM people);   --Eddie Gaedel, 43, St.Louis Browns team, Games played 1.


--review
-- 3. Find all players in the database who played at Vanderbilt University. 
-- Create a list showing each player’s first and last names as well as the total salary they earned in the major leagues. 
-- Sort this list in descending order by the total salary earned. 
-- Which Vanderbilt player earned the most money in the majors?


WITH vandy_players AS (
     SELECT DISTINCT playerid,namefirst,namelast
	 FROM people INNER JOIN collegeplaying USING (playerid)
	             INNER JOIN schools USING (schoolid)
	WHERE schoolname = 'Vanderbilt University')
SELECT namefirst,
       namelast,
	   SUM(salary)::numeric::money AS career_salary
FROM vandy_players
INNER JOIN salaries
USING (playerid)
GROUP BY namefirst,namelast
ORDER BY career_salary DESC;      --David Price $81,851,296.00

-- 4. Using the fielding table, group players into three groups based on their position: label players with position OF as "Outfield", those with position "SS", "1B", "2B", and "3B" as "Infield", and those with position "P" or "C" as "Battery". 
-- Determine the number of putouts made by each of these three groups in 2016.

SELECT
CASE WHEN pos = 'OF' THEN 'Outfield'
	WHEN pos IN ('SS','1B','2B','3B') THEN 'Infield'
	WHEN pos IN ('P','C') THEN 'Battery'
	ELSE 'Unspecified' END AS positions,
	sum(po)
FROM fielding
WHERE yearid = '2016'
GROUP BY positions;


-- 5. Find the average number of strikeouts per game by decade since 1920.
--Round the numbers you report to 2 decimal places. Do the same for home runs per game. Do you see any trends?

SELECT (yearid/10)*10 AS decade,
       SUM(so) AS total_strikeouts,
	   SUM(g)/2 AS total_games,
	   SUM(hr) AS total_hr,
	   ROUND(SUM(so)/SUM(g)::numeric/2,2) AS avg_so_by_decade,
	   ROUND(SUM(hr)/SUM(g)::numeric/2,2) AS avg_hr_by_decade
FROM teams
WHERE (yearid/10)*10 >=1920
GROUP BY decade
ORDER BY decade ;     --the average number of strikeouts per game increased slowly and steadily. This trend saw a slight dip in the 1970s and 1980s.

-- 6. Find the player who had the most success stealing bases in 2016, where __success__ is measured as the percentage of stolen base attempts which are successful. (A stolen base attempt results either in a stolen base or being caught stealing.) Consider only players who attempted _at least_ 20 stolen bases.

SELECT   namefirst,
         namelast,
         sb::numeric AS stolen_bases,
		 cs::numeric AS caught_stealing_bases,
         (sb+cs)::numeric AS total_attempts,  
		 ROUND((sb::numeric/(sb+cs)::numeric)*100,2) as success_percentage
FROM batting
INNER JOIN
people
USING (playerid)
WHERE yearid = '2016' and sb > '19'
ORDER by success_percentage DESC     -- Chris Owings 91.30%


-- 7.  From 1970 – 2016, what is the largest number of wins for a team that did not win the world series? 

SELECT name,
       (w) AS total_wins,
	   yearid
FROM teams
WHERE yearid BETWEEN '1970' AND '2016' AND wswin='N'
ORDER BY total_wins DESC
LIMIT 1;    --Seattle Mariners 116


-- What is the smallest number of wins for a team that did win the world series? Doing this will probably result in an unusually small number of wins for a world series champion – determine why this is the case. 

SELECT name,
      w AS total_wins,
      yearid
FROM teams
WHERE yearid BETWEEN '1970' AND '2016'  AND  wswin = 'Y'
ORDER BY total_wins
LIMIT 1;   --Los Angeles Dodgers 63.Number is small because there was a strike

-- Then redo your query, excluding the problem year. 
How often from 1970 – 2016 was it the case that a team with the most wins also won the world series?

SELECT name,
      w AS total_wins,
      yearid
FROM teams
WHERE yearid BETWEEN '1970' AND '2016' AND yearid<>1981  AND  wswin = 'Y'
ORDER BY total_wins
LIMIT 1   --St.Louis Cardinals 83

--. How often from 1970 – 2016 was it the case that a team with the most wins also won the world series? What percentage of the time?
SELECT 
       SUM(CASE WHEN w=max_wins AND wswin = 'Y' THEN 1 ELSE 0 END) AS winners,
       SUM (CASE WHEN w=max_wins AND wswin = 'N' THEN 1 ELSE 0 END) AS losers
FROM (SELECT yearid,w,wswin,MAX(w) OVER (PARTITION BY yearid) AS max_wins
      FROM teams
	  WHERE yearid BETWEEN 1970 AND 2016 AND yearid <> 1981)     --12 times out of 39

	  

WITH CTE AS (SELECT 
       SUM(CASE WHEN w=max_wins AND wswin = 'Y' THEN 1 ELSE 0 END) AS winners,
       SUM (CASE WHEN w=max_wins AND wswin = 'N' THEN 1 ELSE 0 END) AS losers
FROM (SELECT yearid,w,wswin,MAX(w) OVER (PARTITION BY yearid) AS max_wins
      FROM teams
	  WHERE yearid BETWEEN 1970 AND 2016 AND yearid <> 1981))
SELECT ROUND((winners*100.0)/(winners+losers),2)	  AS percentage
FROM CTE;       --23.53%

--Review
--8. Using the attendance figures from the homegames table, find the teams and parks which had the top 5 average attendance per game in 2016 
--(where average attendance is defined as total attendance divided by number of games). 
--Only consider parks where there were at least 10 games played. Report the park name, team name, and average attendance.
--Repeat for the lowest 5 average attendance.    
SELECT name,
       park_name,
	   SUM(homegames.attendance) AS total_attendance,
	   SUM(games) AS total_games,
	   SUM(homegames.attendance)/SUM(games) AS avg_attendance_by_game
FROM homegames
INNER JOIN
parks
USING (park)
INNER JOIN
teams
ON team= teamid AND park_name=teams.park 
WHERE year = 2016
GROUP BY park_name,name
HAVING SUM(games)> 9
ORDER BY avg_attendance_by_game DESC
LIMIT 5; 

SELECT name,
       park_name,
	   SUM(homegames.attendance) AS total_attendance,
	   SUM(games) AS total_games,
	   SUM(homegames.attendance)/SUM(games) AS avg_attendance_by_game
FROM homegames
INNER JOIN
parks
USING (park)
INNER JOIN
teams
ON team= teamid AND park_name=teams.park 
WHERE year = 2016
GROUP BY park_name,name
HAVING SUM(games)> 9
ORDER BY avg_attendance_by_game 
LIMIT 5; 
 


--9.Which managers have won the TSN Manager of the Year award in both the National League (NL) and the American League (AL)?
--Give their full name and the teams that they were managing when they won the award.

SELECT playerid AS managers,
       teamid,
	   name AS teams,
       namefirst,
	   namelast,
	   yearid,
	   lgid
FROM 	   
(SELECT playerid,      --Intersect set operator used to filter only those managers which won both leaues AL & NL
       namefirst,      -- THEN managers inner joined to awards managers to get TSN award winners
       namelast,       --THEN inner joined to people to get their full name 
	   yearid,         -- This is inner joined with another table which is filtered to get team,year,league,managers
	   lgid
FROM (SELECT playerid
FROM awardsmanagers
WHERE awardid = 'TSN Manager of the Year' AND lgid='AL'
INTERSECT
SELECT playerid
FROM awardsmanagers
WHERE awardid = 'TSN Manager of the Year' AND lgid='NL') AS managers
INNER JOIN
awardsmanagers
USING (playerid)
INNER JOIN people
USING (playerid)
WHERE awardid LIKE 'TSN%') AS table1
INNER JOIN
(SELECT teamid,yearid,lgid,playerid
FROM managers
WHERE lgid IN ('AL','NL')) AS table2
USING (playerid,yearid,lgid)
INNER JOIN
teams
USING (teamid,lgid,yearid)   --Jim Leyland in 1988,1990,1992,2006 AND Davey Johnson in 1997,2012


--10. Find all players who hit their career highest number of home runs in 2016.
--Consider only players who have played in the league for at least 10 years, and who hit at least one home run in 2016. 
--Report the players' first and last names and the number of home runs they hit in 2016.

SELECT *
FROM batting;


SELECT namefirst,
	   namelast,
       SUM(hr) AS total_homerun
FROM batting
INNER JOIN
people 
USING (playerid)
WHERE yearid = 2016 AND hr >= 1 AND  EXTRACT(YEAR FROM AGE('2016-01-01'::DATE, debut::DATE)) >= 10
GROUP BY namefirst,namelast
INTERSECT
SELECT namefirst,
	   namelast,
       MAX(hr) AS max_homerun
FROM batting
INNER JOIN
people 
USING (playerid)
GROUP BY namefirst,namelast
ORDER BY total_homerun DESC   --EDWIN Encarnacion 42


--11. Is there any correlation between number of wins and team salary? 
--Use data from 2000 and later to answer this question. As you do this analysis, keep in mind that salaries across the whole league tend to increase together, so you may want to look on a year-by-year basis.


DROP VIEW salary_wins;
CREATE VIEW salary_wins AS
(WITH CTE AS (SELECT yearid,
       teamid,
       SUM(salary) AS total_salary,
	   SUM(w) AS total_wins
FROM salaries
INNER JOIN 
managers
USING (yearid,teamid)
WHERE yearid > 1999
GROUP BY yearid,teamid
ORDER BY yearid)
SELECT *,
       SUM(total_salary) OVER (PARTITION BY teamid ORDER BY yearid ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS increasing_salary,
	   SUM(total_wins) OVER (PARTITION BY teamid ORDER BY yearid ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS increasing_win
FROM CTE);	   

SELECT *,
      ROUND(increasing_salary::numeric/increasing_win::numeric,2) AS avg_salary_per_game
FROM salary_wins



--Does there appear to be any correlation between attendance at home games and number of wins
 SELECT name,
	    yearid,
	    w,
		SUM(attendance)/SUM(ghome) AS avg_attendance_per_game
FROM teams
WHERE yearid >= 2000
GROUP BY name,yearid,w
ORDER BY name,yearid



--Do teams that win the world series see a boost in attendance the following year
SELECT t1.yearid AS wswin_year,
       t1.name AS ws_winner,
	   t1.attendance ws_year_attendance,
       t2.yearid AS year_after_wswin,
	    t2.name AS ws_winner_year_after,
	   t2.attendance AS year_after_wswin_attendance
FROM teams AS t1
LEFT JOIN
teams AS t2
USING (teamid)
WHERE t1.yearid + 1 = t2.yearid AND t1.wswin = 'Y' AND (t1.yearid >= 2000 AND t2.yearid >2000);
	   
-- What about teams that made the playoffs? Making the playoffs means either being a division winner or a wild card winner.
SELECT t1.yearid AS wswin_year,
       t1.name AS ws_winner,
	   t1.attendance ws_year_attendance,
       t2.yearid AS year_after_wswin,
	    t2.name AS ws_winner_year_after,
	   t2.attendance AS year_after_wswin_attendance
FROM teams AS t1
LEFT JOIN
teams AS t2
USING (teamid)
WHERE t1.yearid + 1 = t2.yearid AND (t1.divwin ='Y' OR t1.lgwin = 'Y') AND (t1.yearid >= 2000 AND t2.yearid >2000);

--13. It is thought that since left-handed pitchers are more rare, causing batters to face them less often, that they are more effective. 
--Investigate this claim and present evidence to either support or dispute this claim.
--First, determine just how rare left-handed pitchers are compared with right-handed pitchers.
--Are left-handed pitchers more likely to win the Cy Young Award? Are they more likely to make it into the hall of fame?
WITH CTE AS (SELECT
       SUM(CASE WHEN throws = 'L' THEN 1 ELSE 0 END) AS left_pitchers,
	   SUM(CASE WHEN throws = 'R' THEN 1 ELSE 0 END) AS right_pitchers
FROM((SELECT playerid
FROM pitching
INTERSECT
SELECT playerid
FROM people)
INNER JOIN
people
USING (playerid)))
SELECT ROUND((left_pitchers*100.0)/(left_pitchers + right_pitchers),2) AS left_percentage
FROM CTE;    --27.27%




WITH CTE AS (SELECT
             SUM(CASE WHEN throws= 'L' AND awardid= 'Cy Young Award' THEN 1 ELSE 0 END) AS left_pitchers,
             SUM(CASE WHEN throws= 'R' AND awardid= 'Cy Young Award' THEN 1 ELSE 0 END) AS right_pitchers
FROM(SELECT *
FROM (SELECT playerid
      FROM pitching
	  INTERSECT
	  SELECT playerid
	  FROM people)
INNER JOIN
people
USING (playerid))
INNER JOIN 
awardsplayers
USING (playerid))
SELECT ROUND((left_pitchers*100.0)/(left_pitchers + right_pitchers),2) AS left_pitchers_award_percentage
FROM CTE;      --33.04%



WITH CTE AS (SELECT  SUM(CASE WHEN throws='L' AND inducted='Y' AND category='Player' THEN 1 ELSE 0 END) AS left_pitchers,
        SUM(CASE WHEN throws='R' AND inducted='Y' AND category='Player' THEN 1 ELSE 0 END) AS right_pitchers
FROM(SELECT playerid,throws
FROM(
SELECT playerid
FROM pitching
INTERSECT
SELECT playerid
FROM people)
INNER JOIN
people
USING (playerid))
INNER JOIN
halloffame
USING (playerid))
SELECT ROUND((left_pitchers*100.0)/(left_pitchers + right_pitchers),2) AS percentage
FROM CTE;         --23.40%


 

--<Write a correlated subquery here that will pull the teamid for the team with the highest number of wins from each league>
						
SELECT t1.lgid,
       t1.teamid,
	   w
FROM teams AS t1
JOIN
(SELECT lgid,
        MAX(w) AS max_wins
		FROM teams
		WHERE yearid = 2016
		GROUP BY lgid) AS t2
ON t1.lgid = t2.lgid AND t1.w = t2.max_wins
WHERE yearid =2016;


--c. If you are interested in pulling in the top (or bottom) values by group, you can also use the DISTINCT ON expression 
-- Rewrite your previous query into one which uses DISTINCT ON to return the top team by league in terms of number of wins in 2016.
--Your query should return the league, the teamid, and the number of wins.
SELECT DISTINCT ON (lgid)
       lgid,
	   teamid,
	   w AS number_of_wins
FROM teams
WHERE yearid=2016
ORDER BY lgid,w DESC;
	   
	   
--Rewrite your previous query using the LATERAL keyword so that your result shows the teamid and number of wins for the team with the most wins from each league in 2016. 
SELECT t1.lgid,
       t2.teamid,
	   t2.w
FROM ( SELECT DISTINCT lgid FROM teams WHERE yearid=2016) AS t1
LEFT JOIN LATERAL (SELECT teamid,
                           w
		FROM teams
		WHERE t1.lgid=lgid AND yearid = 2016
		ORDER BY w DESC
		LIMIT 1) AS t2 ON TRUE
			
--a. Write a query which, for each player in the player table, 
--assembles their birthyear, birthmonth, and birthday into a single column called birthdate which is of the date type.

SELECT namefirst || ' ' || namelast AS player,
       MAKE_DATE(birthyear,birthmonth,birthday) AS birthdate
FROM people
ORDER BY birthdate DESC NULLS LAST;

--b. Use your previous result inside a subquery using LATERAL to calculate for each player their age at debut and age at retirement.
SELECT p1.player,
       p2.debut_age,
	   p2.retirement_age
FROM (SELECT namefirst || ' ' || namelast AS player,
       MAKE_DATE(birthyear,birthmonth,birthday) AS birthdate,
	   debut,
	   finalgame
FROM people) AS p1
LEFT JOIN LATERAL (SELECT player,
                AGE(TO_DATE(debut,'YY-MM-DD'),birthdate) AS debut_age,
                AGE(TO_DATE(finalgame,'YY-MM-DD'),birthdate) AS retirement_age) AS p2 ON TRUE

				
--c. Who is the youngest player to ever play in the major leagues?
WITH CTE AS (SELECT p1.player,
       p2.debut_age,
	   p2.retirement_age
FROM (SELECT namefirst || ' ' || namelast AS player,
       MAKE_DATE(birthyear,birthmonth,birthday) AS birthdate,
	   debut,
	   finalgame
FROM people) AS p1
LEFT JOIN LATERAL (SELECT player,
                AGE(TO_DATE(debut,'YY-MM-DD'),birthdate) AS debut_age,
                AGE(TO_DATE(finalgame,'YY-MM-DD'),birthdate) AS retirement_age) AS p2 ON TRUE)
SELECT player,
       debut_age
FROM CTE
WHERE debut_age = (SELECT MIN(debut_age)
                   FROM CTE)       --Joe Nuxhall 15yrs 10 months 11 days


--d. Who is the oldest player to player in the major leagues? You'll likely have a lot of null values resulting in your age at retirement calculation.				   
WITH CTE AS (SELECT p1.player,
       p2.debut_age,
	   p2.retirement_age
FROM (SELECT namefirst || ' ' || 'namelast' AS player,
             MAKE_DATE(birthyear,birthmonth,birthday) AS birthdate,
	         debut,
	         finalgame
		FROM people) AS p1
LEFT JOIN LATERAL ( SELECT player,
                 AGE(TO_DATE(debut,'YY-MM-DD'),birthdate) AS debut_age,
                 AGE(TO_DATE(finalgame,'YY-MM-DD'),birthdate) AS retirement_age) AS p2 ON TRUE)
SELECT player,
       retirement_age
FROM CTE
WHERE retirement_age = (SELECT MAX(retirement_age)
                        FROM CTE)       --Satchel Namelast 59yrs 2months 18 days

						
	  
	   
















