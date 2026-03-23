## Measure of tasks performance accuracy across the motion localizers

# Load necessary libraries
library(tidyverse)

# ============================================================================
# SECTION 1: Define subject lists and task parameters
# ============================================================================

# List of blind (SC) subjects who completed the auditory motion task
subject_list_SC_aud <- c("SC04", "SC07", "SC08", "SC09", "SC10", "SC11", "SC12", "SC13", "SC14")  

# List of blind (SC) subjects who completed the visual motion task
subject_list_SC_vis <- c("SC03", "SC04", "SC07", "SC08", "SC09", "SC10", "SC11", "SC12", "SC13", "SC14")    

# List of sighted control (EB) subjects who completed the auditory motion task
subject_list_EB_aud <- c("EB01", "EB02", "EB03", "EB05", "EB06", "EB07", "EB08", "EB09", "EB10", "EB11")

# Study groups: EB = sighted controls, SC = blind subjects
group <- c("EB", "SC")

# Task names corresponding to bimodal motion localizers
tasks <- c("bimodalMotionAud", "bimodalMotionVis")

# ============================================================================
# SECTION 2: Define file paths
# ============================================================================

# Path to raw behavioral data files
raw_tsv <- "/Volumes/PAUL/datalad/analysis_high-res_BLAM_NIH_vaso_sandbox/inputs/raw"

# Output directory for processed behavioral performance results
output_folder <- "/Volumes/PAUL/datalad/analysis_high-res_BLAM_NIH_vaso_sandbox/outputs/derivatives/behavioral_performance"

# Subdirectory for saving figure outputs
figures_path <- paste(output_folder, "figures", sep = "/")

# Create output directories if they don't exist
if (!dir.exists(output_folder)) {
  dir.create(output_folder)
}
if (!dir.exists(figures_path)) {
  dir.create(figures_path)
}

# ============================================================================
# SECTION 3: Initialize data frame for storing performance metrics
# ============================================================================

# Create empty data frame to accumulate results across all subjects
# Columns include: subject identifier, group assignment, task type, session/run info
# Plus multiple accuracy and reaction time measures for one-back and fixation tasks
# Across static, motion, horizontal, and vertical stimulus conditions
performance_data <- data.frame(subject = character(), 
                          group = character(), 
                          task = character(), 
                          session = integer(),
                          run = integer(), 
                          # One-back task accuracy measures
                          static_accuracy_oneback = numeric(),
                          motion_accuracy_oneback = numeric(),
                          horizontal_accuracy_oneback = numeric(),
                          vertical_accuracy_oneback = numeric(),
                          accuracy_oneback = numeric(),
                          # One-back task reaction time measures (mean and SD)
                          static_RT_oneback= numeric(),
                          static_RT_oneback_sd = numeric(),
                          motion_RT_oneback = numeric(),
                          motion_RT_oneback_sd = numeric(),
                          horizontal_RT_oneback = numeric(),
                          horizontal_RT_oneback_sd = numeric(),
                          vertical_RT_oneback = numeric(),
                          vertical_RT_oneback_sd = numeric(),
                          RT_oneback = numeric(),
                          RT_oneback_sd = numeric(),
                          # Fixation task accuracy measures
                          static_accuracy_fixation = numeric(),
                          motion_accuracy_fixation = numeric(),
                          horizontal_accuracy_fixation = numeric(),
                          vertical_accuracy_fixation = numeric(),
                          accuracy_fixation = numeric(),
                          # Fixation task reaction time measures (mean and SD)
                          static_RT_fixation = numeric(),
                          static_RT_fixation_sd = numeric(),
                          motion_RT_fixation = numeric(),
                          motion_RT_fixation_sd = numeric(),
                          horizontal_RT_fixation = numeric(),
                          horizontal_RT_fixation_sd = numeric(),
                          vertical_RT_fixation = numeric(),
                          vertical_RT_fixation_sd = numeric(),
                          RT_fixation = numeric(),
                          RT_fixation_sd = numeric(),
                          stringsAsFactors = FALSE)

# ============================================================================
# SECTION 4: Main loop to process each subject's behavioral data
# ============================================================================

