## This script is to perform:
# 1) Bootstrapping permutation using sign flipping method at the single layer level
# 2) GLM analysis to compare layers activity within conditions

library(dplyr)
library(tidyr)

# Read the data 

data <- read.csv("/Volumes/PAUL/datalad/analysis_high-res_BLAM_NIH_vaso_sandbox/outputs/derivatives/lfmri-stats-layers/sub-ALL_desc-averageRun_roi-3layersEquicount.csv")

# Set on which data to work

contrasts_name <- c("static", "motion", "motion_gt_static")
# contrasts_name <- c("motion_gt_static")

# contrasts <- c("spmT0001", "spmT0004", "spmT0006")
contrasts <- c("spmT0006")

modalities <- c("visual", "auditory")
# modalities <- c("auditory")

rois <- c("rightVisMTP", "rightAudMTP")
# rois <- c("rightAudMTP")

groups <- c("SC", "EB")

layer_profile <- subset(layer_profile, subID != 'SC12' & subID != 'EB07')

# Perform bootstrapping with sign flipping method

set.seed(123)  # For reproducibility

df_correlation <-  data.frame(matrix(vector(),ncol=6))
colnames(df_correlation) <-c("subID", "group", "results", "modality", "roi", "correlation")

# data <- data %>%
#     filter(!(subID == "EB07" ))

for (iContrast in 1:length(contrasts)) {
    
    for (iRoi in 1:length(rois)) {
      
      for (iGroup in 1:length(groups)) {

        for (iModality in 1:length(modalities)) {
          
          if ( modalities[iModality] == "visual" & groups[iGroup] == "EB" | rois[iRoi] == "rightVisMTP" & groups[iGroup] == "EB") { 
                        
            next
            
          }

          print(paste(" = = = constrat:", contrasts[iContrast], "roi:", rois[iRoi], "group:", groups[iGroup], "modality:", modalities[iModality], sep = " "))

          # Store the p values per layer to run multiple comparison correction later
          p_values_layers <- c()

          # Per each layer, get the data to test
          for (iLayerDepth in unique(data$layerDepth)) {

            data_to_test <- subset(data, results == contrasts[iContrast] &
                                        contrast == "nulled" &
                                        roi == rois[iRoi] & 
                                        group == groups[iGroup] &
                                        modality == modalities[iModality] &
                                        layerDepth == iLayerDepth)

            # run Wilcoxon signed-rank test (one-sample version)
            test_result <- wilcox.test(data_to_test$mean, mu = 0, alternative = "greater")

            print(test_result)

            p_values_layers[iLayerDepth] <- test_result$p.value

            print(paste("Layer", iLayerDepth, "p-value:", p_values_layers[iLayerDepth], sep = " "))
            
          }

          # Run multiple comparison correction Benjamini-Hochberg (FDR)
          
          adjusted_p_values <- p.adjust(p_values_layers, method = "fdr") 
          print("Adjusted FDR p-values per layer:")
          print(adjusted_p_values)

        }
      }
    }
}
