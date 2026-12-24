# Coverage of the intervals of correct_with_sample(): how often do they contain the true share?
#
#   Rscript data-raw/coverage.R          about five minutes
#
# Each run draws a new corpus of N documents (true share; false presence and false absence rates of the model), then a simple random
# sample of n documents coded by hand, and records whether each interval contains the true share of that corpus (the quantity the
# correction estimates). Settings: shares from 4 to 70 per cent, error rates from 2 to 30 per cent (including the 3-10 per cent zone in
# which a sample without any disagreement is still likely), and n = 20, 50 and 100. Compared: the difference estimator (split = "none")
# and post-stratification on the model's answer (split = "answer") as in version 0.3.0, the normal interval of version 0.2.0, and the
# sample alone (Wilson, 0.3.0; normal, 0.2.0). The intervals are written out for speed and checked against the function in the first
# runs of every setting. Monte Carlo standard error of a coverage near 95 per cent with 2,000 runs: about 0.5 points.
pkgload::load_all(quiet = TRUE)
set.seed(24122026)
RUNS <- 2000; N <- 272; z <- qnorm(.975)
settings <- expand.grid(share = c(.04, .10, .30, .70), fp = c(.02, .05, .15, .30), fa = c(.02, .10), n = c(20, 50, 100))
fpc <- function(k, total) if (total > 1) sqrt(max(0, (total - k) / (total - 1))) else 0
ac <- function(k, m) { p <- (k + z^2 / 2) / (m + z^2); sqrt(p * (1 - p) / (m + z^2)) }
sd0 <- function(x) if (length(x) > 1) sd(x) else 0

intervals <- function(says, truth, i, n) {
  t <- qt(.975, n - 1); gap <- truth[i] - says[i]
  est <- mean(says) + mean(gap)
  se_none <- max(sd0(gap) / sqrt(n), ac(sum(gap != 0), n)) * fpc(n, N)
  se_old <- sd0(gap) / sqrt(n) * fpc(n, N)
  # post-stratified on the answer (falls back to the difference estimator where an answer is missing from the sample)
  a_all <- says >= .5; a <- says[i] >= .5
  if ((any(a_all) && !any(a)) || (any(!a_all) && !any(!a))) { est_a <- est; se_a <- se_none } else {
    parts <- vapply(c(TRUE, FALSE), function(v) { K <- sum(a_all == v); if (!K) return(c(0, 0)); ta <- truth[i][a == v]; w <- K / N
      c(w * mean(ta), (w * max(sd0(ta) / sqrt(length(ta)), ac(sum(ta), length(ta))) * fpc(length(ta), K))^2) }, numeric(2))
    est_a <- sum(parts[1, ]); se_a <- sqrt(sum(parts[2, ]))
  }
  h <- mean(truth[i]); wc <- (h + z^2 / (2 * n)) / (1 + z^2 / n); wh <- z / (1 + z^2 / n) * sqrt(h * (1 - h) / n + z^2 / (4 * n^2)) * fpc(n, N)
  centre <- h + (wc - h) * fpc(n, N); se_h <- sd0(truth[i]) / sqrt(n) * fpc(n, N)
  list(none = est + c(-1, 1) * t * se_none, answer = est_a + c(-1, 1) * t * se_a, old = est + c(-1, 1) * z * se_old,
       sample = centre + c(-1, 1) * wh, sample_old = h + c(-1, 1) * z * se_h)
}

one <- function(share, fp, fa, n) {
  hits <- vapply(seq_len(RUNS), function(r) {
    truth <- rbinom(N, 1, share); says <- ifelse(truth == 1, rbinom(N, 1, 1 - fa), rbinom(N, 1, fp)); real <- mean(truth)
    i <- sample.int(N, n); v <- intervals(says, truth, i, n)
    if (r <= 2) {   # the written-out intervals are those of the function
      docs <- paste0("d", seq_len(N)); coding <- data.frame(model = "m", doc = docs, condition = "with_text", category = "c", claims_present = says)
      hand <- data.frame(doc = docs[i], category = "c", present = truth[i] == 1)
      f1 <- correct_with_sample(coding, hand); f2 <- correct_with_sample(coding, hand, split = "answer")
      stopifnot(abs(f1$corrected_low - 100 * max(0, v$none[1])) < 1e-6, abs(f1$corrected_high - 100 * min(1, v$none[2])) < 1e-6,
                abs(f2$corrected_low - 100 * max(0, v$answer[1])) < 1e-6, abs(f1$sample_low - 100 * max(0, v$sample[1])) < 1e-6,
                abs(f1$sample_high - 100 * min(1, v$sample[2])) < 1e-6)
    }
    inside <- function(x) x[1] <= real && real <= x[2]
    c(none = inside(v$none), answer = inside(v$answer), old = inside(v$old), sample = inside(v$sample), sample_old = inside(v$sample_old),
      width_none = 100 * diff(v$none), width_answer = 100 * diff(v$answer), width_sample = 100 * diff(v$sample))
  }, numeric(8))
  rowMeans(hits)
}
res <- cbind(settings, t(mapply(one, settings$share, settings$fp, settings$fa, settings$n)))
res[, 5:9] <- round(100 * res[, 5:9], 1); res[, 10:12] <- round(res[, 10:12], 1)
print(res, row.names = FALSE)
cat("\nCoverage in per cent of runs (Monte Carlo SE about 0.5): minimum and mean over all", nrow(res), "settings\n")
print(rbind(minimum = apply(res[, 5:9], 2, min), mean = round(colMeans(res[, 5:9]), 1)))
cat("\nMean width of the interval (percentage points)\n"); print(round(colMeans(res[, 10:12]), 1))
utils::write.csv(res, "data-raw/coverage.csv", row.names = FALSE)