# Iterate through each group and task combination
for (grp in group) {

  for (task in tasks) {
    
    # Select appropriate subject list based on group and task
    if (grp == "SC" && task == "bimodalMotionAud") {
      subjects <- subject_list_SC_aud
    } else if (grp == "EB" && task == "bimodalMotionAud") {
      subjects <- subject_list_EB_aud
    } else if (grp == "SC" && task == "bimodalMotionVis") {
      subjects <- subject_list_SC_vis
    } else {
      next
    }

    # Map task name to modality type (auditory or visual)
    if (task == "bimodalMotionAud") {
      modality <- "auditory"
    } else if (task == "bimodalMotionVis") {
      modality <- "visual"
    }

    print(paste("Processing group:", grp, ", task:", task))

    # Process each subject in the current group/task combination
    for (subj in subjects) {
      
      # Construct file path to subject's data directory
      tsv_path <- paste(raw_tsv, "/sub-", subj, sep = "")
      
      # Find all event files matching the current task (searches recursively)
      # Pattern matches files like "sub-SC01_ses-1_bimodalMotionAud_run-1_events.tsv"
      tsv_files <- list.files(tsv_path, pattern = paste0(task, ".*\\.tsv$"), recursive = TRUE, full.names = TRUE)

      # Skip this subject if no matching files found
      if (length(tsv_files) == 0) {
        warning(paste("No files found for subject:", subj, "and task:", task))
        next
      }

      # Print found file path for debugging and verification
      print(paste("Found file for subject:", subj, ", task:", task, "->", tsv_files))

      # Process each run/session file for the current subject
      for (file in tsv_files) {

        print(paste("Processing file:", file))

        # Extract session number from filename using regex pattern "ses-X"
        session <- str_extract(file, "ses-[0-9]+")
        # Extract run number from filename using regex pattern "run-X"
        run <- str_extract(file, "run-[0-9]+")

        print(paste("Session:", session, ", Run:", run))

        # Read the event timing file (TSV format)
        events <- read_tsv(file)
        
        # Filter events: keep only trials with targets (target > 0) or response events
        # This removes non-trial events and focuses on stimulus presentations and responses
        events$target <- as.numeric(events$target)

        events <- events %>% 
                  filter(target > 0 | trial_type == "response")
      
        # ====================================================================
        # For each stimulus trial, find corresponding response within 3 seconds
        # Mark as correct (1) if response found, incorrect (0) if no response
        # Also compute reaction time as the difference between response and stimulus onset
        # ====================================================================
        
        # Blind subjects (SC) perform both one-back and fixation target tasks
        if (grp == "SC") {

          events_performance <- events %>% 
                            # One-back task: target==2 indicates sound/motion target
                            mutate(correct_target_oneback = ifelse(target == 2 & (lead(trial_type, n = 1) == "response" & lead(onset, n = 1) <= onset + 3), 1, 0),
                                  # Fixation task: target==1 indicates fixation target
                                  correct_target_fixation = ifelse(target == 1 & (lead(trial_type, n = 1) == "response" & lead(onset, n = 1) <= onset + 3), 1, 0),
                                  # Reaction time for one-back task (in seconds)
                                  RT_target_oneback = ifelse(target == 2 & (lead(trial_type, n = 1) == "response" & lead(onset, n = 1) <= onset + 3), lead(onset, n = 1) - onset, "nan"),
                                  # Reaction time for fixation task (in seconds)
                                  RT_target_fixation = ifelse(target == 1 & (lead(trial_type, n = 1) == "response" & lead(onset, n = 1) <= onset + 3), lead(onset, n = 1) - onset, "nan"))

        } else { 
          # Sighted controls (EB) perform only one-back task
          # Special handling for first two EB subjects (EB01, EB02) who responded to all targets
          if (subj == "EB01" | subj == "EB02") { 

          events_performance <- events %>% 
                    # These subjects responded to all targets (target > 0)
                    mutate(correct_target_oneback = ifelse(target > 0 & (lead(trial_type, n = 1) == "response" & lead(onset, n = 1) <= onset + 3), 1, 0),
                          RT_target_oneback = ifelse(target > 0 & (lead(trial_type, n = 1) == "response" & lead(onset, n = 1) <= onset + 3), lead(onset, n = 1) - onset, "nan"))

          } else {
          # Other EB subjects only responded to one-back targets (target == 2)
          events_performance <- events %>% 
                    mutate(correct_target_oneback = ifelse(target == 2 & (lead(trial_type, n = 1) == "response" & lead(onset, n = 1) <= onset + 3), 1, 0),
                          RT_target_oneback = ifelse(target == 2 & (lead(trial_type, n = 1) == "response" & lead(onset, n = 1) <= onset + 3), lead(onset, n = 1) - onset, "nan"))
          } 

        }

        # Save processed performance data to output file
        # Replaces "_events.tsv" with "_performance.tsv" in filename
        filename <- basename(file)
        output_file <- sub("\\_events.tsv$", "_performance.tsv", filename)
        write_tsv(events_performance, paste0(output_folder, "/", output_file))

        # ====================================================================
        # Calculate performance metrics (accuracy and reaction time)
        # ====================================================================
        
        # Accuracy is computed separately for:
        # - One-back vs fixation target tasks
        # - Static vs motion stimulus types
        # - Horizontal vs vertical motion directions

        # Handle different target definitions for EB01/EB02 vs other subjects
        if (subj == "EB01" | subj == "EB02") { 

          # EB01/EB02: Calculate accuracy for one-back task (all target types)
          static_accuracy_oneback <- sum(events_performance$correct_target_oneback[events_performance$trial_type == paste0(modality, "_static") & events_performance$target > 0], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_static") & events_performance$target > 0])
          motion_accuracy_oneback <- sum(events_performance$correct_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$target > 0], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_motion") & events_performance$target > 0])
          horizontal_accuracy_oneback <- sum(events_performance$correct_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "horizontal" & events_performance$target > 0], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "horizontal" & events_performance$target > 0])
          vertical_accuracy_oneback <- sum(events_performance$correct_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "vertical" & events_performance$target > 0], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "vertical" & events_performance$target > 0])
          accuracy_oneback <- sum(events_performance$correct_target_oneback[events_performance$target > 0], na.rm = TRUE) / length(events_performance$target[events_performance$target > 0 & !is.na(events_performance$target)])

        } else {
          # Other subjects (SC and EB except EB01/EB02): Only target==2 counts
          static_accuracy_oneback <- sum(events_performance$correct_target_oneback[events_performance$trial_type == paste0(modality, "_static") & events_performance$target == 2], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_static") & events_performance$target == 2])
          motion_accuracy_oneback <- sum(events_performance$correct_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$target == 2], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_motion") & events_performance$target == 2])
          horizontal_accuracy_oneback <- sum(events_performance$correct_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "horizontal" & events_performance$target == 2], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "horizontal" & events_performance$target == 2])
          vertical_accuracy_oneback <- sum(events_performance$correct_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "vertical" & events_performance$target == 2], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "vertical" & events_performance$target == 2])
          accuracy_oneback <- sum(events_performance$correct_target_oneback[events_performance$target == 2], na.rm = TRUE) / length(events_performance$target[events_performance$target == 2 & !is.na(events_performance$target)])
        
        }

        # Calculate mean reaction time and standard deviation for one-back task
        static_RT_oneback <- mean(as.numeric(events_performance$RT_target_oneback[events_performance$trial_type == paste0(modality, "_static") & events_performance$correct_target_oneback == 1]), na.rm = TRUE)
        static_RT_oneback_sd <- sd(as.numeric(events_performance$RT_target_oneback[events_performance$trial_type == paste0(modality, "_static") & events_performance$correct_target_oneback == 1]), na.rm = TRUE)
        motion_RT_oneback <- mean(as.numeric(events_performance$RT_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$correct_target_oneback == 1]), na.rm = TRUE)
        motion_RT_oneback_sd <- sd(as.numeric(events_performance$RT_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$correct_target_oneback == 1]), na.rm = TRUE)
        horizontal_RT_oneback <- mean(as.numeric(events_performance$RT_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "horizontal" & events_performance$correct_target_oneback == 1]), na.rm = TRUE)
        horizontal_RT_oneback_sd <- sd(as.numeric(events_performance$RT_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "horizontal" & events_performance$correct_target_oneback == 1]), na.rm = TRUE)
        vertical_RT_oneback <- mean(as.numeric(events_performance$RT_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "vertical" & events_performance$correct_target_oneback == 1]), na.rm = TRUE)
        vertical_RT_oneback_sd <- sd(as.numeric(events_performance$RT_target_oneback[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "vertical" & events_performance$correct_target_oneback == 1]), na.rm = TRUE)
        RT_oneback <- mean(as.numeric(events_performance$RT_target_oneback[events_performance$correct_target_oneback == 1]), na.rm = TRUE)
        RT_oneback_sd <- sd(as.numeric(events_performance$RT_target_oneback[events_performance$correct_target_oneback == 1]), na.rm = TRUE)

        # Initialize fixation task metrics as NA (only available for SC group)
        static_accuracy_fixation <- NA
        motion_accuracy_fixation <- NA
        horizontal_accuracy_fixation <- NA
        vertical_accuracy_fixation <- NA
        accuracy_fixation <- NA 
        static_RT_fixation <- NA
        static_RT_fixation_sd <- NA
        motion_RT_fixation <- NA
        motion_RT_fixation_sd <- NA
        horizontal_RT_fixation <- NA
        horizontal_RT_fixation_sd <- NA
        vertical_RT_fixation <- NA
        vertical_RT_fixation_sd <- NA
        RT_fixation <- NA
        RT_fixation_sd <- NA

        # Calculate fixation task metrics for blind subjects (SC) only
        if (grp == "SC") {
          static_accuracy_fixation <- sum(events_performance$correct_target_fixation[events_performance$trial_type == paste0(modality, "_static") & events_performance$target == 1], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_static") & events_performance$target == 1])
          motion_accuracy_fixation <- sum(events_performance$correct_target_fixation[events_performance$trial_type == paste0(modality, "_motion") & events_performance$target == 1], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_motion") & events_performance$target == 1])
          horizontal_accuracy_fixation <- sum(events_performance$correct_target_fixation[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "horizontal" & events_performance$target == 1], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "horizontal" & events_performance$target == 1])
          vertical_accuracy_fixation <- sum(events_performance$correct_target_fixation[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "vertical" & events_performance$target == 1], na.rm = TRUE) / length(events_performance$target[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "vertical" & events_performance$target == 1])
          accuracy_fixation <- sum(events_performance$correct_target_fixation, na.rm = TRUE) / sum(events_performance$fixationTarget, na.rm = TRUE)

          # Calculate reaction times for fixation task
          static_RT_fixation <- mean(as.numeric(events_performance$RT_target_fixation[events_performance$trial_type == paste0(modality, "_static") & events_performance$correct_target_fixation == 1]), na.rm = TRUE)
          static_RT_fixation_sd <- sd(as.numeric(events_performance$RT_target_fixation[events_performance$trial_type == paste0(modality, "_static") & events_performance$correct_target_fixation == 1]), na.rm = TRUE)
          motion_RT_fixation <- mean(as.numeric(events_performance$RT_target_fixation[events_performance$trial_type == paste0(modality, "_motion") & events_performance$correct_target_fixation == 1]), na.rm = TRUE)
          motion_RT_fixation_sd <- sd(as.numeric(events_performance$RT_target_fixation[events_performance$trial_type == paste0(modality, "_motion") & events_performance$correct_target_fixation == 1]), na.rm = TRUE)
          horizontal_RT_fixation <- mean(as.numeric(events_performance$RT_target_fixation[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "horizontal" & events_performance$correct_target_fixation == 1]), na.rm = TRUE)
          horizontal_RT_fixation_sd <- sd(as.numeric(events_performance$RT_target_fixation[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "horizontal" & events_performance$correct_target_fixation == 1]), na.rm = TRUE)
          vertical_RT_fixation <- mean(as.numeric(events_performance$RT_target_fixation[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "vertical" & events_performance$correct_target_fixation == 1]), na.rm = TRUE)
          vertical_RT_fixation_sd <- sd(as.numeric(events_performance$RT_target_fixation[events_performance$trial_type == paste0(modality, "_motion") & events_performance$axis == "vertical" & events_performance$correct_target_fixation == 1]), na.rm = TRUE)
          RT_fixation <- mean(as.numeric(events_performance$RT_target_fixation[events_performance$correct_target_fixation == 1]), na.rm = TRUE)
          RT_fixation_sd <- sd(as.numeric(events_performance$RT_target_fixation[events_performance$correct_target_fixation == 1]), na.rm = TRUE)
        }

        # Add calculated metrics as a new row to the performance_data frame
        performance_data <- rbind(performance_data, 
                                  data.frame(subject = subj, 
                                            group = grp, 
                                            task = task,
                                            session = session,
                                            run = run,
                                            static_accuracy_oneback = static_accuracy_oneback,
                                            motion_accuracy_oneback = motion_accuracy_oneback,
                                            horizontal_accuracy_oneback = horizontal_accuracy_oneback,
                                            vertical_accuracy_oneback = vertical_accuracy_oneback,
                                            accuracy_oneback = accuracy_oneback,
                                            static_RT_oneback = static_RT_oneback,
                                            static_RT_oneback_sd = static_RT_oneback_sd,
                                            motion_RT_oneback = motion_RT_oneback,
                                            motion_RT_oneback_sd = motion_RT_oneback_sd,
                                            horizontal_RT_oneback = horizontal_RT_oneback,
                                            horizontal_RT_oneback_sd = horizontal_RT_oneback_sd,
                                            vertical_RT_oneback = vertical_RT_oneback,
                                            vertical_RT_oneback_sd = vertical_RT_oneback_sd,
                                            RT_oneback = RT_oneback,
                                            RT_oneback_sd = RT_oneback_sd,
                                            static_accuracy_fixation = static_accuracy_fixation,
                                            motion_accuracy_fixation = motion_accuracy_fixation,
                                            horizontal_accuracy_fixation = horizontal_accuracy_fixation,
                                            vertical_accuracy_fixation = vertical_accuracy_fixation,
                                            accuracy_fixation = accuracy_fixation,
                                            static_RT_fixation = static_RT_fixation,
                                            static_RT_fixation_sd = static_RT_fixation_sd,
                                            motion_RT_fixation = motion_RT_fixation,
                                            motion_RT_fixation_sd = motion_RT_fixation_sd,
                                            horizontal_RT_fixation = horizontal_RT_fixation,
                                            horizontal_RT_fixation_sd = horizontal_RT_fixation_sd,
                                            vertical_RT_fixation = vertical_RT_fixation,
                                            vertical_RT_fixation_sd = vertical_RT_fixation_sd,
                                            RT_fixation = RT_fixation,
                                            RT_fixation_sd = RT_fixation_sd))
      }
  }

}
}

