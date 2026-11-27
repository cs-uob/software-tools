ATTACH DATABASE 'Census.db' AS Census;
ATTACH DATABASE 'Elections.db' AS Elections;

-- EASY ELECTIONS QUESTIONS

-- EE1: names of all parties, ordered by name
SELECT name FROM Elections.Party ORDER BY name;

-- EE2: names of all parties that stood in bedminster ward
SELECT Elections.Party.name 
FROM Elections.Party 
  JOIN Elections.Candidate ON Elections.Party.id = Elections.Candidate.party
  JOIN Elections.Ward ON Elections.Candidate.ward = Elections.Ward.id
WHERE Elections.Ward.name = 'Bedminster';

-- EE3: votes for Labour in Stockwood ward
SELECT Elections.Candidate.votes
FROM Elections.Party 
  JOIN Elections.Candidate ON Elections.Party.id = Elections.Candidate.party
  JOIN Elections.Ward ON Elections.Candidate.ward = Elections.Ward.id
WHERE Elections.Ward.name = 'Stockwood' 
  AND Elections.Party.name = 'Labour';

-- EE4: name, party and #votes for candidates in Southville ward, ordered by
-- descending votes.
SELECT Elections.Candidate.name AS candidate, Elections.Party.name AS party, Elections.Candidate.votes
FROM Elections.Party 
  JOIN Elections.Candidate ON Elections.Party.id = Elections.Candidate.party
  JOIN Elections.Ward ON Elections.Candidate.ward = Elections.Ward.id
WHERE Elections.Ward.name = 'Southville' 
ORDER BY Elections.Candidate.votes DESC;

-- EE5: name, party, votes for winner in Knowle ward
SELECT Elections.Candidate.name AS candidate, Elections.Party.name AS party, Elections.Candidate.votes
FROM Elections.Party 
  JOIN Elections.Candidate ON Elections.Party.id = Elections.Candidate.party
  JOIN Elections.Ward ON Elections.Candidate.ward = Elections.Ward.id
WHERE Elections.Ward.name = 'Knowle' 
ORDER BY Electinos.Candidate.votes DESC
LIMIT 1;


-- EASY CENSUS QUESTIONS

-- EC1: Find name, code for CLU, region, country containing Cabot ward
SELECT Census.County.name AS county, Census.County.code AS countycode, 
       Census.Region.name AS region, Census.Region.code AS regioncode,
       Census.Country.name AS country, Census.Country.code AS countrycode
FROM Census.Ward
  JOIN Census.County ON Census.Ward.parent = Census.County.code
  JOIN Census.Region ON Census.County.parent = Census.Region.code
  JOIN Census.Country ON Census.County.country = Census.Country.code
WHERE Census.Ward.name = 'Cabot';

-- EC2: number of women managers in Cabot
-- Is 1 or 0 male/female? Not specified, but patterns in occupation data
-- suggest 1 is female. 
SELECT Census.Statistic.data
FROM Census.Ward
   JOIN Census.Statistic ON Census.Statistic.wardId = Census.Ward.code
   JOIN Census.Occupation ON Census.Statistic.occId = Census.Occupation.id
WHERE Census.Ward.name = 'Cabot'
 AND Census.Statistic.gender = 1
 AND Census.Occupation.name LIKE '%manager%';

-- EC3: Stoke Bishop, number of men in each occupation class
SELECT  Census.Occupation.name,
	Census.Statistic.data as number
FROM Census.Ward
   JOIN Census.Statistic ON Census.Statistic.wardId = Census.Ward.code
   JOIN Census.Occupation ON Census.Statistic.occId = Census.Occupation.id
WHERE Census.Ward.name = 'Stoke Bishop'
  AND Census.Statistic.gender = 0;


-- HARD ELECTIONS QUESTIONS

-- HE1: total votes cast
SELECT sum(votes) FROM Elections.Candidate;

-- HE2: votes cast in Windmill Hill, and percentage of electorate
-- You need the 100.0 * to get an accurate result.
SELECT sum(votes) AS votes, round(100.0 * sum(votes)/Elections.Ward.electorate,2) AS percentage
FROM Elections.Candidate
  JOIN Elections.Ward ON Elections.Ward.id = Elections.Candidate.ward
