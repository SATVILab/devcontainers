# Require the counts recorded by both primary candidates in run 48966609136.
# The embedded validator additionally checks paths, raw scatter masks,
# hierarchy and parent fractions against independent external references.
source("validate.R")
reference_counts <- c(119531, 91720, 87022, 54483,
                      34032, 1123, 1044, 14682, 17183, 740, 12116, 14743, 6433,
                      14564, 1308, 1335, 4450, 7471, 3919, 6802, 1569, 2274,
                      1293, 819)
stopifnot(identical(as.numeric(actual), reference_counts))
cat("Matched all 24 primary reference counts exactly.\n")