# ============================================================================
# SECTION 5: Data visualization and statistical analysis
# ============================================================================

library(ggplot2)

# Filter data to include only session 2 (remove other sessions for analysis)
performance_data <- performance_data %>% 
                              filter(session == "ses-02")

# Define color scheme for groups
group_variable <- c("EB", "SC")
task <- "auditory"
tasks_variable <- "accuracy_sound" 

EB_color <- c('#FF9E4A')  # Orange color for sighted controls
SC_color <- c('#69aa99')  # Teal color for blind subjects

# Convert performance data from wide to long format for plotting
# Each row becomes multiple rows, one per measure
performance_data_long <- performance_data %>%
              pivot_longer(cols = c(static_accuracy_oneback, motion_accuracy_oneback, horizontal_accuracy_oneback, vertical_accuracy_oneback, accuracy_oneback, static_RT_oneback, motion_RT_oneback, horizontal_RT_oneback, vertical_RT_oneback, 
                                    RT_oneback, static_accuracy_fixation, motion_accuracy_fixation, horizontal_accuracy_fixation, vertical_accuracy_fixation, accuracy_fixation, static_RT_fixation, motion_RT_fixation, horizontal_RT_fixation, 
                                    vertical_RT_fixation, RT_fixation), 
                     names_to = "measure", 
                     values_to = "value")

