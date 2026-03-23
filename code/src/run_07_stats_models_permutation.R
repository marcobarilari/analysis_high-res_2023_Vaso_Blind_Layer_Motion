# SCRIPT TO TEST THE SIGNIFICANCE OF THE CORRELATION BETWEEN THE LAYER PROFILE OF EACH SUBJECT AND THE LAYER PROFILE 
# OF THE MODEL (FEEDBACK, FEEDFORWARD, SKEWED FEEDFORWARD) USING A PERMUTATION TEST 

# Load necessary libraries
library("ggplot2")
library("dplyr")
library("ggrepel")  
library("svglite")
library("this.path")

# Set paths

# get the script path
script_dir <- dirname(this.path())
# get root dir which is two directories up from the script dir
root_dir <- dirname(dirname(script_dir))

derivatives_dir <- paste(root_dir, "outputs/derivatives/lfmri_stats-layers", sep = "/")

# Set the plot dir and create it if it doesn't exist
plot_dir <- paste(derivatives_dir, "derivatives/figures", sep = "/")

dir.create(plot_dir, 
           showWarnings = FALSE, 
           recursive = TRUE)

### CHOOSE THE CONTRAST, MODALITY, GROUP, ROI TO TEST AND NB OF POERMUTATIONS
# (if more than one, BUT results and results_name, the code will loop through all the combinations)

# table of contrast and corresponding results name in the csv file
# contrast name    | contrast spmT number
# static           | spmT0001
# motion           | spmT0004
# motion_gt_static | spmT0006

results_name <- c("motion_gt_static")

results_nb <- c("spmT0006")

modalities <- c("visual", "auditory")

groups <- c("SC", "EB")

rois <- c("rightVisMTP", "rightAudMTP")

n_permutations <- 100000

# for reproducibility
set.seed(123)  

### READ THE DATA
data <- read.table(paste(derivatives_dir, "derivatives/sub-ALL_desc-averageRun_roi-7layersEquicount_desc-glmResults.tsv", sep = "/"),
                   header = TRUE,
                   sep = "\t")
 
head(data)

### NORMALIZE THE DATA
# We will normalize the data within each subject to be able to compare the layer profiles across subjects and to the model. 
# We will use a min-max normalization to scale

# normalize within subject
data_to_test <- subset(data, 
                        results == results_nb[1] &
                        contrast == "nulled")

data_normalized <- data_to_test %>%
                    group_by(subID, roi, group, modality) %>%
                    mutate(standardized = (mean - mean(mean)) / sd(mean)) %>%
                    mutate(normalized = 2 * ((standardized - min(standardized)) / (max(standardized) - min(standardized))) - 1) %>%
                    ungroup()

### EXCLUSION OF DIVERGENT SUBJECTS
# We will exclude the subjects that have a layer profile that is very different from the others, 
# as they might be outliers and could drive the correlation with the model.
# We will use a simple approach of visual inspection of the layer profiles and exclusion of the subjects 
# that have a layer profile that is very different from the others.
# We will plot the layer profiles of all subjects and visually inspect them to identify the outliers 
# and then exclude them from the analysis if one layer point is outside the 3sd computed without the divergnet subject.

standev <- 3

# Check the Early Blind group

data_normalized_EB <- data_normalized %>% filter(group == "EB", 
                                                  modality == "auditory", 
                                                  roi == "rightAudMTP")

group <- "EB"

divergent_subject <- "EB07"

# filtered dataset removing that subject
data_normalized_EB_filtered <- data_normalized_EB %>%
                                 filter(subID != divergent_subject)

# compute group mean/sd over layerDepth without that subject
mean_layer_EB <- data_normalized_EB_filtered %>%
  group_by(layerDepth) %>%
  summarise(
    groupMeanNorm = mean(normalized, na.rm = TRUE),
    groupSdNorm   = sd(normalized, na.rm = TRUE),
    .groups = "drop"
  )

# Plot to visualize that the divergent subject is outsed the range of the mean ± 3 standard deviations 
# in at least one layer and add the sub id to each point

