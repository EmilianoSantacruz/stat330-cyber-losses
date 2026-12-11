# STAT 330 final project

Fernanda Lopez, Emiliano Santacruz, and Aidee Mendez.

Website: https://emilianosantacruz.github.io/stat330-cyber-losses/

Repository: https://github.com/EmilianoSantacruz/stat330-cyber-losses

## Reproduce

Install R and Quarto. In R, run `install.packages(c("knitr", "rmarkdown", "jsonlite"))` using CRAN. From this folder, run `quarto render`. Both pages and the analysis are rebuilt from the included CSV files. No data download is needed. Validation uses seed 330 and 100 grouped five-fold repeats.

To rerun the JavaScript verification, use Node.js and run `node scripts/verify-widget.cjs` after rendering. This is a verification step, not a requirement for opening the site. The matrix check runs during every render. Evidence is in `results/`.

The input snapshot is `data/vcdb-loss-snapshot.csv`. The institution names and pinned source filenames are in `data/institution-source.csv`. `scripts/check-source.py` optionally downloads the pinned VCDB archive and checks every source field against the snapshot; it requires Python 3 and internet access. It writes only aggregate check results, not the original archive.

The case-study narrative count is in `results/narrative-word-count.txt`. The website has two tables, one static figure, and one interactive display.

Data are adapted from VCDB commit f6f98c00f66ab35f5b49977a5852ce94a5bb31d1 under CC BY-SA 4.0. Attribution and links are in the case study and `data/README.md`.
