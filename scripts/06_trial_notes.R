# Source this file once, then call record_trial() at the end of a trial.
# The results must come from model_fit(); load 00_functions_B.R first.
#
# Example in the R console:
# source("scripts/06_trial_notes.R")
# record_trial(Tdiff = Tdiff_results, Tdev = Tdev_results)
#
# One note is shared by all responses in the same trial. To skip the prompt:
# record_trial(Tdiff = Tdiff_results, Tdev = Tdev_results,
#              note = "Keeping NDVI and NDVI2 improved validation error.")
#
# Open results/trial_notes.md in your editor; Markdown preview shows a notebook.

record_trial <- function(..., note = NULL, file = "results/trial_notes.md") {
  results <- list(...)
  response_names <- names(results)
  if (length(results) == 0L || is.null(response_names) ||
      anyNA(response_names) || any(!nzchar(response_names)) ||
      anyDuplicated(response_names)) {
    stop("Supply named results, for example: record_trial(Tdiff = Tdiff_results).")
  }
  if (!exists("compare_model_parameters", mode = "function")) {
    stop("Source scripts/00_functions_B.R before recording a trial.")
  }
  if (!requireNamespace("readr", quietly = TRUE)) {
    stop("The readr package is needed to save the trial log.")
  }
  if (!is.character(file) || length(file) != 1L || is.na(file) || !nzchar(file)) {
    stop("file must be one nonempty file path.")
  }
  if (tolower(tools::file_ext(file)) != "md") {
    stop("Use a Markdown file path ending in .md.")
  }
  if (!is.null(note) &&
      (!is.character(note) || length(note) != 1L || is.na(note))) {
    stop("note must be one character string, or NULL to prompt for a note.")
  }
  if (is.null(note) && !interactive()) {
    stop("Run in the interactive R console to enter a note, or supply note = \"...\".")
  }

  summaries <- lapply(seq_along(results), function(i) {
    result <- results[[i]]
    response <- response_names[i]
    scores <- result$fit_results
    if (length(result$models) == 0L || !is.data.frame(scores) ||
        !all(c("relative_avg_abs_err", "adj_r_sq") %in% names(scores)) ||
        nrow(scores) != length(result$models)) {
      stop("Results for ", response, " must be a complete model_fit() result.")
    }

    # Use the actual model terms, rather than a possibly changed predictors vector.
    predictor_sets <- vapply(result$models, function(model) {
      paste(attr(terms(model), "term.labels"), collapse = ", ")
    }, character(1))
    if (length(unique(predictor_sets)) != 1L) {
      stop("Predictors differ between folds for ", response, ".")
    }

    parameters <- compare_model_parameters(result)
    if (any(!is.finite(scores$relative_avg_abs_err)) ||
        any(!is.finite(scores$adj_r_sq)) ||
        any(!is.finite(parameters$mean_abs_difference))) {
      stop("Some metrics are unavailable for ", response, "; check the model fits.")
    }
    # Includes the intercept, as does compare_model_parameters().
    largest_difference <- which.max(parameters$mean_abs_difference)

    data.frame(
      response = response,
      predictors = predictor_sets[1],
      n_folds = nrow(scores),
      mean_rMAE = mean(scores$relative_avg_abs_err),
      sd_rMAE = sd(scores$relative_avg_abs_err),
      mean_training_adj_R2 = mean(scores$adj_r_sq),
      sd_training_adj_R2 = sd(scores$adj_r_sq),
      max_mean_abs_coef_diff = parameters$mean_abs_difference[largest_difference],
      max_diff_term = parameters$term[largest_difference],
      row.names = NULL
    )
  })
  summaries <- do.call(rbind, summaries)

  notebook_marker <- "<!-- model-trial-notes:v1 -->"
  has_records <- file.exists(file) && file.info(file)$size > 0
  trial_id <- 1L
  if (has_records) {
    previous <- readr::read_lines(file, progress = FALSE)
    if (!notebook_marker %in% previous) {
      stop("The existing file is not a trial notebook. Choose a different file path.")
    }
    id_lines <- grep("^<!-- trial-id: [0-9]+ -->$", previous, value = TRUE)
    if (length(id_lines) > 0L) {
      ids <- as.numeric(sub("^<!-- trial-id: ([0-9]+) -->$", "\\1", id_lines))
      trial_id <- max(ids) + 1
    }
  }

  cat("\nTrial", trial_id, "\n")
  print(summaries[, c("response", "mean_rMAE", "sd_rMAE",
                     "mean_training_adj_R2", "sd_training_adj_R2",
                     "max_mean_abs_coef_diff", "max_diff_term")], row.names = FALSE)
  if (is.null(note)) {
    note <- readline("Quick thought (Enter to leave blank): ")
  }

  entry <- data.frame(
    trial_id = trial_id,
    recorded_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z", tz = "America/New_York"),
    summaries,
    note = note,
    row.names = NULL
  )
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)

  # Escape labels so punctuation cannot create extra Markdown table columns.
  escape_md <- function(text) {
    text <- gsub("[\r\n]+", " ", text)
    for (symbol in c("\\", "`", "*", "_", "[", "]", "<", ">", "|", "#")) {
      text <- gsub(symbol, paste0("\\", symbol), text, fixed = TRUE)
    }
    text
  }
  table_rows <- vapply(seq_len(nrow(entry)), function(i) {
    sprintf("| %s | %.5g (%.5g) | %.5g (%.5g) | %.5g | %s |",
            escape_md(entry$response[i]), entry$mean_rMAE[i], entry$sd_rMAE[i],
            entry$mean_training_adj_R2[i], entry$sd_training_adj_R2[i],
            entry$max_mean_abs_coef_diff[i],
            escape_md(entry$max_diff_term[i]))
  }, character(1))
  predictor_lines <- vapply(seq_len(nrow(entry)), function(i) {
    paste0("**", escape_md(entry$response[i]), " predictors (", entry$n_folds[i],
           " folds):** ", escape_md(entry$predictors[i]))
  }, character(1))
  # Quote notes so any headings/markers in them remain part of the note.
  note_lines <- if (nzchar(note)) strsplit(note, "\r\n|\r|\n")[[1]] else "_No note entered._"
  block <- c(
    "", paste0("<!-- trial-id: ", trial_id, " -->"),
    paste0("## Trial ", trial_id), "",
    paste0("**Recorded:** ", entry$recorded_at[1]), "",
    as.vector(rbind(predictor_lines, "")),
    "| Response | Validation rMAE, mean (SD) | Training adjusted R^2, mean (SD) | Largest mean absolute coefficient difference | Coefficient |",
    "| --- | ---: | ---: | ---: | --- |", table_rows, "",
    "**Thought:**", "", paste0("> ", note_lines), ""
  )
  if (!has_records) {
    block <- c("# Model trial notes", "", notebook_marker, "",
               "Metric summaries show mean (SD) across folds. The coefficient maximum includes the intercept.", block)
  }
  # readr preserves UTF-8 notes under the current Windows locale.
  readr::write_lines(block, file = file, append = has_records)
  message("Saved trial ", trial_id, " to ", file)
  invisible(entry)
}
