library(data.table)
library(stringr)

# get the script path
script_dir <- dirname(sys.frame(1)$ofile)

# get root dir which is two directories up from the script dir
root_dir <- dirname(dirname(script_dir))

derivatives_dir <- paste(root_dir, "outputs/derivatives", sep = "/")

results <- c("spmT0001", "spmT0002", "spmT0003", "spmT0004", "spmT0005", "spmT0006")

taskID <- c("bimodalMotionVis", "bimodalMotionAud")

contrast <- c("nulled", "notnulled")

roiID <- c("rightAudMTP", "rightVisMTP")

# select the number of layers to be plotted either 3 or 7
nb_layers <- 3

tableMainName <- paste("sub-ALL_desc-averageRun_roi-", nb_layers, "layersEquicount", sep = "")

# loop starts here

layer_profile <- data.frame()

for (iTask in taskID) {

  layer_glm_dir <- paste(derivatives_dir, "/lfmri-stats_task-", iTask, "/derivatives", sep = "")

  modality <- "visual"

  if (iTask == "bimodalMotionAud") {

    modality <- "auditory"

  }

  for (iResult in results){

    for (iROI in roiID) {
      for (iContrast in contrast) {

        events_pattern <- c(paste("-", iContrast, sep =""),  iResult, paste(nb_layers, "layers", sep = ""), iROI, "txt")

        filenames <- list.files(paste(derivatives_dir, 
                                      paste("lfmri-stats_task-",
                                            iTask,
                                            sep = ""),
                                      sep = "/"),
                                pattern = paste0(events_pattern,
                                                collapse = ".+"),
                                recursive = TRUE)
        
        for (iFile in filenames) {
          
          print(iFile)
          
          temp <- read.table(paste(paste(derivatives_dir, paste("lfmri-stats_task-", iTask, sep = ""), sep = "/"),
                                  iFile, 
                                  sep = "/"),
                            header = F,
                            na.strings = "n/a")
          
          temp <- temp[,seq(2,ncol(temp),2)]
          
          temp <- data.frame(temp)
          
          temp <- transpose(temp)
          
          colnames(temp) <- c("mean", "sd", "nb_voxels")
          
          temp$subID <- rep(substring(iFile, 17, 20), nrow(temp))
          
          temp$group <- rep(substring(iFile, 17, 18), nrow(temp))
          
          temp$contrast <- rep(iContrast, nrow(temp))
          
          temp$results <- rep(iResult, nrow(temp))
          
          temp$modality <- rep(modality, nrow(temp))
          
          temp$layerDepth <- 1:nrow(temp)

          temp$roi <- rep(iROI, nrow(temp))

          temp$roi_smth <- rep(substring(iFile, regexpr("smth", iFile) + 4, regexpr("peak", iFile) - 1), nrow(temp))

          temp$roi_peakThr <- rep(str_extract(iFile, "(?<=peakTrhs)[^_]+"), nrow(temp))
          
          temp <- temp[,c(4, 5, 6, 7, 8, 9, 10, 11, 12, 1, 2, 3)]
          
          if (iContrast == "nulled"){
            
            temp$mean <- temp$mean*-1
          }
          
          layer_profile <- rbind(layer_profile, temp)
          
        }
      }
    }
  }
}

outputName <- paste(tableMainName, ".csv", sep = "")

write.csv(layer_profile, paste(derivatives_dir, "lfmri-stats-layers", outputName, sep = "/"), row.names = FALSE)

outputName <- paste(tableMainName, "_", format(Sys.time(), "%Y%m%d%H%M"), ".csv", sep = "")

write.csv(layer_profile, paste(derivatives_dir, "lfmri-stats-layers", outputName, sep = "/"), row.names = FALSE)