# Run from portfolio/: Rscript --vanilla scripts/analysis.R
dir.create("results", showWarnings = FALSE)
snapshot <- read.csv("data/vcdb-loss-snapshot.csv", na.strings = c("", "NA", "Unknown"), stringsAsFactors = FALSE)
metadata <- read.csv("data/institution-source.csv", stringsAsFactors = FALSE)
usd <- subset(snapshot, !is.na(currency) & currency == "USD")
complete <- usd[complete.cases(usd[c("year", "employee_count")]), ]
excluded <- c("F61D6C46-14A7-42B2-8AD4-3808270BF631", "2B6947F8-AFFA-41D2-9140-CC67CCC2FC9A")
analysis <- complete[!complete$incident_id %in% excluded, ]
small <- c("1 to 10", "11 to 100", "101 to 1000", "Small")
analysis$size <- factor(ifelse(analysis$employee_count %in% small, "Up to 1,000", "Over 1,000"), levels = c("Up to 1,000", "Over 1,000"))
analysis$type <- factor(ifelse(analysis$hacking == 1 | analysis$malware == 1, "Hacking or malware", ifelse(analysis$misuse == 1 | analysis$social == 1, "Misuse or social", "Physical or error")), levels = c("Physical or error", "Misuse or social", "Hacking or malware"))
analysis$year_c <- analysis$year - 2013
analysis$log_loss <- log(analysis$loss_amount)
analysis$institution_source <- metadata$institution_source[match(analysis$incident_id, metadata$incident_id)]
# Combine source-name variants at the parent-institution level, conservatively.
analysis$institution_group <- analysis$institution_source
analysis$institution_group[grepl("Wells Fargo", analysis$institution_source, ignore.case = TRUE)] <- "Wells Fargo"
analysis$institution_group[grepl("Citibank|Citigroup", analysis$institution_source, ignore.case = TRUE)] <- "Citigroup"
stopifnot(nrow(snapshot) == 61, nrow(usd) == 35, nrow(complete) == 28, nrow(analysis) == 26,
          !anyDuplicated(analysis$incident_id), !anyNA(analysis$institution_group))
baseline <- lm(log_loss ~ type + size + year_c, data = analysis)
term_names <- c("typeMisuse or social", "typeHacking or malware", "sizeOver 1,000", "year_c")
term_labels <- c("Misuse/social vs. physical/error", "Hacking/malware vs. physical/error", "Over 1,000 vs. up to 1,000 employees", "One year later")
ratio_table <- function(model) {
  ci <- confint(model)[term_names, , drop = FALSE]
  data.frame(Comparison = term_labels, Ratio = exp(coef(model)[term_names]), Lower = exp(ci[, 1]), Upper = exp(ci[, 2]), row.names = NULL)
}
baseline_results <- ratio_table(baseline)

# Course family 1: repeated, grouped five-fold cross-validation.
# All incidents from a named parent institution remain together in each repeat.
set.seed(330)
groups <- sort(unique(analysis$institution_group))
cv <- data.frame()
assignments <- data.frame()
for (repeat_id in seq_len(100)) {
  group_folds <- sample(rep(seq_len(5), length.out = length(groups)))
  fold <- group_folds[match(analysis$institution_group, groups)]
  predictions <- rep(NA_real_, nrow(analysis))
  constant <- rep(NA_real_, nrow(analysis))
  for (k in seq_len(5)) {
    train <- analysis[fold != k, ]
    test <- analysis[fold == k, ]
    fit <- lm(log_loss ~ type + size + year_c, data = train)
    stopifnot(fit$rank == length(coef(baseline)),
              !any(test$institution_group %in% train$institution_group))
    predictions[fold == k] <- predict(fit, newdata = test)
    constant[fold == k] <- mean(train$log_loss)
  }
  stopifnot(all(is.finite(predictions)), all(is.finite(constant)))
  cv <- rbind(cv, data.frame(Repeat = repeat_id,
    Regression = sqrt(mean((analysis$log_loss - predictions)^2)),
    Constant = sqrt(mean((analysis$log_loss - constant)^2))))
  assignments <- rbind(assignments, data.frame(Repeat = repeat_id, incident_id = analysis$incident_id,
                                              institution_group = analysis$institution_group, Fold = fold))
}
cv_summary <- data.frame(Model = c("Regression", "Training mean only"),
  Mean_RMSE = c(mean(cv$Regression), mean(cv$Constant)),
  Split_P10 = c(unname(quantile(cv$Regression, .1)), unname(quantile(cv$Constant, .1))),
  Split_P90 = c(unname(quantile(cv$Regression, .9)), unname(quantile(cv$Constant, .9))))

