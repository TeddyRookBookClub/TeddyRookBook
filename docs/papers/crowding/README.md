# Crowding Out the Good

Source for the working paper at `/pdfs/Crowding-Out-the-Good-paper.pdf` and the numbers on `/economics/crowding/`.

- `compute/crowd.py`: the four models and the checks. `python3 crowd.py` prints every check and writes `results.json` (about 5 minutes).
- `compute/figures.py`: draws `paper/figures/fate1.pdf` to `fate4.pdf` (about 6 minutes).
- `paper/main.tex`: the paper. Build with `latexmk -xelatex main.tex`, then copy `main.pdf` to `static/pdfs/Crowding-Out-the-Good-paper.pdf`
  and update `pdf_size` in `content/economics/crowding/paper.md`.

The page's simulators (`static/crowding/crowd.js`) use the same equations; `node scripts/crowding/check-sim.js` compares them with the paper's numbers.
