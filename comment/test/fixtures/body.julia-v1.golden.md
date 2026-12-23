## Benchmark Results (Julia v1)

<details><summary>Time benchmarks</summary>

|                   | master           | 616f60c9e6cdd4... | master / 616f60c9e6cdd4... |
|:------------------|:----------------:|:-----------------:|:--------------------------:|
| main/random_sleep | 0.44 ± 0.4 s     | 0.219 ± 0.13 s    | 2.01 ± 2.2                 |
| time_to_load      | 0.527 ± 0.0064 s | 0.562 ± 0.0047 s  | 0.939 ± 0.014              |


</details>

<details><summary>Memory benchmarks</summary>

|                   | master                | 616f60c9e6cdd4...     | master / 616f60c9e6cdd4... |
|:------------------|:---------------------:|:---------------------:|:--------------------------:|
| main/random_sleep | 3  allocs: 0.109 kB   | 3  allocs: 0.109 kB   | 1                          |
| time_to_load      | 0.2 k allocs: 11.8 kB | 0.2 k allocs: 11.8 kB | 1                          |


</details>

