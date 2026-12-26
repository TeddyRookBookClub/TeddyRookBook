# The search of pi's convergents from n = 50,001 to 100,000 (December 2026)

- `search.py`: the program. `python3 search.py sieve q`, `python3 search.py sieve p`, then `sh run.sh` (six workers), and `python3 search.py status`.
- `run.sh`: starts the six workers and keeps the computer awake while they run.
- `record.json`: what the run found: 2,826 denominators and 2,895 numerators survived the sieve, all 5,721 were tested once, and none is a probable prime.

The terms of pi's continued fraction and the list of survivors are rebuilt by `search.py sieve` (about 8 minutes for each kind).
Before the run, the program was given a list of two known probable primes, q_25332 and p_42037, and reported both.
`../c12_third_hundred.py` turns the result into the numbers quoted in Section 17.7 of the paper.
