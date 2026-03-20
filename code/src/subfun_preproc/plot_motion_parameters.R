# R script to plot motion parameters from nulled and notnulled runs
# This script reads motion parameter files, processes them, and generates plots for translation and rotation parameters

library('tidyverse')
library('gridExtra')

arguments <- commandArgs(trailingOnly=TRUE)

preproc_dir <- arguments[1]
# preproc_dir <- '/Volumes/PAUL/datalad/analysis_high-res_BLAM_NIH_vaso_sandbox/outputs/derivatives_ghrelease/lfmri-preproc_task-bimodalMotionVis/sub-SC07/ses-02/func'

nordic <- arguments[2]
# nordic <- 1

# set the plots dir
plot_dir <- file.path(normalizePath(file.path(preproc_dir, "..", "..")), "figures")
if (!dir.exists(plot_dir)) {
    dir.create(plot_dir, recursive = TRUE)
}

pattern_nulled <- c("acq-nulled", "timeseries.tsv")
pattern_notnulled <- c("acq-notnulled", "timeseries.tsv")

nulled_motion_parameters <- list.files(path = preproc_dir, pattern = paste0(pattern_nulled, collapse = ".+"))
notnulled_motion_parameters <- list.files(path = preproc_dir, pattern = paste0(pattern_notnulled, collapse = ".+"))

if (as.numeric(nordic) == 1) {
    nulled_motion_parameters <- nulled_motion_parameters[grepl("nordicDenoised", nulled_motion_parameters)]
    notnulled_motion_parameters <- notnulled_motion_parameters[grepl("nordicDenoised", notnulled_motion_parameters)]
} else {
    nulled_motion_parameters <- nulled_motion_parameters[!grepl("nordicDenoised", nulled_motion_parameters)]
    notnulled_motion_parameters <- notnulled_motion_parameters[!grepl("nordicDenoised", notnulled_motion_parameters)]
}

session_nulled_motion_regressor <- data.frame()

session_notnulled_motion_regressor <- data.frame()

