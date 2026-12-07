# Run from the Project B RStudio project. No analysis files are sourced.
local({
  python <- "C:/Users/terra/AppData/Local/Python/pythoncore-3.14-64/python.exe"
  converter <- normalizePath("scripts/trial_notes_to_latex.py", mustWork = TRUE)
  status <- system2(python, shQuote(converter))
  if (status != 0L) stop("Trial-note conversion failed; clipboard was not changed.")
  latex <- readLines("results/trial_notes_paste.tex", warn = FALSE, encoding = "UTF-8")
  utils::writeClipboard(latex)
  message("LaTeX copied to clipboard. Paste it into your report where the trial notes belong.")
})