WHERE Elections.Ward.name = 'Windmill Hill';

-- HE3: name, party and vote %age for all candidates in Southville ward
-- Need a subquery to calculate the total (total votes are not total electorate)
SELECT Candidate.name AS candidate, 
	Party.name AS party, 
	round(100.0 * Candidate.votes/total,2) AS percentage
FROM Party 
  JOIN Candidate ON Party.id = Candidate.party
  JOIN Elections.Ward ON Candidate.ward = Elections.Ward.id,
  (
	SELECT sum(Candidate.votes) AS total
	FROM Candidate JOIN Elections.Ward ON Candidate.ward = Elections.Ward.id 
	WHERE Ward.name = 'Southville'
  )
WHERE Ward.name = 'Southville' 
ORDER BY percentage DESC;

-- HE4: percentage of votes cast for Conservative party in each ward
-- Need a different subquery here to calculate per-ward totals, and then join to
-- those subquery results.
SELECT Elections.Ward.name, 
       round(100.0 * Elections.Candidate.votes / tvotes,2) AS percentage
FROM Elections.Party 
  JOIN Elections.Candidate ON Elections.Party.id = Elections.Candidate.party
  JOIN Elections.Ward ON Candidate.ward = Elections.Ward.id
  JOIN (
	SELECT Candidate.ward as tward, sum(Candidate.votes) as tvotes 
	FROM Candidate 
	GROUP BY Candidate.ward
  ) ON Elections.Candidate.ward = tward
WHERE Elections.Party.name = 'Conservative'
ORDER BY percentage DESC;

-- HE5: Rank that Labour obtained in Whitchurch Park
-- Requires use of rank() function as well as a subquery
SELECT rank FROM (
	SELECT Candidate.name AS candidate, Party.name AS party, Candidate.votes, 
	rank() OVER (ORDER BY votes DESC ) AS rank
	FROM Party 
	  JOIN Candidate ON Party.id = Candidate.party
	  JOIN Elections.Ward ON Candidate.ward = Elections.Ward.id
	WHERE Ward.name = 'Whitchurch Park' 
	ORDER BY Candidate.votes DESC
) WHERE party = 'Labour';

-- HE6: total votes for each party
-- Simple GROUP BY.
SELECT Elections.Party.name AS party, 
       sum(Elections.Candidate.votes) AS votes
FROM Elections.Party 
  JOIN Elections.Candidate ON Elections.Party.id = Elections.Candidate.party
GROUP BY Elections.Party.name;

-- HE7: ward and difference betweeen Green and Labour, for wards where Greens
-- beat Labour
-- Requires calculation from two subqueries. (I think?)
SELECT Elections.Ward.name, greenvotes-labourvotes AS difference
FROM Elections.Ward 
  JOIN (
	SELECT Elections.Ward.id AS lid, Elections.Candidate.votes AS labourvotes
	FROM Elections.Party 
	  JOIN Elections.Candidate ON Elections.Party.id = Elections.Candidate.party
	  JOIN Elections.Ward ON Candidate.ward = Elections.Ward.id
	WHERE Elections.Party.name = 'Labour'
  ) ON Elections.Ward.id = lid
  JOIN (
	SELECT Elections.Ward.id AS gid, Elections.Candidate.votes AS greenvotes
	FROM Elections.Party 
	  JOIN Elections.Candidate ON Elections.Party.id = Elections.Candidate.party
	  JOIN Elections.Ward ON Candidate.ward = Elections.Ward.id
	WHERE Elections.Party.name = 'Green'
  ) ON Elections.Ward.id = gid
WHERE difference > 0
ORDER BY difference DESC;


-- HARD CENSUS QUESTIONS

-- HC1: women who work in sales in Cabot ward
SELECT Census.Statistic.data 
FROM Census.Statistic
  JOIN Census.Ward ON Census.Statistic.wardId = Census.Ward.code
  JOIN Census.Occupation ON Census.Statistic.occId = Census.Occupation.id
WHERE Census.Statistic.gender = 1
  AND Census.Occupation.name LIKE '%Sales%'
  AND Census.Ward.name = 'Cabot';

-- HC2: total people who work in sales in Cabot ward
SELECT sum(Census.Statistic.data) AS people 
FROM Census.Statistic
  JOIN Census.Ward ON Census.Statistic.wardId = Census.Ward.code
  JOIN Census.Occupation ON Census.Statistic.occId = Census.Occupation.id
