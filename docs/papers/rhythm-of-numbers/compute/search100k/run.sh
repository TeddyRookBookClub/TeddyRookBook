#!/bin/sh
# Runs the search of pi's fractions 50,001 to 100,000 with six workers, keeping the Mac awake until they finish.
# Safe to run again after a stop or a restart: each worker skips what it has already tested.
cd "$(dirname "$0")"
python3 -c "import gmpy2, numpy, mpmath" || { echo "Needs Python packages: python3 -m pip install --user gmpy2 numpy mpmath"; exit 1; }
for k in 0 1 2 3 4 5; do nohup python3 search.py work $k 6 > work_$k.log 2>&1 & done
nohup caffeinate -i -w $! > /dev/null 2>&1 &
echo "Started. Check progress any time with:  python3 search.py status"
