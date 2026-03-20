#!/usr/bin/Rscript

## Events reformatting for basic stats on a specific task (only across 
## sessions atm)
#
# 1 - Remove triggers event
# 2 - Transform single events into blocks

arguments=commandArgs(trailingOnly=TRUE)

subID <- arguments[1]

taskID <- arguments[2]

raw_dir <-  arguments[3]

output_dir <- arguments[4]

if (!file.exists(output_dir)){
    sprintf('creating directory: %s', output_dir)
    dir.create(file.path(output_dir), recursive = TRUE)    
}

events_pattern = c(subID, taskID, 'tsv')

filenames <- list.files(raw_dir, 
                        pattern = paste0(events_pattern, collapse=".+"), 
                        recursive = TRUE)

for (iFile in filenames) {
  
  print(iFile)
  
  events_file <- read.table(paste(raw_dir, 
                            iFile, 
                            sep = '/'),
                            header = T,
                            na.strings = 'n/a')
  
  events_file <- events_file[!grepl('trigger', events_file$trial_type), ]
  
  events_file <- subset(events_file, event == 1  | event == max(events_file$event, na.rm = TRUE) | is.na(event))
  
  for (iBlock in 1:max(events_file$event, na.rm = TRUE)) {
    
    temp_block <- subset(events_file, block == iBlock)
    
    duration <- temp_block[2, 1] + temp_block[2, 2] - temp_block[1, 1]
    
    events_file[which(events_file$block == iBlock & events_file$event == 1), 2] <- round(duration, digits = 4)
    
  }
  

  # Pasting columns avoiding "response" in trial_type
  events_file$trial_type <- ifelse(grepl("motion", events_file$trial_type), 
                                paste(events_file$trial_type, events_file$axis, sep = "_"), 
                                events_file$trial_type)
  events_file <- subset(events_file, event == 1 | is.na(event))
  
  filaname = sub(pattern = "(.*)\\..*$", replacement = "\\1", basename(iFile))
  
  write.table(events_file, 
              file = paste(output_dir, paste(filaname, '.tsv', sep = ''), 
                           sep = '/'),
              sep = '\t', 
              quote = FALSE,
              row.names = F)
  
}
