#! /usr/local/bin/R

library(dplyr)
library(tidyverse)
library(lubridate)
library(zoo)
#library(rollRegres)

get_slope_intercept <- function(m) {
	# The lm() function is applied to the data in the window
	model <- lm(value ~ time, data = as.data.frame(m))
	# Return the coefficients (slope and intercept)
	coef(model)
}

windows <- c(3, 4, 5, 6, 7, 10, 14)
thresholds <- seq(from=10, to=1000, by=25)

thresholds_df <- data.frame(Threshold=thresholds)
differences_df <- data.frame(index=2:length(thresholds))

# Load full data set.
full_df <- as.data.frame(read.table("data_in/abundance_data.txt", sep="\t", header=TRUE, check.names=FALSE))
full_df$collection_end_date <- as.Date(ymd(full_df$collection_end_date))

full_df_sorted <- full_df %>%
	arrange(collection_end_date) %>%
	mutate(timestep = row_number())

mat <- as.matrix(full_df_sorted %>% select(time=timestep, value=copies_per_mL))

for (win_w in windows) {
	
	# Apply the rolling regression using rollapply
	# width = window_size specifies the window
	# by.column = FALSE ensures the function operates on the whole window of the dataframe
	# align = "right" aligns the result to the end of the window (useful for time series)
	# fill = NA pads the initial results where a full window is not available
	rolling_coefs <- rollapply(mat, width = win_w, FUN = get_slope_intercept,
														 by.column = FALSE, align = "right", fill = NA)

	full_df_sorted$rolling_slope <- rolling_coefs[, "time"]

	p1 <- ggplot(full_df_sorted) + 
		geom_point(aes(x = collection_end_date, y = rolling_slope), color = "#000000", alpha = 1.0, fill = "#ffffff") + 
#		geom_line(color="#0000c0", alpha = 0.6) + 
		scale_x_date(breaks = "2 months", date_labels = "%m/%y", limits=c(min(full_df_sorted$collection_end_date), max(full_df_sorted$collection_end_date))) + 
		theme(legend.position = "none")
	
	ggsave(paste0("roll", win_w, ".png", sep=""), plot = p1, width = 2204, height = 946, units = c("px"), path = "full_set_analysis/")
	
	counts <- c()
	for (t in thresholds) {
		this_c <- sum(full_df_sorted$rolling_slope >= t, na.rm=TRUE) + sum(full_df_sorted$rolling_slope <= (t*-1), na.rm=TRUE)
		counts <- c(counts, this_c)
	}

	new_col_name <- paste("consec_", win_w, "_samples", sep="")

	thresholds_df <- cbind(thresholds_df,counts)
	colnames(thresholds_df)[ncol(thresholds_df)] <- new_col_name

	differences_df <- cbind(differences_df, diff(counts))
	colnames(differences_df)[ncol(differences_df)] <- new_col_name
}

p3 <- ggplot(thresholds_df) + 
#	geom_point(aes(x = Threshold, y = days_3), color = "#000000", alpha = 1.0, fill = "#ffffff") + 
	geom_line(aes(x = Threshold, y = consec_3_samples), color="red", alpha = 0.6) + 
	geom_line(aes(x = Threshold, y = consec_4_samples), color="orange", alpha = 0.6) + 
	geom_line(aes(x = Threshold, y = consec_5_samples), color="green", alpha = 0.6) + 
	geom_line(aes(x = Threshold, y = consec_6_samples), color="blue", alpha = 0.6) + 
	geom_line(aes(x = Threshold, y = consec_7_samples), color="violet", alpha = 0.6) + 
	geom_line(aes(x = Threshold, y = consec_10_samples), color="purple", alpha = 0.6) + 
	geom_line(aes(x = Threshold, y = consec_14_samples), color="black", alpha = 0.6) + 
	labs(x="Threshold for Surge Definition", y="Total \"Surges\"", color="Width of Slope Window")
#	theme(legend.position = "none")
ggsave("slope_ch_by_threshold.png", plot = p3, width = 2204, height = 946, units = c("px"), path = "full_set_analysis/")

p4 <- ggplot(differences_df) + 
	geom_smooth(se=FALSE, aes(x = index, y = consec_3_samples), color="red", alpha = 0.6) + 
	geom_smooth(se=FALSE, aes(x = index, y = consec_4_samples), color="orange", alpha = 0.6) + 
	geom_smooth(se=FALSE, aes(x = index, y = consec_5_samples), color="green", alpha = 0.6) + 
	geom_smooth(se=FALSE, aes(x = index, y = consec_6_samples), color="blue", alpha = 0.6) + 
	geom_smooth(se=FALSE, aes(x = index, y = consec_7_samples), color="violet", alpha = 0.6) + 
	geom_smooth(se=FALSE, aes(x = index, y = consec_10_samples), color="purple", alpha = 0.6) + 
	geom_smooth(se=FALSE, aes(x = index, y = consec_14_samples), color="black", alpha = 0.6) + 
	labs(x="", y="")
#	theme(legend.position = "none")
ggsave("slope_ch_deltas.png", plot = p4, width = 2204, height = 946, units = c("px"), path = "full_set_analysis/")



#fn <- paste0("data_out/surgesets.scored.txt")
#write.table(out_df %>% arrange(match_cost_sec), file = fn, sep = "\t", row.names = FALSE, quote = FALSE, append = FALSE)