for (iRun in 1:length(nulled_motion_parameters)) {

    # Get the subject and session from the file names
    subjID <- str_extract(nulled_motion_parameters[iRun], "sub-[^_]+")
    subjID <- str_remove(subjID, "sub-")
    sesID <- str_extract(nulled_motion_parameters[iRun], "ses-[^_]+")
    sesID <- str_remove(sesID, "ses-")
    runID <- str_extract(nulled_motion_parameters[iRun], "run-[^_]+")
    runID <- str_remove(runID, "run-")
    taskID <- str_extract(nulled_motion_parameters[iRun], "task-[^_]+")
    taskID <- str_remove(taskID, "task-")

    outputName <-  paste('sub-', subjID, '_ses-', sesID, '_task-', taskID, '_run-', runID, '_realign.png', sep = '')

    if (as.numeric(nordic) == 1) {
        outputName <- paste('sub-', subjID, '_ses-', sesID, '_task-', taskID, '_run-', runID, '_label-nordicDenoised_realign.png', sep = '')
    }

    nulled_file <- nulled_motion_parameters[iRun]
  
    notnulled_file <- notnulled_motion_parameters[iRun]
  
    # read the table (make sure that first row is header)
    # and that the columns are named as x, y, z, pitch, roll, yaw

    nulled_motion <- read.table(file = paste(preproc_dir, nulled_file, sep = '/'), 
                            header = T)
  
    notnulled_motion <- read.table(file = paste(preproc_dir, notnulled_file, sep = '/'), 
                            header = T)
  
    nulled <- nulled_motion %>% 
        set_names(c("x", "y", "z", "pitch", "roll", "yaw")) %>% 
        add_column(volume = 1:nrow(nulled_motion), sequence = "nulled", runNb = iRun) %>% 
        relocate("sequence", "volume","x", "y", "z", "pitch", "roll", "yaw")  %>% 
        pivot_longer(cols = c("x", "y", "z", "pitch", "roll", "yaw"),
                    names_to = "motion_series", 
                    values_to = "motion_param")


  
    notnulled <- notnulled_motion %>% 
        set_names(c("x", "y", "z", "pitch", "roll", "yaw")) %>% 
        add_column(volume = 1:nrow(notnulled_motion), sequence = "notnulled", runNb = iRun) %>% 
        relocate("sequence", "volume","x", "y", "z", "pitch", "roll", "yaw")  %>% 
        pivot_longer(cols = c("x", "y", "z", "pitch", "roll", "yaw"),
                    names_to = "motion_series", 
                    values_to = "motion_param")

    # motion_regressor$runNB <- iRun

    motion_regressor <- bind_rows(nulled, notnulled)

    session_nulled_motion_regressor <- bind_rows(session_nulled_motion_regressor, nulled)
  
    session_notnulled_motion_regressor <- bind_rows(session_notnulled_motion_regressor, notnulled)
  
    # Translation
    plot_xyz <- ggplot(data = subset(motion_regressor, motion_series == c("x", "y", "z")), 
                        aes(x = volume, 
                            y = motion_param,
                            colour = motion_series,
                            linetype = sequence)) +
        geom_hline(yintercept=0, 
                linetype="dashed",
                color = "lightgrey") +
        geom_hline(yintercept=.75,
                color = "red") +
        geom_hline(yintercept=-.75,
                color = "red") +
        geom_line() +
        theme_classic() +
        theme(legend.text = element_text(size = 6),      # Add theme() separately
              legend.title = element_text(size = 7),     # Add theme() separately
              legend.key.size = unit(0.2, "cm"),
              plot.title = element_text(size = 8)) +      # Add legend key size
        ggtitle(paste("Translation Motion Parameters for", subjID, "Session", sesID, "Task", taskID, "Run", runID)) +
        scale_y_continuous(limits = c(min(subset(motion_regressor, motion_series == c("x", "y", "z"))[, "motion_param"]) - .05,
                                    max(subset(motion_regressor, motion_series == c("x", "y", "z"))[, "motion_param"]) + .05),
                        breaks = c(round(seq(from = min(subset(motion_regressor, motion_series == c("x", "y", "z"))[, "motion_param"]) - .05, 
                                                to = max(subset(motion_regressor, motion_series == c("x", "y", "z"))[, "motion_param"]) + .05, 
                                                by = 0.25), digits = 2))) +
        scale_x_continuous( limits = c(1, (nrow(motion_regressor)/(2*6)) + 2),
                            breaks = c(seq(from = 0, 
                                        to = (nrow(motion_regressor)/(2*6)) + 2, 
                                        by = 25))) +
        ylab("Translation (mm)")
  
    # Rotation
    plot_pry <- ggplot(data = subset(motion_regressor, motion_series == c("pitch", "roll", "yaw")), 
                        aes(x = volume, 
                            y = motion_param,
                            colour = motion_series,
                            linetype = sequence)) +
        geom_hline(yintercept=0, 
                linetype="dashed",
                color = "lightgrey") +
        geom_line() +
        theme_classic() + 
        theme(legend.text = element_text(size = 6),      # Add theme() separately
              legend.title = element_text(size = 7),     # Add theme() separately
              legend.key.size = unit(0.2, "cm")) +      # Add legend key size
        scale_y_continuous(limits = c(min(subset(motion_regressor, motion_series == c("pitch", "roll", "yaw"))[, "motion_param"]) - .001,
                                    max(subset(motion_regressor, motion_series == c("pitch", "roll", "yaw"))[, "motion_param"]) + .001),
                        breaks = c(round(seq(from = min(subset(motion_regressor, motion_series == c("pitch", "roll", "yaw"))[, "motion_param"]) - .01, 
                                                to = max(subset(motion_regressor, motion_series == c("pitch", "roll", "yaw"))[, "motion_param"]) + .01, 
                                                by = 0.05), digits = 2))) +
        scale_x_continuous( limits = c(1, (nrow(motion_regressor)/(2*6)) + 2),
                            breaks = c(seq(from = 0, 
                                        to = (nrow(motion_regressor)/(2*6)) + 2, 
                                        by = 25))) +
        ylab("Rotation (radians)")
  
    plot_list <- list()
  
    # plot 1
    plot_list[[1]] <- plot_xyz
  
    # plot 2
    plot_list[[2]] <- plot_pry
  
    # put them together
    plot_2_save <- do.call(grid.arrange, c(plot_list, nrow=2))
  
  # save it
  ggsave(outputName,
         plot_2_save,
         device="png",
         path=plot_dir,
         units="cm",
         width=15,
         height=10,
         dpi=300)
  
}

session_nulled_motion_regressor$volume_session <- rep(1:(nrow(session_nulled_motion_regressor)/6), 
                                                    each=6)

session_notnulled_motion_regressor$volume_session <- rep(1:(nrow(session_notnulled_motion_regressor)/6), 
                                                    each=6)

session_motion_regressor <-  bind_rows(session_nulled_motion_regressor, session_notnulled_motion_regressor)

# Translation
# Find the volume_session indices where runNb increases
run_change_points <- session_motion_regressor %>%
    group_by(runNb) %>%
    summarise(first_vol = min(volume_session)) %>%
    arrange(first_vol) %>%
    pull(first_vol)