ggplot(data = mean_layer_EB, 
       aes(x = layerDepth, 
           y = groupMeanNorm)) +
  geom_ribbon(data = mean_layer_EB, # add a ribbon to represent the mean ± 3 standard deviations
              aes(ymin = groupMeanNorm - standev * groupSdNorm,
                  ymax = groupMeanNorm + standev * groupSdNorm),
              alpha = 0.8, fill = "lightgray") +
  geom_line(data = data_normalized_EB_filtered, # add each subject line across the layers
            aes(x = layerDepth, 
                y = normalized,
                group = subID),
                size = 0.4,
                show.legend = F,
                alpha = 0.4,
                color = "blue") +
  geom_line(data = mean_layer_EB,
            aes(x = layerDepth, 
                y = groupMeanNorm),
            size = 2,
            color = "blue") +
  geom_point(data = data_normalized_EB_filtered,
            aes(x = layerDepth, 
                y = normalized),
            color = "blue", 
            size = 4,
            width = 0.2,
            alpha = 0.3, 
            shape = 1,
            stroke = 2,
            fill = "white") +
              # position = position_jitter(width = .1, seed = 123)) +
  geom_point(data = subset(data_normalized_EB, subID == divergent_subject),
            aes(x = layerDepth, y = normalized),
            color = "blue", 
            size = 6,
            width = 0.2,
            alpha = 0.7, 
            shape = 16) +
  geom_line(data = subset(data_normalized_EB, subID == divergent_subject), # add each subject line across the layers
          aes(x = layerDepth, 
              y = normalized,
              group = subID),
              size = 0.8,
              show.legend = F,
              alpha = 0.8,
              color = "blue") +
  scale_x_continuous(limits = c(0, 8), 
                     breaks = c(1:7),
                     labels = 7:1) +
  scale_y_continuous(limits = c(-2.5, 3.5), 
                     breaks = c(-2:3)) +  
                     labs(x="Layer depth (WM to CSF)", y="Normalized values") +
  theme_classic() +
  theme(
    text=element_text(size=18), 
    axis.line = element_line(size = 1.6), 
    axis.text.x = element_text(size=12,
                               colour="black",
                               angle = 0,
                               vjust = 0.5, 
                               hjust = 0.5), 
    axis.text.y = element_text(size=30, colour='black'), 
    legend.title = element_blank())

filename <- paste0("mean_layer_divergent_", group, "_sd_", standev, "_plot.svg")

ggsave(file.path(plot_dir, filename),        
        device = "svg",
        units = "in",
        width = 4.54,
        height = 5.5,
        dpi = 300)

# Check the Sighted Controls group

data_normalized_SC_visual <- data_normalized %>% filter(group == "SC",
                                                  modality == "visual",
                                                  roi == "rightVisMTP")

group <- "SC"

divergent_subject <- "SC12"

# filtered dataset removing that subject
data_normalized_SC_visual_filtered <- data_normalized_SC_visual %>% 
                                filter(subID != divergent_subject)

# compute group mean/sd over layerDepth without that subject
mean_layer_SC <- data_normalized_SC_visual_filtered %>%
  group_by(layerDepth) %>%
  summarise(
    groupMeanNorm = mean(normalized, na.rm = TRUE),
    groupSdNorm   = sd(normalized, na.rm = TRUE),
    .groups = "drop"
  )

# Plot to visualize that the divergent subject is outsed the range of the mean ± 3 standard deviations 
# in at least one layer and add the sub id to each point

ggplot(data = mean_layer_SC, 
       aes(x = layerDepth, 
           y = groupMeanNorm)) +
  geom_ribbon(data = mean_layer_SC, # add a ribbon to represent the mean ± 3 standard deviations
              aes(ymin = groupMeanNorm - standev * groupSdNorm,
                  ymax = groupMeanNorm + standev * groupSdNorm),
              alpha = 0.8, fill = "lightgray") +
  geom_line(data = data_normalized_SC_visual_filtered, # add each subject line across the layers
            aes(x = layerDepth, 
                y = normalized,
                group = subID),
                size = 0.4,
                show.legend = F,
                alpha = 0.4,
                color = "red") +
  geom_line(data = mean_layer_SC,
            aes(x = layerDepth, 
                y = groupMeanNorm),
            size = 2,
            color = "red") +
  geom_point(data = data_normalized_SC_visual_filtered,
            aes(x = layerDepth, 
                y = normalized),
            color = "red", 
            size = 4,
            width = 0.2,
            alpha = 0.3, 
            shape = 1,
            stroke = 2,
            fill = "white") +
              # position = position_jitter(width = .1, seed = 123)) +
  geom_point(data = subset(data_normalized_SC_visual, subID == divergent_subject),
            aes(x = layerDepth, y = normalized),
            color = "red", 
            size = 6,
            width = 0.2,
            alpha = 0.7, 
            shape = 16) +
  geom_line(data = subset(data_normalized_SC_visual, subID == divergent_subject), # add each subject line across the layers
          aes(x = layerDepth, 
              y = normalized,
              group = subID),
              size = 0.8,
              show.legend = F,
              alpha = 0.8,
              color = "red") +
  scale_x_continuous(limits = c(0, 8), 
                     breaks = c(1:7),
                     labels = 7:1) +
  scale_y_continuous(limits = c(-2.5, 3.5), 
                     breaks = c(-2:3)) +  
                     labs(x="Layer depth (WM to CSF)", y="Normalized values") +
  theme_classic() +
  theme(
    text=element_text(size=18), 
    axis.line = element_line(size = 1.6), 
    axis.text.x = element_text(size=12,
                               colour="black",
                               angle = 0,
                               vjust = 0.5, 
                               hjust = 0.5), 
    axis.text.y = element_text(size=30, colour='black'), 
    legend.title = element_blank())