# Course family 2: influence sensitivity, not just diagnostic plots.
cook <- cooks.distance(baseline)
threshold <- 4 / nrow(analysis)
flagged <- which(cook > threshold)
stopifnot(length(flagged) > 0, nrow(analysis) - length(flagged) > 5)
reduced <- lm(log_loss ~ type + size + year_c, data = analysis[-flagged, ])
influence <- data.frame(incident_id = analysis$incident_id, institution = analysis$institution_source,
                        Cook = unname(cook), Flagged = cook > threshold,
                        loss = analysis$loss_amount, type = analysis$type, size = analysis$size)
sensitivity <- rbind(transform(ratio_table(baseline), Fit = "All 26 incidents"),
                     transform(ratio_table(reduced), Fit = paste0("Without ", length(flagged), " flagged incidents")))
single_removal <- do.call(rbind, lapply(flagged, function(i) {
  m <- lm(log_loss ~ type + size + year_c, data = analysis[-i, ])
  data.frame(Removed = analysis$incident_id[i], Size_ratio = exp(coef(m)["sizeOver 1,000"]),
             Hacking_ratio = exp(coef(m)["typeHacking or malware"]), row.names = NULL)
}))

# Interactive extension: fixed prediction grid, using exactly the core model.
grid <- expand.grid(type = levels(analysis$type), size = levels(analysis$size), year = 2002:2016,
                    KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
grid$type <- factor(grid$type, levels = levels(analysis$type))
grid$size <- factor(grid$size, levels = levels(analysis$size))
grid$year_c <- grid$year - 2013
pred <- predict(baseline, newdata = grid, interval = "confidence", level = .95)
grid$fit <- pred[, "fit"]
grid$lower <- pred[, "lwr"]
grid$upper <- pred[, "upr"]
grid$n <- vapply(seq_len(nrow(grid)), function(i) sum(analysis$type == grid$type[i] & analysis$size == grid$size[i]), integer(1))
grid$year_min <- vapply(seq_len(nrow(grid)), function(i) {
  y <- analysis$year[analysis$type == grid$type[i] & analysis$size == grid$size[i]]
  if (length(y)) min(y) else NA_real_
}, numeric(1))
grid$year_max <- vapply(seq_len(nrow(grid)), function(i) {
  y <- analysis$year[analysis$type == grid$type[i] & analysis$size == grid$size[i]]
  if (length(y)) max(y) else NA_real_
}, numeric(1))

# Independent calculation: reconstruct OLS and intervals from normal equations.
# This does not call predict(), coef(), vcov(), or confint().
X <- model.matrix(~ type + size + year_c, data = analysis)
Z <- model.matrix(~ type + size + year_c, data = grid)
b_manual <- solve(crossprod(X), crossprod(X, analysis$log_loss))
residual_manual <- analysis$log_loss - drop(X %*% b_manual)
sigma2_manual <- sum(residual_manual^2) / (nrow(X) - ncol(X))
V_manual <- sigma2_manual * solve(crossprod(X))
fit_manual <- drop(Z %*% b_manual)
se_manual <- sqrt(rowSums((Z %*% V_manual) * Z))
t_manual <- qt(.975, df = nrow(X) - ncol(X))
manual <- cbind(fit_manual, fit_manual - t_manual * se_manual, fit_manual + t_manual * se_manual)
manual_error <- max(abs(unname(pred) - manual))
stopifnot(manual_error < 1e-8, all(grid$lower <= grid$fit), all(grid$fit <= grid$upper),
          all(grid$n[grid$type == "Misuse or social" & grid$size == "Up to 1,000"] == 0))

write.csv(analysis, "results/analysis-data.csv", row.names = FALSE)
write.csv(baseline_results, "results/baseline-ratios.csv", row.names = FALSE)
write.csv(cv, "results/cv-repeats.csv", row.names = FALSE)
write.csv(cv_summary, "results/cv-summary.csv", row.names = FALSE)
write.csv(assignments, "results/cv-folds.csv", row.names = FALSE)
write.csv(influence, "results/influence.csv", row.names = FALSE)
write.csv(sensitivity, "results/sensitivity-ratios.csv", row.names = FALSE)
write.csv(single_removal, "results/single-removal.csv", row.names = FALSE)
write.csv(grid, "results/prediction-grid.csv", row.names = FALSE)
jsonlite::write_json(grid, "results/prediction-grid.json", dataframe = "rows", auto_unbox = TRUE, digits = 15, na = "null")
verification <- list(grid_rows = nrow(grid), manual_max_abs_error = manual_error,
  residual_df = df.residual(baseline), grouped_cv_repeats = 100, folds_per_repeat = 5,
  institution_groups = length(groups), rmse_mean_difference = mean(cv$Regression - cv$Constant),
  regression_better_repeats = sum(cv$Regression < cv$Constant),
  flagged_ids = analysis$incident_id[flagged])
jsonlite::write_json(verification, "results/verification.json", auto_unbox = TRUE, pretty = TRUE, digits = 15)
writeLines(capture.output(sessionInfo()), "results/session-info.txt")
print(baseline_results)
print(cv_summary)
print(influence[flagged, ])
print(sensitivity)
print(verification)