WHERE Census.Occupation.name LIKE '%Sales%'
  AND Census.Ward.name = 'Cabot';

-- HC3: total people working in leisure in Bristol county
SELECT sum(Census.Statistic.data) as people 
FROM Census.Statistic
  JOIN Census.Ward ON Census.Statistic.wardId = Census.Ward.code
  JOIN Census.County ON Census.Ward.parent = Census.County.code
  JOIN Census.Occupation ON Census.Statistic.occId = Census.Occupation.id
WHERE Census.Occupation.name LIKE '%leisure%'
  AND Census.County.name LIKE '%Bristol%';

-- HC4: all occupations and total people for Cabot
SELECT Census.Occupation.name as occupation,
       sum(Census.Statistic.data) as people
FROM Census.Occupation
  LEFT JOIN Census.Statistic ON Census.Occupation.id = Census.Statistic.occId
  JOIN Census.Ward ON Census.Statistic.wardId = Census.Ward.code
WHERE Census.Ward.name = 'Cabot'
GROUP BY Census.Occupation.name;

-- HC5: population, name, clu name for ward with smallest working population
-- Classic subquery requirement, but here I use a WITH construct to create a
-- common table to help with the next Q.
WITH WorkerCounts AS ( 
	SELECT  Census.Ward.code AS scode,
		Census.Ward.name AS sname,
		sum(Census.Statistic.data) AS workers,
		Census.County.name AS county
	FROM Census.Statistic
	  JOIN Census.Ward ON Census.Statistic.wardId = Census.Ward.code
	  JOIN Census.County ON Census.Ward.parent = Census.County.code
	GROUP BY Census.Ward.code 
)
SELECT min(workers) AS workingpopulation, sname AS ward, county
FROM WorkerCounts; 

-- HC6: same as above, but with one row for smallest and one for largest
-- Requires the use of UNION. WITH construct not entirely necessary but helps
-- reduce repetition.
WITH WorkerCounts AS ( 
	SELECT  Census.Ward.code AS scode,
		Census.Ward.name AS sname,
		sum(Census.Statistic.data) AS workers,
		Census.County.name AS county
	FROM Census.Statistic
	  JOIN Census.Ward ON Census.Statistic.wardId = Census.Ward.code
	  JOIN Census.County ON Census.Ward.parent = Census.County.code
	GROUP BY Census.Ward.code 
)
SELECT 'smallest' AS result, min(workers) AS workingpopulation, sname AS ward, county
FROM WorkerCounts
UNION 
SELECT 'largest', max(workers) AS workingpopulation, sname AS ward, county
FROM WorkerCounts;

-- HC7: average working population for London wards
WITH WorkerCounts AS ( 
	SELECT  Census.Ward.code AS scode,
		Census.Ward.name AS sname,
		sum(Census.Statistic.data) AS workers,
		Census.Region.name AS region
	FROM Census.Statistic
	  JOIN Census.Ward ON Census.Statistic.wardId = Census.Ward.code
	  JOIN Census.County ON Census.Ward.parent = Census.County.code
	  JOIN Census.Region ON Census.County.parent = Census.Region.code
	WHERE Census.Region.name = 'London'
	GROUP BY Census.Ward.code 
) 
SELECT round(avg(WorkerCounts.workers),2)
FROM WorkerCounts;

-- HC8: The above reworked to be general over regions
WITH WorkerCounts AS ( 
	SELECT  Census.Ward.code AS scode,
		Census.Ward.name AS sname,
		sum(Census.Statistic.data) AS workers,
		Census.Region.name AS region
	FROM Census.Statistic
	  JOIN Census.Ward ON Census.Statistic.wardId = Census.Ward.code
	  JOIN Census.County ON Census.Ward.parent = Census.County.code
	  JOIN Census.Region ON Census.County.parent = Census.Region.code
	GROUP BY Census.Ward.code 
) 
SELECT region, round(avg(WorkerCounts.workers),2) AS averageworkers
FROM WorkerCounts
GROUP BY WorkerCounts.Region;