filename <- paste0("mean_layer_divergent_", group, "_sd_", standev, "_plot.svg")

ggsave(file.path(plot_dir, filename),        
        device = "svg",
        units = "in",
        width = 4.54,
        height = 5.5,
        dpi = 300)
 
### SET THE MODELS
# Define a quadratic function, e.g., y = ax^2 + bx + c

# Define the x-values (evenly distributed between -1 and 1) corresponding to the layers
x <- seq(-1, 1, length.out = 7)

# Feedback model
a <- -1
b <- 0
c <- 0

y_feedback <- a * x^2 + b * x + c 

# Normalize y-values within the range [-1, 1]
y_feedback_min <- min(y_feedback)
y_feedback_max <- max(y_feedback)
y_feedback_normalized <- 2 * ((y_feedback - y_feedback_min) / (y_feedback_max - y_feedback_min)) - 1

# Feedforward model
a <- 1
b <- 0
c <- 0

y_feedforward <- a * x^2 + b * x + c 

# Normalize y-values within the range [-1, 1]
y_feedforward_min <- min(y_feedforward)
y_feedforward_max <- max(y_feedforward)
y_feedforward_normalized <- 2 * ((y_feedforward - y_feedforward_min) / (y_feedforward_max - y_feedforward_min)) - 1

# Skewed feedforward model
a <- 1
b <- -.7
c <- 0

y_skewed_feedforward <- a * x^2 + b * x + c 

# Normalize y-values within the range [-1, 1]
y_skewed_feedforward_min <- min(y_skewed_feedforward)
y_skewed_feedforward_max <- max(y_skewed_feedforward)
y_skewed_feedforward_normalized <- 2 * ((y_skewed_feedforward - y_skewed_feedforward_min) / (y_skewed_feedforward_max - y_skewed_feedforward_min)) - 1

# Put the model in a list to loop through them later
model_names <- c('Feedback', 'Feedforward', 'Skewed_Feedforward', "Sighted_Model")

y_normalized <- list()

y_normalized[[1]] <- y_feedback_normalized*-1
y_normalized[[2]] <- y_feedforward_normalized*-1
y_normalized[[3]] <- y_skewed_feedforward_normalized*-1

# compute the mean across subjects of SC group for the visual modality in the rightVisMTP roi 
# for the motion_gt_static contrast

mean <- data_normalized_SC_visual_filtered %>% 
  group_by(layerDepth, modality, roi) %>%
  summarise(groupMeanNorm = mean(normalized, na.rm=TRUE))

y_sighted_model <- mean$groupMeanNorm

# y_sighted_model <- c(-0.8629727, -0.2116308,  0.2079374,  0.4746396,  0.6115623,  0.5442057,  0.2888736)

y_normalized[[4]] <- y_sighted_model

# Plotting the normalized quadratic curvees for each model
for (i in 1:length(y_normalized)){

  print(i)
  y_df <- data.frame(y = y_normalized[[i]])
  ggplot() +
                              geom_line(data=y_df,
                                        aes(x = 1:nrow(y_df),
                                            y = y),
                                        size = 3,
                                        linetype = 'dashed') +
                              scale_x_continuous(limits = c(1, 7), 
                                                 breaks = c(1:7),
                                                 labels = c(7:1)) +
                              scale_y_continuous(limits = c(-1, 1),
                                                 breaks = seq(-1, 1, 0.5)) +
                              labs(x="Layer septh (WM to CSF)", y="normalized values") +
                              ggtitle(paste("Model ", model_names[i])) +
                              theme_classic() +
                              theme(
                                text=element_text(size=18), 
                                axis.line = element_line(size = 1), 
                                axis.text.x = element_text(size=15,
                                                           colour="black",
                                                           angle = 0,
                                                           vjust = 0.5, 
                                                           hjust = 0.5), 
                                axis.text.y = element_text(size=15, colour='black'), 
                                legend.title = element_blank())
    
  ggsave(paste(plot_dir, '/model_', model_names[i], '.png', sep =''), 
         device="png", 
         units="in", 
         width=4.54, 
         height=4.54, 
         dpi=300)

  # ggsave(paste(plot_dir, '/model_', model_names[i], '.svg', sep =''), 
  #        plot = plot_y_normalized[[i]],
  #        device="svg", 
  #        units="in", 
  #        width=5.54, 
  #        height=4.54, 
  #        dpi=300)
    
}