# Keep only essential columns
performance_data_long <- performance_data_long %>%
              select(subject, group, task, measure, value)

# Calculate mean and SD performance for each subject across all runs/sessions
data_performance_mean <- performance_data_long %>%
                    group_by(subject, group, task, measure) %>%
                    summarise(mean_subj = mean(value, na.rm = TRUE),
                              sd = sd(value, na.rm = TRUE))

# Calculate group-level mean and SE performance (averaging across subjects)
data_performance_mean_group <- data_performance_mean %>%
                    group_by(group, task, measure) %>%
                    summarise(mean = mean(mean_subj, na.rm = TRUE),
                              sd = sd(mean_subj, na.rm = TRUE),
                              se = sd / sqrt(n()))

# ============================================================================
# PLOT 1: One-back task accuracy - Auditory - Static vs Motion
# ============================================================================

# Extract and print descriptive statistics for one-back auditory accuracy
EB_mean_static_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "EB" & measure == "static_accuracy_oneback")$mean
EB_sd_static_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "EB" & measure == "static_accuracy_oneback")$sd
print(paste("Mean accuracy for static one back in group", "EB", "is:", EB_mean_static_accuracy_sound, "with standard deviation:", EB_sd_static_accuracy_sound))
SC_mean_static_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "SC" & measure == "static_accuracy_oneback")$mean
SC_sd_static_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "SC" & measure == "static_accuracy_oneback")$sd
print(paste("Mean accuracy for static one back in group", "SC", "is:", SC_mean_static_accuracy_sound, "with standard deviation:", SC_sd_static_accuracy_sound))
EB_mean_motion_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "EB" & measure == "motion_accuracy_oneback")$mean
EB_sd_motion_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "EB" & measure == "motion_accuracy_oneback")$sd
print(paste("Mean accuracy for motion one back in group", "EB", "is:", EB_mean_motion_accuracy_sound, "with standard deviation:", EB_sd_motion_accuracy_sound))
SC_mean_motion_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "SC" & measure == "motion_accuracy_oneback")$mean
SC_sd_motion_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "SC" & measure == "motion_accuracy_oneback")$sd
print(paste("Mean accuracy for motion one back in group", "SC", "is:", SC_mean_motion_accuracy_sound, "with standard deviation:", SC_sd_motion_accuracy_sound))