-- HC9: For all regions, percentage of people in management who are women
-- CTE used to remove redundancy
WITH ManagerCounts AS (
	SELECT Census.Region.name, Census.Statistic.gender, Census.Statistic.data AS mancount
	FROM Census.Ward
	   JOIN Census.Statistic ON Census.Statistic.wardId = Census.Ward.code
	   JOIN Census.Occupation ON Census.Statistic.occId = Census.Occupation.id
	   JOIN Census.County ON Census.County.code = Census.Ward.parent
	   JOIN Census.Region ON Census.Region.code = Census.County.parent
	   JOIN Census.Country ON Census.Country.code = Census.Region.parent
	WHERE Census.Occupation.name LIKE '%manager%'
	AND Census.Country.name = 'England'
)
SELECT lname AS region, round(100.0 * gendercount / total,2) as percent
FROM (  SELECT ManagerCounts.name AS lname, ManagerCounts.gender, sum(mancount) AS gendercount
	FROM ManagerCounts
	GROUP BY lname, gender
      ) JOIN
      ( SELECT ManagerCounts.name AS rname, sum(mancount) as total
	FROM ManagerCounts
	GROUP BY rname
      ) ON lname = rname
WHERE gender = 1;

-- HC10: For all counties in London, county (CLU), occupation, count. Only show count
-- > 10000 and order by count ascending.
SELECT Census.County.name AS CLU, Census.Occupation.name as occupation, sum(Census.Statistic.data) AS count
FROM Census.County
  JOIN Census.Region ON Census.County.parent = Census.Region.code 
  JOIN Census.Ward ON Census.Ward.parent = Census.County.code
  JOIN Census.Statistic ON Census.Ward.code = Census.Statistic.wardId
  JOIN Census.Occupation ON Census.Statistic.occId = Census.Occupation.id
WHERE Census.Region.name = 'London'
GROUP BY Census.Statistic.occId, Census.County.code
HAVING count > 10000
ORDER BY count;

-- HC11: occupation, women, men, for all occupations
WITH gendercounts AS ( 
	SELECT Census.Occupation.name AS occupation, Census.Statistic.gender, sum(Census.Statistic.data) AS count
	FROM Census.Statistic
	  JOIN Census.Occupation ON Census.Statistic.occId = Census.Occupation.id
	GROUP BY Census.Statistic.occID, Census.Statistic.gender
)
SELECT woccupation AS occupation, womencount, mencount
FROM (
	SELECT occupation AS woccupation, count AS womencount
	FROM gendercounts
	WHERE gender = 1
) JOIN (
	SELECT occupation AS moccupation, count AS mencount
	FROM gendercounts
	WHERE gender = 0
) ON woccupation = moccupation;


-- HC12: HC9, but with a row at the end for England as a whole 
-- This requres a union again. To save repetition we can use a common table
-- for all four components. NB: ordering the table so the England line comes
-- last without string modification is quite difficult, requires writing your 
-- own collation function.
WITH ManagerCounts AS (
	SELECT Census.Region.name, gender, Census.Statistic.data AS numbers
	FROM Census.Statistic 
	  JOIN Census.Occupation ON Census.Statistic.occId = Census.Occupation.id
	  JOIN Census.Ward ON Census.Ward.code = Census.Statistic.wardId
	  JOIN Census.County ON Census.County.code = Census.Ward.parent
	  JOIN Census.Region ON Census.Region.code = Census.County.parent
	  JOIN Census.Country ON Census.Country.code = Census.County.country
	WHERE Census.Occupation.name LIKE '%manager%'
	AND Census.Country.name = 'England'
)
SELECT lname AS region, round(100.0 * gendercount / total,2) as percent
FROM (  SELECT name AS lname, gender, sum(numbers) AS gendercount
	FROM ManagerCounts
	GROUP BY lname, gender
      ) JOIN
      ( SELECT name AS rname, sum(numbers) as total
	FROM ManagerCounts
	GROUP BY rname
      ) ON lname = rname
WHERE gender = 1
UNION
SELECT '*England', round(100.0 * women / total, 2) AS percent 
FROM
( 
	SELECT sum(numbers) AS women
	FROM ManagerCounts
	WHERE ManagerCounts.gender = 1
),
(
	SELECT sum(numbers) AS total
	FROM ManagerCounts
) ORDER BY lname DESC;