## PERMUTATION TEST
df_correlation <-  data.frame(matrix(vector(),ncol=6))
colnames(df_correlation) <-c("subID", "group", "results", "modality", "roi", "correlation")


# remove EB07 from data
data_normalized <- data_normalized %>% filter(subID != "SC12")
data_normalized <- data_normalized %>% filter(subID != "EB07")

for (iModel in 1:length(y_normalized)) {

  for (iResult in 1:length(results_name)) {
    
    for (iRoi in 1:length(rois)) {
      
      for (iGroup in 1:length(groups)) {

        for (iModality in 1:length(modalities)) {

          model_name <- model_names[iModel]
          
          if ( modalities[iModality] == "visual" & groups[iGroup] == "EB" | rois[iRoi] == "rightVisMTP" & groups[iGroup] == "EB") { 
            
            mean_obs_correlations <- NA
            
            next
            
          }
          
          # Prepare the data for the current combination of model, contrast, roi, group, and modality
          print(paste("model:", model_name, "constrat:", results_name[iResult], "roi:", rois[iRoi], "group:", groups[iGroup], "modality:", modalities[iModality], sep = " "))
          
          data_to_test <- subset(data_normalized, 
                                       results == results_nb[iResult] &
                                       contrast == "nulled" &
                                       roi == rois[iRoi] & 
                                       group == groups[iGroup] &
                                       modality == modalities[iModality])
          
          # Compute the observed correlation for each subject between their normalized layer profile and the model's layer profile
          obs_correlations <- vector()

          for (iSub in unique(data_to_test$subID)) {
                        
            temp <-  subset(data_to_test, subID == iSub)
            
            temp_obs_correlations <- cor(temp$normalized, y_normalized[[iModel]], method = "pearson")
            
            obs_correlations <-  c(obs_correlations, temp_obs_correlations)
          }
          
          mean_obs_correlations <- mean(obs_correlations)
          
          # Create new rows to be added
          new_df <- data.frame(
            subID = unique(data_to_test$subID),
            group = rep(unique(data_to_test$group), length(unique(data_to_test$subID))),
            results = rep(unique(data_to_test$results), length(unique(data_to_test$subID))),
            modality = rep(unique(data_to_test$modality), length(unique(data_to_test$subID))),
            roi = rep(unique(data_to_test$roi), length(unique(data_to_test$subID))),
            correlation = obs_correlations
          )
          
          # Append to existing df_correlation
          df_correlation <- rbind(df_correlation, new_df)
          
          # Permutation test (shuffling layer labels xxxx times)
          perm_correlations <- rep(NA, n_permutations)
          
          for (perm in 1:n_permutations) {
            
            for (iSub in unique(data_to_test$subID)) {
              
              temp <-  subset(data_to_test, subID == iSub)
              
              shuffled_layers <- sample(temp$normalized)  # Randomly shuffle the layer labels
              perm_correlations[perm] <- cor(shuffled_layers, y_normalized[[iModel]], method = "pearson")
            }
          }
          
          p <- mean(perm_correlations >= mean_obs_correlations)
          
          print(p)
          
          # Visualize null distribution for a single subject
          ggplot(data.frame(Value = perm_correlations), aes(x = Value)) +
            geom_histogram(binwidth = 0.05, fill = "steelblue", color = "black", alpha = 0.7) +
            annotate("text", x = Inf, y = Inf, label = paste("r = ", round(mean_obs_correlations, 3), "\n p = ", p, sep =''), color = "red", 
                     hjust = 1.1, vjust = 1.1, size = 5) + 
            geom_vline(xintercept = mean_obs_correlations, color = "red", linetype = "dashed", linewidth = 1.2) +
          scale_x_continuous(limits = c(-1.1, 1.1),
                             breaks = seq(-1, 1, 0.2)) +
          labs(x="", y="") +
          theme_classic() +
            theme(
              text=element_text(size=18), 
              axis.line = element_line(size = 1), 
              axis.text.x = element_text(size=15,
                                         colour="black",
                                         angle = 0,
                                         vjust = 0.5, 
                                         hjust = 0.5), 
              axis.text.y = element_text(size=15, colour='black'), 
              legend.title = element_blank())
          
          ggsave(paste(plot_dir, '/hist', 
                       "_perm-", format(n_permutations, scientific = F),
                       "_model-", model_name, 
                       "_constrat-", results_nb[iResult], 
                       "_roi-", rois[iRoi], 
                       "_group-", groups[iGroup], 
                       "_modality-", modalities[iModality], '.png', sep =''), 
                 device="png", 
                 units="in", 
                 width=5.54, 
                 height=4.54, 
                 dpi=300)

          # ggsave(paste(plot_dir, '/hist', 
          #              "_perm-", format(n_permutations, scientific = F),
          #              "_model-", model_name, 
          #              "_constrat-", results_nb[iResult], 
          #              "_roi-", rois[iRoi], 
          #              "_group-", groups[iGroup], 
          #              "_modality-", modalities[iModality], '.svg', sep =''), 
          #        device="svg", 
          #        units="in", 
          #        width=5.54, 
          #        height=4.54, 
          #        dpi=300)
           
          y_df <- data.frame(y = y_normalized[[iModel]])
          
          if (modalities[iModality] == "visual") {
              color_variable = "red" 
            } else {
              color_variable = "blue"
            }


          if (model_name == "y_sighted_model") {
            color_model = "red"
          } else {
            color_model = "black"
          }

          ggplot(data = data_to_test,
                 aes(x = layerDepth, 
                     y = normalized)) +
            geom_line(data = data_to_test,
                      aes(x = layerDepth, 
                      y = normalized,
                      group = subID),
                      color = color_variable,
                      linewidth = 0.4,
                      show.legend = F,
                      alpha = 0.5) +
            geom_point(data = data_to_test,
                       aes(x = layerDepth, 
                       y = normalized), 
                       color = color_variable,
                       size = 4,
                       shape = 16,
                       alpha = 0.5,
                       show.legend = F) +
            geom_line(data=y_df,
                      aes(x = 1:nrow(y_df),
                          y = y),
                      size = 2,
                      color = color_model,
                      linetype = 'dashed') +
            # annotate("text", x = Inf, y = Inf, label = paste("r = ", round(mean_obs_correlations, 3), "\n p = ", p, sep =''), color = "red", 
            #          hjust = 1.1, vjust = 1.1, size = 5) + 
            stat_summary(fun = "mean", 
                         geom = "line", 
                         color = color_variable, 
                         linewidth = 1.5) +
            geom_smooth(data = data_to_test,
                        aes(x = layerDepth, 
                            y = normalized),
                        linetype = 0,
                        show.legend = F,
                        alpha = .3) +
            scale_y_continuous(limits = c(-1, 1), 
                               breaks = seq(-1, 1, 0.5)) +
            scale_x_continuous(limits = c(1, 7), 
                               breaks = c(1:7),
                               labels = 7:1) +    
            labs(x="Layer depth (WM to CSF)", y="normalized values") +
            theme_classic() +
            theme(
              text=element_text(size=18), 
              axis.line = element_line(size = 1.5), 
              axis.text.x = element_text(size=15,
                                         colour="black",
                                         angle = 0,
                                         vjust = 0.5, 
                                         hjust = 0.5), 
              axis.text.y = element_text(size=30, colour='black'), 
              legend.title = element_blank())

          ggsave(paste(plot_dir, '/plot', 
                       "_model-", model_name, 
                       "_constrat-", results_nb[iResult], 
                       "_roi-", rois[iRoi], 
                       "_group-", groups[iGroup], 
                       "_modality-", modalities[iModality], '.png', sep =''), 
                 device="png", 
                 units="in", 
                 width=4.54, 
                 height=4.54, 
                 dpi=300)

          ggsave(paste(plot_dir, '/plot', 
                       "_model-", model_name, 
                       "_constrat-", results_nb[iResult], 
                       "_roi-", rois[iRoi], 
                       "_group-", groups[iGroup], 
                       "_modality-", modalities[iModality], '.svg', sep =''), 
                 device="svg", 
                 units="in", 
                 width=4.54, 
                 height=4.54, 
                 dpi=300)

        }
      }
    }
  }
}
