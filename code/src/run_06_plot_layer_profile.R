library(ggplot2)
library(dplyr)
library(svglite)


# derivatives_dir <- '/mnt/HD_jupiter/marcobarilari/datalad/analysis_high-res_BLAM_NIH_vaso_sandbox/outputs/derivatives_test'

# desc <- "smth0withinLayers"

# roiID <- 'manualDraw3DrightMTP'

# label <- 'audBoldSelectivitywithinVisualLocRoi'

# group <- 'SC'

# filename <- paste('layer_profile_desc-', desc, "_label-", label, '_roi-', roiID, '.csv', sep ='')

nb_layers <- 3



filename <- paste("/Volumes/PAUL/datalad/analysis_high-res_BLAM_NIH_vaso_sandbox/outputs/derivatives/lfmri-stats-layers/sub-ALL_desc-averageRun_roi-", nb_layers, "layersEquicount.csv", sep = "")

plot_path <- "/Volumes/PAUL/datalad/analysis_high-res_BLAM_NIH_vaso_sandbox/outputs/derivatives/lfmri-stats-layers/figures"

# layer_profile <- read.csv(paste(derivatives_dir, filename, sep = '/'))

layer_profile <- read.csv(filename)

# layer_profile_sub_summmary <- layer_profile %>% 
#   group_by(roi, subID, modality) %>% 
#   summarise(mean = mean(mean), sd = sd(mean), n = n())


# layer_profile <- subset(layer_profile, 
#                         subID != 'SC10')

# no need to change below

# Create a summary table
# summary_table <- layer_profile %>%
#   group_by(subID, group,roi, roi_smth, roi_peakThr) %>%
#   summarise(
#     n = n(),  # Count the number of rows
#     mean_value = mean(mean, na.rm = TRUE),  # Calculate the mean of the 'mean' column
#     nb_voxels_mean_value = sd(nb_voxels, na.rm = TRUE)  # Calculate the standard deviation of the 'mean' column
#   )

# Print the summary table
# print(summary_table, n = 1000)

smth <- 4

# 'spmT_0001' - static
# 'spmT_0002' - hor
# 'spmT_0003' - vert
# 'spmT_0004' - motion
# 'spmT_0006' - mot > static


iRresult <- 'spmT0006'    

group_variable <- "EB"

roiID <- 'rightAudMTP'

modality_variable = 'auditory'

PLOT_GROUP_MEAN <- 1
PLOT_SINGE_SUBJECTS <- 0

# PLOT GROUP MEAN