plot_name <- paste('one_back_auditory', sep = '')

# Select data for this plot
data_to_plot <- subset(data_performance_mean, 
                        measure %in% c("static_accuracy_oneback", "motion_accuracy_oneback") &
                        task == "bimodalMotionAud")

set.seed(123) # for reproducibility of jitter positions

# Create plot with individual subject points and group means with error bars
ggplot() +
    geom_point(data = data_to_plot, aes(x = measure, y = mean_subj*100, color = fct_rev(group)), size = 8, alpha = 0.4, stroke = 0, position = position_jitterdodge(jitter.width = 0.3, jitter.height = 0, dodge.width = 0.6)) +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100, group = fct_rev(group)), color = "#505050", fun.data = "mean_se", geom = "errorbar", width = .09, linewidth = 1.5, alpha = 1, show.legend = FALSE, position = position_dodge(width = 0.5)) +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100, group = fct_rev(group)), color = "#505050", fun = "mean", geom = "crossbar", width = .3, size = 1.5, alpha = 1, show.legend = FALSE, position = position_dodge(width = 0.5)) +
    scale_color_manual(limits = c("SC", "EB"), values = c(SC_color, EB_color)) +
    scale_y_continuous(limits = c(0, 105), breaks = seq(0, 100, by = 20)) +
    scale_x_discrete(limits = c("static_accuracy_oneback", "motion_accuracy_oneback"), labels = c("static_accuracy_oneback" = "Static", "motion_accuracy_oneback" = "Motion")) +
    ggtitle("one_back_auditory") +
    theme_classic() +
    labs(x="", y="Accuracy (%)") +
    theme(text=element_text(size=12), axis.line = element_line(linewidth = 1.5), axis.text.x = element_text(size=30, colour="black", angle = 0, vjust = 0.5, hjust = 0.5), axis.text.y = element_text(size=30, colour='black'), legend.title = element_blank())

# Save plot as SVG file
ggsave(paste(figures_path, paste(plot_name, '.svg', sep = ''), sep = '/'), device = "svg", units = "in", width = 6.54, height = 5.5, dpi = 300)

# Run two-way repeated measures ANOVA for one-back auditory accuracy
# Factors: group (EB vs SC) and stimulus type (static vs motion)
one_back_auditory_data <- subset(performance_data_long, 
                                    measure %in% c("static_accuracy_oneback", "motion_accuracy_oneback") &
                                    task == "bimodalMotionAud")

one_back_auditory_data$group <- as.factor(one_back_auditory_data$group)
one_back_auditory_data$measure <- as.factor(one_back_auditory_data$measure)

anova_result <- aov(value ~ group * measure + Error(subject/(measure)), data = one_back_auditory_data)

summary(anova_result)

# ============================================================================
# PLOT 2: One-back task accuracy - Auditory - Horizontal vs Vertical motion
# ============================================================================

plot_name <- paste('one_back_auditory_horizontal_vertical', sep = '')

# Select data comparing horizontal and vertical motion discrimination
data_to_plot <- subset(data_performance_mean, 
                        measure %in% c("horizontal_accuracy_oneback", "vertical_accuracy_oneback") &
                        task == "bimodalMotionAud")

