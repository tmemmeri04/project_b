# Experiment log

1. Copied the starting data, scripts and trial notes. Recorded hashes before experimentation. Created a separate RStudio project.
2. Read the assignment. Locked original, nested and repeated fold maps before the broad search. Wrote `SEARCH_PROTOCOL.md`.
3. Ran a shared-design OLS search for Tdiff/Tdev and RHdev/DPdev: 18,833 distinct candidate evaluations across nested/final searches. Useful temperature result: square-root building-area fraction; no big reliable gain.
4. Benchmarked 21 GAM configurations and 74 flexible configurations with inner-fold selection. Neither a large original-fold training fit nor a complicated learner guaranteed lower outer error.
5. Ran repeat-split and geographic tests. Geographic block transfer was substantially harder than random interpolation.
6. Reproduced OLS finalists independently in R; checked metrics against Python to 1e-10. Saved the compact report, runnable R script and full numeric evidence.
7. Preservation verification is recorded in `preservation_check.json`. No candidate or fake thought was appended to your original trial notebook.

Read `REPORT.md` for decisions. The CSV leaderboards are available for audit; you do not need to inspect every trial.