if (PLOT_GROUP_MEAN == 1) {

plot_height <- 4.54 # 4.54 for no single subjects, 5.03 for single subjects

## VASO

contrast_variable <- 'nulled'

plot_name_date <- paste('mean_', group_variable, '_', nb_layers, 'layers_', contrast_variable, '_', roiID, '_', iRresult, '_roiSmth-', smth, '_', format(Sys.time(), "%Y%m%d%H%M"), sep = '')
plot_name <- paste('mean_', group_variable, '_', nb_layers, 'layers_', contrast_variable, '_', roiID, '_', iRresult, '_roiSmth-', smth, sep = '')

# remove 2 outliers from the layer profile data frame
layer_profile <- subset(layer_profile, subID != 'SC12' & subID != 'EB07')

# Filter by twp condition within contrast 
mean <- subset(layer_profile, 
               results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID)

# row bind the results 'spmT_0001' to the mean table
mean_spmT0001 <- subset(layer_profile, 
                        results == 'spmT0001' & contrast == contrast_variable & group == group_variable & roi == roiID)

mean <- rbind(mean, mean_spmT0001)

mean <- mean %>%
  group_by(results, layerDepth, modality) %>%
  summarise(groupMean = mean(mean, na.rm=TRUE))
# subset(layer_profile, results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID)


ggplot() + 
  geom_hline(yintercept = 0, 
            linetype = "dashed", 
            color = "black",
            alpha = 0.3,
    size = 1.5) +
  # geom_smooth(data = subset(layer_profile, # STATIC
  #                           results == 'spmT0001' & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
  #             aes(x = layerDepth,
  #                 y = mean,
  #                 color = modality,
  #                 group = interaction(modality)),
  #             linetype = 0,
  #             show.legend = F,
  #             alpha = .3) +
  # geom_line(data = subset(mean,
  #                         modality == modality_variable & results == 'spmT0001'),
  #           aes(x = layerDepth,
  #               y = groupMean,
  #               color = modality),
  #           linetype = 2,
  #           linewidth = 2,
  #           alpha = 0.8,
  #           show.legend = F) +
geom_smooth(data = subset(layer_profile, # MOTION / MOTION > STATIC
                        results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
            aes(x = layerDepth,
                y = mean,
                color = modality,
                group = interaction(modality)),
            linetype = 0,
            show.legend = F,
            alpha = .3) +
#  geom_line(data = subset(layer_profile, # single subjects lines
#                           results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
#             aes(x = layerDepth,
#                 y = mean,
#                 color = modality,
#                 group = interaction(modality, subID)),
#             linewidth = 0.4,
#             show.legend = F,
#             alpha = 0.4) +
# geom_point(data = subset(layer_profile, # single subjects points
#                           results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
#             aes(x = layerDepth,
#                 y = mean,
#                 color = modality),
#             size = 4,
#             shape = 16,
#             alpha = 0.3,
#             show.legend = F) +
geom_line(data = subset(mean,
                        modality == modality_variable & results == iRresult), 
          aes(x = layerDepth,
              y = groupMean,
              color = modality),
          linetype = 1,
          linewidth = 2,
          alpha = 0.8,
          show.legend = F) +
  scale_x_continuous(limits = c(1 - 0.1, nb_layers + 0.1), 
                    breaks = c(1:nb_layers),
                    labels = c(nb_layers:1)) +
  {if (modality_variable == "visual") scale_color_manual(values=c("red")) else scale_color_manual(values=c("blue"))} +
#   scale_y_continuous(breaks=seq(-0.3, 0.5, 0.5), limits=c(-1, 2.1)) +
  coord_cartesian(ylim = c(-0.5, .76)) +
    # scale_y_continuous(breaks=seq(-0.45, 1, 0.2), limits=c(-1, 2.1)) +
#   coord_cartesian(ylim = c(-0.5, 2.3)) +
  theme_classic() +
  labs(x="Layer depth (WM to CSF)", y="t Value") +
  ggtitle(paste(group_variable, contrast_variable, iRresult, roiID, sep = ' ')) +
  theme(
        text=element_text(size=12), 
        axis.line = element_line(linewidth = 1.5), 
        axis.text.x = element_text(size=18,
        colour="black",
        angle = 0,
        vjust = 0.5, 
        hjust = 0.5), 
        axis.text.y = element_text(size=30, colour='black'), 
        legend.title = element_blank())

ggsave(paste(plot_path, paste(plot_name, '.svg', sep = ''), sep = '/'),
       device = "svg",
       units = "in",
       width = 4.54,
       height = plot_height,
       dpi = 300)

ggsave(paste(plot_path, paste(plot_name_date, '.svg', sep = ''), sep = '/'),
       device = "svg",
       units = "in",
       width = 4.54,
       height = plot_height,
       dpi = 300)

# ggsave(paste(plot_path, paste(plot_name_date, '.png', sep = ''), sep = '/'), 
#        device="png", 
#        units="in", 
#        width=4.54, 
#        height=plot_height, 
#        dpi=300)   

# ggsave(paste(plot_path, paste(plot_name, '.png', sep = ''), sep = '/'), 
#        device="png", 
#        units="in", 
#        width=4.54, 
#        height=plot_height, 
#        dpi=300)   

## BOLD

contrast_variable <-  "notnulled"

plot_name_date <- paste('mean_', group_variable, '_', nb_layers, 'layers_', contrast_variable, '_', roiID, '_', iRresult, '_roiSmth-', smth, '_', format(Sys.time(), "%Y%m%d%H%M"), sep = '')
plot_name <- paste('mean_', group_variable, '_', nb_layers, 'layers_', contrast_variable, '_', roiID, '_', iRresult, '_roiSmth-', smth, sep = '')


mean <- subset(layer_profile, 
               results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID)

# row bind the results 'spmT_0001' to the mean table
mean_spmT0001 <- subset(layer_profile, 
                        results == 'spmT0001' & contrast == contrast_variable & group == group_variable & roi == roiID)

mean <- rbind(mean, mean_spmT0001)

mean <- mean %>%
  group_by(results, layerDepth, modality) %>%
  summarise(groupMean = mean(mean, na.rm=TRUE))

ggplot() +
  geom_hline(yintercept = 0,
             linetype = "dashed",
             color = "black",
             alpha = 0.3,
             size = 1.5) +
  # geom_smooth(data = subset(layer_profile, # STATIC
  #                           results == 'spmT0001' & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
  #             aes(x = layerDepth,
  #                 y = mean,
  #                 color = modality,
  #                 group = interaction(modality)),
  #             linetype = 0,
  #             show.legend = F,
  #             alpha = .3) +
  # geom_line(data = subset(mean,
  #                         modality == modality_variable & results == 'spmT0001'),
  #           aes(x = layerDepth,
  #               y = groupMean,
  #               color = modality),
  #           linetype = 2,
  #           linewidth = 2,
  #           alpha = 0.8,
  #           show.legend = F) +
geom_smooth(data = subset(layer_profile, # MOTION / MOTION > STATIC
                        results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
            aes(x = layerDepth,
                y = mean,
                color = modality,
                group = interaction(modality)),
            linetype = 0,
            show.legend = F,
            alpha = .3) +
#  geom_line(data = subset(layer_profile, # single subjects lines
#                           results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
#             aes(x = layerDepth,
#                 y = mean,
#                 color = modality,
#                 group = interaction(modality, subID)),
#             linewidth = 0.4,
#             show.legend = F,
#             alpha = 0.4) +
# geom_point(data = subset(layer_profile, # single subjects points
#                           results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
#             aes(x = layerDepth,
#                 y = mean,
#                 color = modality),
#             size = 4,
#             shape = 16,
#             alpha = 0.3,
#             show.legend = F) +
geom_line(data = subset(mean,
                        modality == modality_variable & results == iRresult), 
          aes(x = layerDepth,
              y = groupMean,
              color = modality),
          linetype = 1,
          linewidth = 2,
          alpha = 0.8,
          show.legend = F) +
  scale_x_continuous(limits = c(1 - 0.01, nb_layers + 0.01), 
                     breaks = c(1:nb_layers),
                     labels = c(nb_layers:1)) +
  {if (modality_variable == "visual") scale_color_manual(values=c("red")) else scale_color_manual(values=c("blue"))} +
#   scale_y_continuous(breaks=seq(-3.5, 8.5, 1), limits=c(-1.7, 4.5)) +
  coord_cartesian(ylim = c(-1.7, 4.5)) +
#   coord_cartesian(ylim = c(-1.7, 5.5)) +
  theme_classic() +
  labs(x="Layer depth (WM to CSF)", y="t Value") +
  ggtitle(paste(group_variable, contrast_variable, iRresult, roiID, sep = ' ')) +
  theme(
    text=element_text(size=12), 
    axis.line = element_line(linewidth = 1.5), 
    axis.text.x = element_text(size=18,
                               colour="black",
                               angle = 0,
                               vjust = 0.5, 
                               hjust = 0.5), 
    axis.text.y = element_text(size=30, colour='black'), 
    legend.title = element_blank())


ggsave(paste(plot_path, paste(plot_name_date, '.svg', sep = ''), sep = '/'), 
       device="svg", 
       units="in", 
       width=4.19, 
       height=plot_height, 
       dpi=300)   

ggsave(paste(plot_path, paste(plot_name, '.svg', sep = ''), sep = '/'), 
       device="svg", 
       units="in", 
       width=4.19, 
       height=plot_height, 
       dpi=300)   

# ggsave(paste(plot_path, paste(plot_name_date, '.png', sep = ''), sep = '/'), 
#        device="png", 
#        units="in", 
#        width=4.19, 
#        height=plot_height, 
#        dpi=300)   

# ggsave(paste(plot_path, paste(plot_name, '.png', sep = ''), sep = '/'), 
#        device="png", 
#        units="in", 
#        width=4.19, 
#        height=plot_height, 
#        dpi=300)   


}





# PLOT SINGLE SUBJECTS + GROUP MEAN

if (PLOT_SINGE_SUBJECTS == 1) {

plot_height <- 4.54 # 4.54 for no single subjects, 5.03 for single subjects

## VASO

contrast_variable <- 'nulled'

plot_name_date <- paste('mean_single_subjects_', group_variable, '_', nb_layers, 'layers_', contrast_variable, '_', roiID, '_', iRresult, '_roiSmth-', smth, '_', format(Sys.time(), "%Y%m%d%H%M"), sep = '')
plot_name <- paste('mean_single_subjects_', group_variable, '_', nb_layers, 'layers_', contrast_variable, '_', roiID, '_', iRresult, '_roiSmth-', smth, sep = '')

# remove 2 outliers from the layer profile data frame
layer_profile <- subset(layer_profile, subID != 'SC12' & subID != 'EB07')

# Filter by twp condition within contrast 
mean <- subset(layer_profile, 
               results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID)

# row bind the results 'spmT_0001' to the mean table
mean_spmT0001 <- subset(layer_profile, 
                        results == 'spmT0001' & contrast == contrast_variable & group == group_variable & roi == roiID)

mean <- rbind(mean, mean_spmT0001)

mean <- mean %>%
  group_by(results, layerDepth, modality) %>%
  summarise(groupMean = mean(mean, na.rm=TRUE))
# subset(layer_profile, results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID)

ggplot() + 
  geom_hline(yintercept = 0, 
            linetype = "dashed", 
            color = "black",
            alpha = 0.3,
    size = 1.5) +
#   geom_smooth(data = subset(layer_profile, # STATIC
#                             results == 'spmT0001' & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
#               aes(x = layerDepth,
#                   y = mean,
#                   color = modality,
#                   group = interaction(modality)),
#               linetype = 0,
#               show.legend = F,
#               alpha = .3) +
#   geom_line(data = subset(mean,
#                           modality == modality_variable & results == 'spmT0001'),
#             aes(x = layerDepth,
#                 y = groupMean,
#                 color = modality),
#             linetype = 2,
#             linewidth = 2,
#             alpha = 0.8,
#             show.legend = F) +
geom_smooth(data = subset(layer_profile, # MOTION / MOTION > STATIC
                        results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
            aes(x = layerDepth,
                y = mean,
                color = modality,
                group = interaction(modality)),
            linetype = 0,
            show.legend = F,
            alpha = .3) +
 geom_line(data = subset(layer_profile, # single subjects lines
                          results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
            aes(x = layerDepth,
                y = mean,
                color = modality,
                group = interaction(modality, subID)),
            linewidth = 0.4,
            show.legend = F,
            alpha = 0.4) +
geom_point(data = subset(layer_profile, # single subjects points
                          results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
            aes(x = layerDepth,
                y = mean,
                color = modality),
            size = 4,
            shape = 16,
            alpha = 0.3,
            show.legend = F) +
geom_line(data = subset(mean,
                        modality == modality_variable & results == iRresult), 
          aes(x = layerDepth,
              y = groupMean,
              color = modality),
          linetype = 1,
          linewidth = 2,
          alpha = 0.8,
          show.legend = F) +
  scale_x_continuous(limits = c(1 - 0.1, nb_layers + 0.1), 
                    breaks = c(1:nb_layers),
                    labels = c(nb_layers:1)) +
  {if (modality_variable == "visual") scale_color_manual(values=c("red")) else scale_color_manual(values=c("blue"))} +
#   scale_y_continuous(breaks=seq(-0.45, 1, 0.2), limits=c(-1, 2.1)) +
#   coord_cartesian(ylim = c(-0.5, .76)) +
  coord_cartesian(ylim = c(-0.5, 2.3)) +
  theme_classic() +
  labs(x="Layer depth (WM to CSF)", y="t Value") +
  ggtitle(paste(group_variable, contrast_variable, iRresult, roiID, sep = ' ')) +
  theme(
        text=element_text(size=12), 
        axis.line = element_line(linewidth = 1.5), 
        axis.text.x = element_text(size=18,
        colour="black",
        angle = 0,
        vjust = 0.5, 
        hjust = 0.5), 
        axis.text.y = element_text(size=30, colour='black'), 
        legend.title = element_blank())

ggsave(paste(plot_path, paste(plot_name, '.svg', sep = ''), sep = '/'),
       device = "svg",
       units = "in",
       width = 4.54,
       height = plot_height,
       dpi = 300)

ggsave(paste(plot_path, paste(plot_name_date, '.svg', sep = ''), sep = '/'),
       device = "svg",
       units = "in",
       width = 4.54,
       height = plot_height,
       dpi = 300)

# ggsave(paste(plot_path, paste(plot_name_date, '.png', sep = ''), sep = '/'), 
#        device="png", 
#        units="in", 
#        width=4.54, 
#        height=plot_height, 
#        dpi=300)   

# ggsave(paste(plot_path, paste(plot_name, '.png', sep = ''), sep = '/'), 
#        device="png", 
#        units="in", 
#        width=4.54, 
#        height=plot_height, 
#        dpi=300)   

## BOLD

contrast_variable <-  "notnulled"

plot_name_date <- paste('mean_single_subjects_', group_variable, '_', nb_layers, 'layers_', contrast_variable, '_', roiID, '_', iRresult, '_roiSmth-', smth, '_', format(Sys.time(), "%Y%m%d%H%M"), sep = '')
plot_name <- paste('mean_single_subjects_', group_variable, '_', nb_layers, 'layers_', contrast_variable, '_', roiID, '_', iRresult, '_roiSmth-', smth, sep = '')


mean <- subset(layer_profile, 
               results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID)

# row bind the results 'spmT_0001' to the mean table
mean_spmT0001 <- subset(layer_profile, 
                        results == 'spmT0001' & contrast == contrast_variable & group == group_variable & roi == roiID)

mean <- rbind(mean, mean_spmT0001)

mean <- mean %>%
  group_by(results, layerDepth, modality) %>%
  summarise(groupMean = mean(mean, na.rm=TRUE))

ggplot() +
  geom_hline(yintercept = 0,
             linetype = "dashed",
             color = "black",
             alpha = 0.3,
             size = 1.5) +
#   geom_smooth(data = subset(layer_profile, # STATIC
#                             results == 'spmT0001' & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
#               aes(x = layerDepth,
#                   y = mean,
#                   color = modality,
#                   group = interaction(modality)),
#               linetype = 0,
#               show.legend = F,
#               alpha = .3) +
#   geom_line(data = subset(mean,
#                           modality == modality_variable & results == 'spmT0001'),
#             aes(x = layerDepth,
#                 y = groupMean,
#                 color = modality),
#             linetype = 2,
#             linewidth = 2,
#             alpha = 0.8,
#             show.legend = F) +
geom_smooth(data = subset(layer_profile, # MOTION / MOTION > STATIC
                        results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
            aes(x = layerDepth,
                y = mean,
                color = modality,
                group = interaction(modality)),
            linetype = 0,
            show.legend = F,
            alpha = .3) +
 geom_line(data = subset(layer_profile, # single subjects lines
                          results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
            aes(x = layerDepth,
                y = mean,
                color = modality,
                group = interaction(modality, subID)),
            linewidth = 0.4,
            show.legend = F,
            alpha = 0.4) +
geom_point(data = subset(layer_profile, # single subjects points
                          results == iRresult & contrast == contrast_variable & group == group_variable & roi == roiID & modality == modality_variable),
            aes(x = layerDepth,
                y = mean,
                color = modality),
            size = 4,
            shape = 16,
            alpha = 0.3,
            show.legend = F) +
geom_line(data = subset(mean,
                        modality == modality_variable & results == iRresult), 
          aes(x = layerDepth,
              y = groupMean,
              color = modality),
          linetype = 1,
          linewidth = 2,
          alpha = 0.8,
          show.legend = F) +
  scale_x_continuous(limits = c(1 - 0.01, nb_layers + 0.01), 
                     breaks = c(1:nb_layers),
                     labels = c(nb_layers:1)) +
  {if (modality_variable == "visual") scale_color_manual(values=c("red")) else scale_color_manual(values=c("blue"))} +
#   scale_y_continuous(breaks=seq(-3.5, 8.5, 1), limits=c(-1.7, 4.5)) +
#   coord_cartesian(ylim = c(-1.7, 4.5)) +
  coord_cartesian(ylim = c(-1.7, 5.5)) +
  theme_classic() +
  labs(x="Layer depth (WM to CSF)", y="t Value") +
  ggtitle(paste(group_variable, contrast_variable, iRresult, roiID, sep = ' ')) +
  theme(
    text=element_text(size=12), 
    axis.line = element_line(linewidth = 1.5), 
    axis.text.x = element_text(size=18,
                               colour="black",
                               angle = 0,
                               vjust = 0.5, 
                               hjust = 0.5), 
    axis.text.y = element_text(size=30, colour='black'), 
    legend.title = element_blank())


ggsave(paste(plot_path, paste(plot_name_date, '.svg', sep = ''), sep = '/'), 
       device="svg", 
       units="in", 
       width=4.19, 
       height=plot_height, 
       dpi=300)   

ggsave(paste(plot_path, paste(plot_name, '.svg', sep = ''), sep = '/'), 
       device="svg", 
       units="in", 
       width=4.19, 
       height=plot_height, 
       dpi=300)   

# ggsave(paste(plot_path, paste(plot_name_date, '.png', sep = ''), sep = '/'), 
#        device="png", 
#        units="in", 
#        width=4.19, 
#        height=plot_height, 
#        dpi=300)   

# ggsave(paste(plot_path, paste(plot_name, '.png', sep = ''), sep = '/'), 
#        device="png", 
#        units="in", 
#        width=4.19, 
#        height=plot_height, 
#        dpi=300)   

}