# Extract and print descriptive statistics
EB_mean_horizontal_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "EB" & measure == "horizontal_accuracy_oneback")$mean
EB_sd_horizontal_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "EB" & measure == "horizontal_accuracy_oneback")$sd
print(paste("Mean accuracy for one horizontal back in group", "EB", "is:", EB_mean_horizontal_accuracy_sound, "with standard deviation:", EB_sd_horizontal_accuracy_sound))
SC_mean_horizontal_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "SC" & measure == "horizontal_accuracy_oneback")$mean
SC_sd_horizontal_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "SC" & measure == "horizontal_accuracy_oneback")$sd
print(paste("Mean accuracy for one horizontal back in group", "SC", "is:", SC_mean_horizontal_accuracy_sound, "with standard deviation:", SC_sd_horizontal_accuracy_sound))
EB_mean_vertical_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "EB" & measure == "vertical_accuracy_oneback")$mean
EB_sd_vertical_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "EB" & measure == "vertical_accuracy_oneback")$sd
print(paste("Mean accuracy for one vertical back in group", "EB", "is:", EB_mean_vertical_accuracy_sound, "with standard deviation:", EB_sd_vertical_accuracy_sound))
SC_mean_vertical_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "SC" & measure == "vertical_accuracy_oneback")$mean
SC_sd_vertical_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionAud" & group == "SC" & measure == "vertical_accuracy_oneback")$sd
print(paste("Mean accuracy for one vertical back in group", "SC", "is:", SC_mean_vertical_accuracy_sound, "with standard deviation:", SC_sd_vertical_accuracy_sound))

# Create plot
ggplot() +
    geom_point(data = data_to_plot, aes(x = measure, y = mean_subj*100, color = fct_rev(group)), size = 8, alpha = 0.4, stroke = 0, position = position_jitterdodge(jitter.width = 0.3, jitter.height = 0, dodge.width = 0.6)) +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100, group = fct_rev(group)), color = "#505050", fun.data = "mean_se", geom = "errorbar", width = .09, linewidth = 1.5, alpha = 1, show.legend = FALSE, position = position_dodge(width = 0.5)) +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100, group = fct_rev(group)), color = "#505050", fun = "mean", geom = "crossbar", width = .3, size = 1.5, alpha = 1, show.legend = FALSE, position = position_dodge(width = 0.5)) +
    scale_color_manual(limits = c("SC", "EB"), values = c(SC_color, EB_color)) +
    scale_y_continuous(limits = c(0, 105), breaks = seq(0, 100, by = 20)) +
    scale_x_discrete(limits = c("horizontal_accuracy_oneback", "vertical_accuracy_oneback"), labels = c("horizontal_accuracy_oneback" = "Horizontal", "vertical_accuracy_oneback" = "Vertical")) +
    ggtitle("one_back_auditory_horizontal_vertical") +
    theme_classic() +
    labs(x="", y="Accuracy (%)") +
    theme(text=element_text(size=12), axis.line = element_line(linewidth = 1.5), axis.text.x = element_text(size=30, colour="black", angle = 0, vjust = 0.5, hjust = 0.5), axis.text.y = element_text(size=30, colour='black'), legend.title = element_blank())

ggsave(paste(figures_path, paste(plot_name, '.svg', sep = ''), sep = '/'), device = "svg", units = "in", width = 6.54, height = 5.5, dpi = 300)

# Statistical test: Two-way ANOVA comparing horizontal and vertical motion discrimination
anova_result <- aov(mean_subj*100 ~ group * measure + Error(subject/(measure)), data = data_to_plot)
summary(anova_result) 

# Alternative: Linear mixed effects model
library(lme4)
model <- lmer(mean_subj ~ measure*group + (1|subject), data = data_to_plot)
summary(model)
anova(model) 

# ============================================================================
# PLOT 3: One-back task accuracy - Visual - Static vs Motion (SC group only)
# ============================================================================

plot_name <- paste('one_back_visual', sep = '')

# Select visual task data for SC group
data_to_plot <- subset(data_performance_mean, 
                        measure %in% c("static_accuracy_oneback", "motion_accuracy_oneback") &
                        task == "bimodalMotionVis")

# Extract and print descriptive statistics
SC_mean_static_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "static_accuracy_oneback")$mean
SC_sd_static_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "static_accuracy_oneback")$sd
print(paste("Mean accuracy for static one back in group", "SC", "is:", SC_mean_static_accuracy_sound, "with standard deviation:", SC_sd_static_accuracy_sound))
SC_mean_motion_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "motion_accuracy_oneback")$mean
SC_sd_motion_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "motion_accuracy_oneback")$sd
print(paste("Mean accuracy for motion one back in group", "SC", "is:", SC_mean_motion_accuracy_sound, "with standard deviation:", SC_sd_motion_accuracy_sound))

# Create plot (single group, no dodge needed)
ggplot() +
    geom_point(data = data_to_plot, aes(x = measure, y = mean_subj*100, color = group), size = 8, alpha = 0.4, stroke = 0, position = position_jitter(width = 0.3, height = 0)) +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100), color = "#505050", fun.data = "mean_se", geom = "errorbar", width = .09, linewidth = 1.5, alpha = 1, show.legend = FALSE) +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100), color = "#505050", fun = "mean", geom = "crossbar", width = .3, size = 1.5, alpha = 1, show.legend = FALSE) +
    scale_color_manual(limits = c("SC"), values = c(SC_color)) +
    scale_y_continuous(limits = c(0, 105), breaks = seq(0, 100, by = 20)) +
    scale_x_discrete(limits = c("static_accuracy_oneback", "motion_accuracy_oneback"), labels = c("static_accuracy_oneback" = "Static", "motion_accuracy_oneback" = "Motion")) +
    ggtitle("one_back_visual") +
    theme_classic() +
    labs(x="", y="Accuracy (%)") +
    theme(text=element_text(size=12), axis.line = element_line(linewidth = 1.5), axis.text.x = element_text(size=30, colour="black", angle = 0, vjust = 0.5, hjust = 0.5), axis.text.y = element_text(size=30, colour='black'), legend.title = element_blank())

