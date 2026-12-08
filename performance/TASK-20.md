


## 1. Same result?
Rows returned by A: 419,597  Rows returned by B: 419,597  


 How I proved they are identical: 

 1-Query A except Query B is empty 
 2- Query B except Query A is empty 



 ## 2. Actual execution plans
![Developer A plan](screenshots/01-dev-a-actual-plan.png)
![Developer B plan](screenshots/02-dev-b-actual-plan.png)



## 3. Execution Plan Operators

### Developer A — INNER JOIN + DISTINCT

SQL Server used several operators to read the data, remove duplicates, join the tables, and sort the final results.

**1. Index Scan (Nonclustered)**  
- **Logical:** Index Scan
- **Physical:** Index Scan

SQL Server scanned indexes on `Enrollments` and `StudentProfiles` to retrieve the required data. It chose index scans because the queries needed to process a large number of rows

**2. Stream Aggregate**  
- **Logical:** Aggregate
- **Physical:** Stream Aggregate

This operator groups enrollment records by `StudentId` Because the input is ordered, SQL Server can remove duplicate student IDs efficiently.

**3. Hash Match (Aggregate)**  
- **Logical:** Aggregate
- **Physical:** Hash Match

This operator uses a hash table to complete the deduplication of student IDs.

 SQL Server chose it to handle the large number of enrollment records after parallel processing

**4. Parallelism (Repartition Streams)**  
- **Logical:** Repartition Streams
- **Physical:** Parallelism

This operator distributes rows among multiple threads so SQL Server can process the data in parallel

**5. Bitmap (Bitmap Create)**  
- **Logical:** Bitmap Create
- **Physical:** Bitmap

It creates a bitmap filter that helps reduce unnecessary processing when matching student IDs between the two tables

**6. Hash Match (Inner Join)**  
- **Logical:** Inner Join
- **Physical:** Hash Match

This operator matches the unique student IDs from `Enrollments` with the corresponding records in `StudentProfiles`
 SQL Server chose a hash join because both inputs contain many rows

**7. Sort**  
- **Logical:** Sort
- **Physical:** Sort

It sorts the final result by `StudentNumber` and then `Id`, as required by the `ORDER BY` clause

**8. Parallelism (Gather Streams)**  
- **Logical:** Gather Streams
- **Physical:** Parallelism

It combines results from the parallel threads into one output stream

**9. SELECT**

This is the final output of the execution plan, which returns the result set to the client

### Developer B — EXISTS

Developer B used `EXISTS` instead of `INNER JOIN + DISTINCT`, but SQL Server generated almost the same execution plan

It used Index Scans to read both tables
Stream Aggregate and Hash Match (Aggregate) to produce unique student IDs
Parallelism operators to distribute the workload

Then it used a Bitmap filter and Hash Match (Inner Join) to match the students with their enrollments

 Sort arranged the results by `StudentNumber` and `Id`
  and Gather Streams combined the parallel output

Interestingly, even though the query uses `EXISTS`
 the actual plan shows an **Inner Join**, not a Left Semi Join
 SQL Server was able to optimize both queries into similar execution strategies



### Logical vs. Physical Operators

Logical operators describe **what SQL Server needs to do**, such as joining, grouping, or sorting

Physical operators describe **how SQL Server performs those operations**, such as using a Hash Match for joining or a Stream Aggregate for grouping

### Conclusion

Both developers produced nearly identical execution plans because SQL Server optimized the two queries in a similar way

Developer A showed memory spill warnings in the Sort and Hash Match (Aggregate) operators, which caused additional `tempdb` activity

Therefore, comparing actual execution times and I/O statistics is necessary to determine which query performs better

## 4. Duplicate enrollments (where each plan removes them)


**Developer A — INNER JOIN + DISTINCT**

Developer A uses `DISTINCT` to make sure each student appears only once, even if the student has multiple enrollments

In the actual execution plan, SQL Server removes duplicate `StudentId` values using the **Stream Aggregate** and **Hash Match (Aggregate)** operators before performing the **Hash Match (Inner Join)** with `StudentProfiles`

**Developer B — EXISTS**

Developer B uses `EXISTS` to check whether a student has at least one enrollment. It does not need to return every enrollment for that student

Although `EXISTS` is normally associated with a Semi Join, the actual execution plan uses **Stream Aggregate** and **Hash Match (Aggregate)** to create unique student IDs, followed by a **Hash Match (Inner Join)**
**Conclusion**

Both queries eliminate duplicate enrollments during the aggregation stage, before joining the unique student IDs with `StudentProfiles`

This is why students with multiple enrollments appear only once in the final results



## 5. Index Seek / Index Scan / Table Scan / Sort / Aggregate

Both Developer A and Developer B have almost identical execution plans.

| Operator               | Developer A | Developer B |           Table / Purpose                                                         |
|----------------------- |-------------|-------------|-----------------------------------------------------------------------------------|
| Index Seek             | No          | No          | Not used in either plan                                                           |
| Index Scan             | Yes         | Yes         | Nonclustered index scans on `delivery.Enrollments` and `identity.StudentProfiles` |
| Table Scan             | No          | No          | Both tables were accessed through indexes                                         |
| Sort                   | Yes         | Yes         | Sorts the final results by `StudentNumber` and `Id`                               |
| Stream Aggregate       | Yes         | Yes         | Groups enrollment records by `StudentId`                                          |
| Hash Match (Aggregate) | Yes         | Yes         | Completes the removal of duplicate student IDs                                    |

