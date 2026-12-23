# Crowding Out the Good

Source for the working paper at `/pdfs/Crowding-Out-the-Good-paper.pdf` and the numbers on `/economics/crowding/`.

- `compute/crowd.py`: the four models and the checks. `python3 crowd.py` prints every check and writes `results.json` (about 5 minutes).
- `compute/figures.py`: draws `paper/figures/fate1.pdf` to `fate4.pdf` (about 6 minutes).
- `compute/deep.py`: checks for the results added on 2026-11-30 (the peak formula, the gain rule, early tipping, the revival rule, the chase model's thresholds, regimes and venue times). `python3 deep.py` prints them (about 4 minutes); `python3 deep.py figures` also draws `fate5.pdf` and `fate6.pdf` (about 25 more).
- `compute/advice.py`: checks for the section “What the model suggests” (added 2026-12-21): a grid of 100 cycles, doing the opposite of the news, and what happens when many people do it (under a minute). `compute/advice.c`: the same question in a million random cases, and a check of Proposition 17 (about 9 minutes; how to run it is at the top of the file). `lean/Advice.lean` proves Propositions 17 and 18.
- `lean/`: a Lake project of seventeen Lean 4 files (with Mathlib), 336 theorems. `Crowding.lean` has the algebraic step behind each numbered result; `Plateau.lean` proves that every path leads to the plateau; `Overshoot.lean` proves the overshoot rule and the peak formula; `Dynamics.lean` proves the gain rule from the equations of motion; `Stability.lean` proves the stability tests for two and three equations; `Stages.lean` proves the stages rule for any number of stages; `Delay.lean` settles old news at the level of the characteristic equation; `Chase.lean` proves that on a chase both groups keep changing venue; `ChaseConditions.lean` and `Theorem14.lean` are a beginning on the outside theorems behind the chase; `Existence.lean` proves that solutions exist for all time; `Linearization.lean` proves the linearization theorem for three equations; `Instability.lean` applies it to the even mix of the chase, `Stages3.lean` to two stages of reputation and `Composition.lean` to the working channel of the composition model; `StagesN.lean` proves the stages rule for any number of lags for the equations themselves. See `lean/README.md` for what is covered and what is not.
- `infographic/analogies.py`: draws the second infographic (psychology and Rome) into `static/img/infographics/crowding-mind-and-rome.jpg`.
- `infographic/build.py`: draws the infographic from the same models into `static/img/infographics/crowding-out-the-good.jpg` and its thumbnail.
- `paper/main.tex`: the paper. Build with `latexmk -xelatex main.tex`, then copy `main.pdf` to `static/pdfs/Crowding-Out-the-Good-paper.pdf`
  and update `pdf_size` in `content/economics/crowding/paper.md`.

The page's simulators (`static/crowding/crowd.js`) use the same equations; `node scripts/crowding/check-sim.js` compares them with the paper's numbers.