ggsave(paste(figures_path, paste(plot_name, '.svg', sep = ''), sep = '/'), device = "svg", units = "in", width = 4.3, height = 5.5, dpi = 300)
 
# Statistical test: Paired Wilcoxon rank-sum test (non-parametric paired test)
# Test whether static vs motion accuracy differs significantly
wilcox.test(data_to_plot$mean_subj[data_to_plot$measure == "static_accuracy_oneback"], data_to_plot$mean_subj[data_to_plot$measure == "motion_accuracy_oneback"], paired = TRUE)

# ============================================================================
# PLOT 4: One-back task accuracy - Visual - Horizontal vs Vertical motion (SC group only)
# ============================================================================

plot_name <- paste('one_back_visual_horizontal_vertical', sep = '')

# Select visual task data comparing horizontal and vertical motion
data_to_plot <- subset(data_performance_mean, 
                        measure %in% c("horizontal_accuracy_oneback", "vertical_accuracy_oneback") &
                        task == "bimodalMotionVis")

# Extract and print descriptive statistics
SC_mean_horizontal_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "horizontal_accuracy_oneback")$mean
SC_sd_horizontal_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "horizontal_accuracy_oneback")$sd
print(paste("Mean accuracy for one horizontal back in group", "SC", "is:", SC_mean_horizontal_accuracy_sound, "with standard deviation:", SC_sd_horizontal_accuracy_sound))
SC_mean_vertical_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "vertical_accuracy_oneback")$mean
SC_sd_vertical_accuracy_sound <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "vertical_accuracy_oneback")$sd
print(paste("Mean accuracy for one vertical back in group", "SC", "is:", SC_mean_vertical_accuracy_sound, "with standard deviation:", SC_sd_vertical_accuracy_sound))

# Create plot
ggplot() +
    geom_point(data = data_to_plot, aes(x = measure, y = mean_subj*100, color = group), size = 8, alpha = 0.4, stroke = 0, position = position_jitter(width = 0.3, height = 0)) +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100), color = "#505050", fun.data = "mean_se", geom = "errorbar", width = .09, linewidth = 1.5, alpha = 1, show.legend = FALSE, position = position_dodge(width = 0.5)) +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100), color = "#505050", fun = "mean", geom = "crossbar", width = .3, size = 1.5, alpha = 1, show.legend = FALSE, position = position_dodge(width = 0.5)) +
    scale_color_manual(limits = c("SC"), values = c(SC_color)) +
    scale_y_continuous(limits = c(0, 105), breaks = seq(0, 100, by = 20)) +
    scale_x_discrete(limits = c("horizontal_accuracy_oneback", "vertical_accuracy_oneback"), labels = c("horizontal_accuracy_oneback" = "Horizontal", "vertical_accuracy_oneback" = "Vertical")) +
    ggtitle("one_back_visual_horizontal_vertical") +
    theme_classic() +
    labs(x="", y="Accuracy (%)") +
    theme(text=element_text(size=12), axis.line = element_line(linewidth = 1.5), axis.text.x = element_text(size=30, colour="black", angle = 0, vjust = 0.5, hjust = 0.5), axis.text.y = element_text(size=30, colour='black'), legend.title = element_blank())

ggsave(paste(figures_path, paste(plot_name, '.svg', sep = ''), sep = '/'), device = "svg", units = "in", width = 4.3, height = 5.5, dpi = 300)

# Statistical test: Paired Wilcoxon test comparing horizontal vs vertical motion
wilcox.test(data_to_plot$mean_subj[data_to_plot$measure == "horizontal_accuracy_oneback"], data_to_plot$mean_subj[data_to_plot$measure == "vertical_accuracy_oneback"], paired = TRUE)

# ============================================================================
# PLOT 5: Fixation task accuracy - Visual - Static vs Motion (SC group only)
# ============================================================================

plot_name <- paste('fixation_visual', sep = '')

# Select visual task fixation accuracy data
data_to_plot <- subset(data_performance_mean, 
                        measure %in% c("static_accuracy_fixation", "motion_accuracy_fixation") &
                        task == "bimodalMotionVis")

# Extract and print descriptive statistics
SC_mean_static_accuracy_fixation <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "static_accuracy_fixation")$mean
SC_sd_static_accuracy_fixation <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "static_accuracy_fixation")$sd
print(paste("Mean accuracy for static fixation in group", "SC", "is:", SC_mean_static_accuracy_fixation, "with standard deviation:", SC_sd_static_accuracy_fixation))
SC_mean_motion_accuracy_fixation <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "motion_accuracy_fixation")$mean
SC_sd_motion_accuracy_fixation <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "motion_accuracy_fixation")$sd
print(paste("Mean accuracy for motion fixation in group", "SC", "is:", SC_mean_motion_accuracy_fixation, "with standard deviation:", SC_sd_motion_accuracy_fixation))