# Remove the first run (no line at start)
run_change_points <- run_change_points[-1]

plot_xyz <- ggplot(data = subset(session_motion_regressor, motion_series == c("x", "y", "z")), 
                                     aes(x = volume_session, 
                                             y = motion_param,
                                             colour = motion_series,
                                             linetype = sequence)) +
    geom_hline(yintercept=0, 
                         linetype="dashed",
                         color = "lightgrey") +
    geom_hline(yintercept=.75,
                         color = "red") +
    geom_hline(yintercept=-.75,
                         color = "red") +
    # Add vertical lines at run change points
    geom_vline(xintercept = run_change_points, color = "grey40", linetype = "solid") +
    geom_line(size = .3) +
    theme_classic() +
    scale_y_continuous(limits = c(min(subset(session_motion_regressor, motion_series == c("x", "y", "z"))[, "motion_param"]) - .05,
                                                                max(subset(session_motion_regressor, motion_series == c("x", "y", "z"))[, "motion_param"]) + .05),
                                         breaks = c(round(seq(from = min(subset(session_motion_regressor, motion_series == c("x", "y", "z"))[, "motion_param"]) - .05, 
                                                                                    to = max(subset(session_motion_regressor, motion_series == c("x", "y", "z"))[, "motion_param"]) + .05, 
                                                                                    by = 0.25), digits = 2))) +
    scale_x_continuous( limits = c(1, (nrow(session_motion_regressor)/(2*6)) + 2),
                                            breaks = c(seq(from = 0, 
                                                                         to = (nrow(session_motion_regressor)/(2*6)) + 2, 
                                                                         by = 70))) +
    ylab("Translation (mm)") +
    ggtitle(paste("Translation Motion Parameters for", subjID, "Session", sesID, "Task", taskID, "Run ALL")) +
    theme(legend.text = element_text(size = 6),      # Add theme() separately
          legend.title = element_text(size = 7),     # Add theme() separately
          legend.key.size = unit(0.2, "cm"),
          plot.title = element_text(size = 8))      # Add legend key size

# Rotation
plot_pry <- ggplot(data = subset(session_motion_regressor, motion_series == c("pitch", "roll", "yaw")), 
                   aes(x = volume_session, 
                       y = motion_param,
                       colour = motion_series,
                       linetype = sequence)) +
  geom_hline(yintercept=0, 
             linetype="dashed",
             color = "lightgrey") +
  # Add vertical lines at run change points
  geom_vline(xintercept = run_change_points, color = "grey40", linetype = "solid") +
  geom_line(size = .3) +
  theme_classic() +
    theme(legend.text = element_text(size = 6),      # Add theme() separately
            legend.title = element_text(size = 7),     # Add theme() separately
            legend.key.size = unit(0.2, "cm")) +      # Add legend key size
  scale_y_continuous(limits = c(min(subset(session_motion_regressor, motion_series == c("pitch", "roll", "yaw"))[, "motion_param"]) - .001,
                                max(subset(session_motion_regressor, motion_series == c("pitch", "roll", "yaw"))[, "motion_param"]) + .001),
                     breaks = c(round(seq(from = min(subset(session_motion_regressor, motion_series == c("pitch", "roll", "yaw"))[, "motion_param"]) - .01, 
                                          to = max(subset(session_motion_regressor, motion_series == c("pitch", "roll", "yaw"))[, "motion_param"]) + .01, 
                                          by = 0.05), digits = 2))) +
  scale_x_continuous( limits = c(1, (nrow(session_motion_regressor)/(2*6)) + 2),
                      breaks = c(seq(from = 0, 
                                     to = (nrow(session_motion_regressor)/(2*6)) + 2, 
                                     by = 70))) +
  ylab("Rotation (radians)")

plot_list <- list()

# plot 1
plot_list[[1]] <- plot_xyz

# plot 2
plot_list[[2]] <- plot_pry

# put them together
plot_2_save <- do.call(grid.arrange, c(plot_list, nrow=2))

outputName <-  paste('sub-', subjID, '_ses-', sesID, '_task-', taskID, '_run-ALL', '_realign.png', sep = '')

if (as.numeric(nordic) == 1) {
    outputName <- paste('sub-', subjID, '_ses-', sesID, '_task-', taskID, '_run-ALL', '_label-nordicDenoised_realign.png', sep = '')
}

# save it
ggsave(outputName,
       plot_2_save,
       device="png",
       path=plot_dir,
       units="cm",
       width=15,
       height=10,
       dpi=300)

