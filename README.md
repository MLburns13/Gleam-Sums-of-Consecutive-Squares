## COP5615 Project 1 Michael Burns

# Size of Work Unit
This project uses 16 worker actors to divide the workload evenly across possible starting points. The boss process spawns these 16 workers, which each iterate through their assigned starting points.

For example, worker 1 checks starting points (for some integer m):

```bash
1, 17, 33, … , 1 + 16m
```

On average, each worker handles approximately n/16 starting points. If n is not divisible by 16, the distribution is slightly uneven.

My initial implementation used a work-stealing style approach: workers requested blocks of subproblems from the boss. I found the best block size to be 4, but even at this setting, performance was significantly slower in both real time and CPU utilization ratio compared to the static partitioning approach described above. This is discussed further in the Time Analysis section.

# Result of "lukas 1000000 4"
```bash
michael@DESKTOP-ADH3PEV:~/projects/lukas$ ./lukas 1000000 4
michael@DESKTOP-ADH3PEV:~/projects/lukas$
```
This input produced no output, confirming there are no sums of squares of 4 consecutive integers that equal another perfect square for starting points less than 1,000,000.

# Time Analysis
I measured performance using /usr/bin/time on Ubuntu, collecting real, user, and system times, as well as the CPU-to-real-time ratio.
Here, CPU time is defined as (user + system).

Running this test 3 times on the final implementation produced the following output:

```bash
michael@DESKTOP-ADH3PEV:~/projects/lukas$ /usr/bin/time -f "real %e\nuser %U\nsys %S\nCPU% %P" ./lukas 1000000 4
real 0.22
user 1.64
sys 0.32
CPU? 881%
michael@DESKTOP-ADH3PEV:~/projects/lukas$ /usr/bin/time -f "real %e\nuser %U\nsys %S\nCPU% %P" ./lukas 1000000 4
real 0.20
user 1.60
sys 0.30
CPU? 933%
michael@DESKTOP-ADH3PEV:~/projects/lukas$ /usr/bin/time -f "real %e\nuser %U\nsys %S\nCPU% %P" ./lukas 1000000 4
real 0.20
user 1.60
sys 0.30
CPU? 922%
```

On average, CPU utilization was ~900%, suggesting effective use of about 9 CPU cores.

Running the same test using the original implementation (with block size 4) produced the following output:

```bash
michael@DESKTOP-ADH3PEV:~/projects/lukas2$ /usr/bin/time -f "real %e\nuser %U\nsys %S\nCPU% %P" gleam run 1000000 4
   Compiled in 0.02s
    Running lukas.main
real 0.38
user 2.28
sys 0.42
CPU? 697%
michael@DESKTOP-ADH3PEV:~/projects/lukas2$ /usr/bin/time -f "real %e\nuser %U\nsys %S\nCPU% %P" gleam run 1000000 4
   Compiled in 0.02s
    Running lukas.main
real 0.37
user 2.10
sys 0.42
CPU? 681%
michael@DESKTOP-ADH3PEV:~/projects/lukas2$ /usr/bin/time -f "real %e\nuser %U\nsys %S\nCPU% %P" gleam run 1000000 4
   Compiled in 0.02s
    Running lukas.main
real 0.36
user 2.11
sys 0.38
CPU? 685%
```

This version consistently used fewer CPU cores (~7) and ran nearly twice as long in real time. The overhead of frequent worker-to-boss communication reduced overall efficiency. While this may reflect a less-than-optimal implementation, the performance data clearly favors the static partitioning approach.

# Largest Problem Solved
Below is a truncated example output for a large input, showing both the beginning and end of results to demonstrate correctness:

```bash
michael@DESKTOP-ADH3PEV:~/projects/lukas$ ./lukas 1000000000 11
456
38
18
17132
854
9192
183474
341876
3660378
...
941541059
972586455
992547621
964035081
935522541
939008203
979557779
996033283
960549419
973539261
977024923
```