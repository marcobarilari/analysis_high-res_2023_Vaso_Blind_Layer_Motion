## SET UP LIBRARIES

library(tidyverse)

# Set up the working directory and read main data frame
root_path <- '/Volumes/PAUL/datalad/analysis_high-res_BLAM_NIH_vaso_sandbox'

code_path <- paste(root_path, 'code', sep = "/")

results_path <- paste(root_path, 'outputs/derivatives/lfmri-correlation-myelin-ct-beta/derivatives', sep = "/")

figures_path <- paste(results_path, 'figures', sep = "/")

dir.create(figures_path, 
           showWarnings = FALSE, 
           recursive = TRUE)

df_cortical_thickness <- read.table(paste(results_path,  'sub-ALL_ses-avg_res-0p25_space-individual_desc-corticalThickness.tsv', sep = "/"), 
                                          header = TRUE, 
                                          sep = "\t")


ROI <- c('rightAudMTP', 'rightVisMTP')
group <- c('EB', 'SC')

for (grp in group) {
    for (roi in ROI) {

    if (grp == 'EB' & roi == 'rightVisMTP') {
        next
    }

    if (grp == 'EB') {
      group_color <- c('#FF9E4A')
    } else if (grp == 'SC') {
      group_color <- c('#69aa99')
    }

    plot_name_date <- paste('ct_', grp, '_', roi, '_', format(Sys.time(), "%Y%m%d%H%M"), sep = '')
    plot_name <- paste('ct_', grp, '_', roi, sep = '')


    data_to_plot <- subset(df_cortical_thickness, 
                          ROI_label == roi &
                          Group == grp)

    ggplot() +
        geom_point(data = data_to_plot,
                    aes(x = ROI_label, 
                        y = mean_cortical_thickness),
                    color = group_color,
                    size = 8,
                    alpha = 0.4,
                    shape = 16,
                    stroke = 0,
                    position = position_jitter(width = 0.15)) +
        stat_summary(data = data_to_plot,
                        aes(x = ROI_label, 
                        y = mean_cortical_thickness),
                    color = "#505050",
                    fun.data = "mean_se",
                    geom = "errorbar",
                    # position = position_dodge(width = 0.7),
                    width = .09,
                    linewidth = 1.5,
                    alpha = 1,
                    show.legend = FALSE) +
        stat_summary(data = data_to_plot,
                        aes(x = ROI_label, 
                        y = mean_cortical_thickness),
                    color = "#505050",
                    fun = "mean",
                    geom = "crossbar",
                    # position = position_dodge(width = 0.7),
                    width = .3,
                    size = 1.5,
                    alpha = 1,
                    show.legend = FALSE) +
        scale_y_continuous(limits = c(2, 3.5),
                        breaks = seq(-2, 3.5, by = .4)) +
        # scale_x_discrete(labels = c('Auditory', 'Visual')) +
        # scale_color_manual(values = c("blue", "red"),
        #                 name = "ROI_label",
        #                 labels = c('Auditory', 'Visual')) +
        ggtitle(paste('ct', grp, "\n",  ROI, sep = " ")) +
        theme_classic() +
        labs(x="ROI_label", y="CT values") +
        # coord_cartesian(ylim = c(min(df_betas$mean_beta) - 0.1,
        #                         max(df_betas$mean_beta) + 0.1),
        #                 clip = 'off') +
        theme(
            text=element_text(size=12), 
            axis.line = element_line(linewidth = 1.5), 
            axis.text.x = element_text(size=30,
                                    colour="black",
                                    angle = 0,
                                    vjust = 0.5, 
                                    hjust = 0.5), 
            axis.text.y = element_text(size=30, colour='black'), 
            legend.title = element_blank())

        # ggsave(paste(figures_path, paste(plot_name, '.png', sep = ''), sep = '/'),
        # device = "png",
        # units = "in",
        # width = 3.54,
        # height = 6.54,
        # dpi = 300)

        # ggsave(paste(figures_path, paste(plot_name_date, '.png', sep = ''), sep = '/'),
        # device = "png",
        # units = "in",
        # width = 3.54,
        # height = 6.54,
        # dpi = 300)


        ggsave(paste(figures_path, paste(plot_name, '.svg', sep = ''), sep = '/'),
        device = "svg",
        units = "in",
        width = 3.54,
        height = 6.54,
        dpi = 300)

        # ggsave(paste(figures_path, paste(plot_name_date, '.svg', sep = ''), sep = '/'),
        # device = "svg",
        # units = "in",
        # width = 3.54,
        # height = 6.54,
        # dpi = 300)

    }
}

# statistical comparison the cortical thickness of sighetd and blind in right hMT+/V5

library(tidyverse)
library(lmerTest)  # or nlme::lme()

# Assuming your data has: Group, ROI_label, mean_cortical_thickness, subject_id (if available)

head(df_cortical_thickness)

# Simple comparison within the shared ROI (if only 1 ROI is shared)

# remove 'rightAudMTP' in SC group

# Test SC vis MTp vs EB aud MTp

df_shared <- df_cortical_thickness %>%
  filter(ROI_label == 'rightVisMTP' & Group == 'SC' | Group == 'EB')

t.test(mean_cortical_thickness ~ Group, data = df_shared)

# store the results of the t-test in a data frame for later use
t_test_results <- data.frame(
  comparison = "SC_visMTP_vs_EB_audMTP",
  t_statistic = t.test(mean_cortical_thickness ~ Group, data = df_shared)$statistic,
  p_value = t.test(mean_cortical_thickness ~ Group, data = df_shared)$p.value
)

# Test SC aud MTp vs EB aud MTp

df_shared <- df_cortical_thickness %>%
  filter(ROI_label == 'rightAudMTP')

t.test(mean_cortical_thickness ~ Group, data = df_shared)

t_test_results <- rbind(t_test_results, data.frame(
  comparison = "SC_audMTP_vs_EB_audMTP",
  t_statistic = t.test(mean_cortical_thickness ~ Group, data = df_shared)$statistic,
  p_value = t.test(mean_cortical_thickness ~ Group, data = df_shared)$p.value
))

# Test SC aud MTp vs SC vis MTp

df_shared <- df_cortical_thickness %>%
  filter(Group == 'SC')

table(df_shared$Subject, df_shared$ROI_label)

# remove SC03 because they only have data for rightVisMTP and not rightAudMTP, which is needed for the paired t-test
df_shared <- df_shared %>%
  filter(Subject != 'sub-SC03') 

# This will compare the two ROIs within the SC group
t.test(df_shared$mean_cortical_thickness[df_shared$ROI_label == 'rightAudMTP'], df_shared$mean_cortical_thickness[df_shared$ROI_label == 'rightVisMTP'],  paired = TRUE, alternative = "two.sided")

t_test_results <- rbind(t_test_results, data.frame(
  comparison = "SC_audMTP_vs_SC_visMTP",
  t_statistic = t.test(df_shared$mean_cortical_thickness[df_shared$ROI_label == 'rightAudMTP'], df_shared$mean_cortical_thickness[df_shared$ROI_label == 'rightVisMTP'],  paired = TRUE, alternative = "two.sided")$statistic,
  p_value = t.test(df_shared$mean_cortical_thickness[df_shared$ROI_label == 'rightAudMTP'], df_shared$mean_cortical_thickness[df_shared$ROI_label == 'rightVisMTP'],  paired = TRUE, alternative = "two.sided")$p.value
))

# add a column with adjusted p value using the Benjamini-Hochberg method
t_test_results$adjusted_p_value <- p.adjust(t_test_results$p_value, method = "BH")
print(t_test_results)

print(t_test_results$p_value)