### Explanation

SQL Server chose **Index Scans** instead of Index Seeks because both queries process a large number of records

The **Stream Aggregate** and **Hash Match (Aggregate)** operators remove duplicate student IDs from `Enrollments` before joining with `StudentProfiles`

The **Sort** operator is required to return the students in the order specified by `ORDER BY StudentNumber, Id`

Neither plan contains an Index Seek or Table Scan

**Conclusion:**
 Both queries use similar operators and access the same tables through nonclustered indexes
 Therefore, the actual I/O and execution time measurements are needed to determine which query performs better

## 6. STATISTICS IO and TIME
![Developer A statistics](screenshots/03-dev-a-statistics-io-time.png)
![Developer B statistics](screenshots/04-dev-b-statistics-io-time.png)


I used `SET STATISTICS IO ON` and `SET STATISTICS TIME ON` to measure the performance of both queries.

| Metric            | Developer A | Developer B |
|-------------------|-------------|-------------|
| Logical Reads     | 21,268      | 21,268      |
| Physical Reads    | 20          | 16          |
| CPU Time (ms)     | 1,638       | 1,622       |
| Elapsed Time (ms) | 2,125       | 1,865       |

### Logical Reads

Both queries performed **21,268 logical reads**, including reads from `Enrollments`, `StudentProfiles`, and internal workfiles.

This shows that both queries performed the same amount of logical page-reading work in the measured executions.

### Physical Reads

Developer A performed **20 physical reads**, while Developer B performed **16 physical reads**.

Developer B required slightly fewer physical reads in this test. However, physical reads can change depending on data caching.

### CPU Time

Developer A used **1,638 ms**, compared with **1,622 ms** for Developer B.

The CPU difference was only 16 ms, indicating similar processor usage.

### Elapsed Time

Developer A completed in **2,125 ms**, while Developer B completed in **1,865 ms**.

Developer B was 260 ms faster in this initial execution, approximately 12.2% less elapsed time than Developer A.

### Conclusion

Both queries had identical logical reads and very similar CPU times. Developer B performed slightly fewer physical reads and completed faster in the initial measurement.

However, a single execution is not enough to determine which query is consistently faster. Repeated runs after warm-up are needed for a more reliable comparison.



## 7. Five runs after warm-up
| Run | Order  | A elapsed (ms) | B elapsed (ms) |
|-----|--------|----------------|----------------|
| 1   | A → B  |    1896 ms.    |    1846 ms     |
| 2   | B → A  |    1973 ms     |    2105 ms.    |
| 3   | A → B  |    1833 ms     |    1894 ms     |
| 4   | B → A  |    1847 ms.    |    1985 ms     |
| 5   | A → B  |    1950 ms     |    2025 ms     |
| Avg |        |  avg: 1899.8   | avg: 1971.0    |




## 8. Comparison

## 8. Comparison
| Metric                    | Developer A                                                                 | Developer B                                      |
|---------------------------|-----------------------------------------------------------------------------|--------------------------------------------------|
| Returned rows             |   419,597                                                                   |  419,597                                         |
| Logical reads             |  21,268                                                                     |  21,268                                          |
| Physical reads            |   20                                                                        |    16                                            |
| Average CPU time (ms)     |    1405.8                                                                   |   1472                                           |
| Average elapsed time (ms) |    1,899.8                                                                  |   1,971.0                                        |
| Main logical operators    | Index Scan, Aggregate, Inner Join, Sort, Parallelism                        | Index scan,Aggregate,inner join ,sort,Parallesim |
| Main physical operators   | Nonclustered Index Scan, Stream Aggregate,                                  |   Nonclustered Index scan ,stream aggregate      |
                            | Hash Match, Sort, Parallelism, Bitmap                                       |  ,Hash match,sort ,parallelism ,Bitmap           |
                                                                                                          | 
                                                                                                          |                                                  |
| Estimated subtree cost    |      19.6343                                                                 |   19.6343                                         |
| Final conclusion          |   Slightly faster in repeated tests                                         |    Slightly slower in repeated tests             |



**Estimated costs:** Both queries had a relative estimated batch cost of 50%. The exact estimated subtree costs should be copied from the root SELECT operator properties in each execution plan.

## 9. Conclusion

Based on five alternating runs after warm-up, **Developer A (`INNER JOIN + DISTINCT`) was slightly faster** than Developer B (`EXISTS`).

Developer A had an average elapsed time of **1,899.8 ms**, compared with **1,971.0 ms** for Developer B, a difference of **71.2 ms (approximately 3.6%)**.

Both queries returned the same number of rows and produced nearly identical execution plans. Their logical reads were also equal in the measured executions.

Therefore, there is no clear evidence that a specific operator made Developer A faster. The small performance difference may be related to caching, parallel execution, CPU scheduling, and system workload.

**Could the result change if the data grows or indexes change?**

Yes. As the number of students or enrollments grows, SQL Server may choose a different execution plan.

For example, with suitable indexes, Developer B might use an efficient Left Semi Join with Index Seeks to check whether each student has an enrollment,
 without processing all matching enrollment rows.

On the other hand, if both queries continue to use similar Index Scans, Aggregates, and Hash Joins, their performance may remain close.

**Final conclusion:** Developer A was slightly faster in this experiment, but neither query is guaranteed to be faster in all situations. Performance depends on data volume, indexes, execution plans, and system conditions.