# Create plot
ggplot() +
    geom_point(data = data_to_plot, aes(x = measure, y = mean_subj*100, color = group), size = 8, alpha = 0.4, stroke = 0, position = position_jitter(width = 0.3, height = 0)) +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100), color = "#505050", fun.data = "mean_se", geom = "errorbar", width = .09, linewidth = 1.5, alpha = 1, show.legend =  FALSE) +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100), color = "#505050", fun = "mean", geom = "crossbar", width = .3, size = 1.5, alpha = 1, show.legend = FALSE) +
    scale_color_manual(limits = c("SC"), values = c(SC_color)) + 
    scale_y_continuous(limits = c(0, 105), breaks = seq(0, 100, by = 20)) +
    scale_x_discrete(limits = c("static_accuracy_fixation", "motion_accuracy_fixation"), labels = c("static_accuracy_fixation" = "Static", "motion_accuracy_fixation" = "Motion")) +
    ggtitle("fixation_visual") +
    theme_classic() +
    labs(x="", y="Accuracy (%)") +
    theme(text=element_text(size=12), axis.line = element_line(linewidth = 1.5), axis.text.x = element_text(size=30, colour="black", angle = 0, vjust = 0.5, hjust = 0.5), axis.text.y = element_text(size=30, colour='black'), legend.title = element_blank())  

ggsave(paste(figures_path, paste(plot_name, '.svg', sep = ''), sep = '/'), device = "svg", units = "in", width = 4.3, height = 5.5, dpi = 300)

# Statistical test: Paired Wilcoxon test comparing static vs motion fixation accuracy
wilcox.test(data_to_plot$mean_subj[data_to_plot$measure == "static_accuracy_fixation"], data_to_plot$mean_subj[data_to_plot$measure == "motion_accuracy_fixation"], paired = TRUE)

# ============================================================================
# PLOT 6: Fixation task accuracy - Visual - Horizontal vs Vertical motion (SC group only)
# ============================================================================

plot_name <- paste('fixation_visual_horizontal_vertical', sep = '')

# Select visual task fixation accuracy data comparing horizontal and vertical motion
data_to_plot <- subset(data_performance_mean, 
                        measure %in% c("horizontal_accuracy_fixation", "vertical_accuracy_fixation") &
                        task == "bimodalMotionVis")

# Extract and print descriptive statistics
SC_mean_horizontal_accuracy_fixation <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "horizontal_accuracy_fixation")$mean
SC_sd_horizontal_accuracy_fixation <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "horizontal_accuracy_fixation")$sd
print(paste("Mean accuracy for horizontal fixation in group", "SC", "is:", SC_mean_horizontal_accuracy_fixation, "with standard deviation:", SC_sd_horizontal_accuracy_fixation))
SC_mean_vertical_accuracy_fixation <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "vertical_accuracy_fixation")$mean  
SC_sd_vertical_accuracy_fixation <- subset(data_performance_mean_group, task == "bimodalMotionVis" & group == "SC" & measure == "vertical_accuracy_fixation")$sd
print(paste("Mean accuracy for vertical fixation in group", "SC", "is:", SC_mean_vertical_accuracy_fixation, "with standard deviation:", SC_sd_vertical_accuracy_fixation))

# Create plot
ggplot() +
    geom_point(data = data_to_plot, aes(x = measure, y = mean_subj*100, color = group), size = 8, alpha = 0.4, stroke = 0, position = position_jitter(width = 0.3, height = 0))  +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100), color = "#505050", fun.data = "mean_se", geom = "errorbar", width = .09, linewidth = 1.5, alpha = 1, show.legend = FALSE) +
    stat_summary(data = data_to_plot, aes(x = measure, y = mean_subj*100), color = "#505050", fun = "mean", geom = "crossbar", width = .3, size = 1.5, alpha = 1, show.legend = FALSE) +
    scale_color_manual(limits = c("SC"), values = c(SC_color)) +
    scale_y_continuous(limits = c(0, 105), breaks = seq(0, 100, by = 20)) +
    scale_x_discrete(limits = c("horizontal_accuracy_fixation", "vertical_accuracy_fixation"), labels = c("horizontal_accuracy_fixation" = "Horizontal", "vertical_accuracy_fixation" = "Vertical")) +
    ggtitle("fixation_visual_horizontal_vertical") +
    theme_classic() +
    labs(x="", y="Accuracy (%)") +
    theme(text=element_text(size=12), axis.line = element_line(linewidth = 1.5), axis.text.x = element_text(size=30, colour="black", angle = 0, vjust = 0.5, hjust = 0.5), axis.text.y = element_text(size=30, colour='black'), legend.title = element_blank())  

ggsave(paste(figures_path, paste(plot_name, '.svg', sep = ''), sep = '/'), device = "svg", units = "in", width = 4.3, height = 5.5, dpi = 300)

# Statistical test: Paired Wilcoxon test comparing horizontal vs vertical fixation accuracy
wilcox.test(data_to_plot$mean_subj[data_to_plot$measure == "horizontal_accuracy_fixation"], data_to_plot$mean_subj[data_to_plot$measure == "vertical_accuracy_fixation"], paired = TRUE)