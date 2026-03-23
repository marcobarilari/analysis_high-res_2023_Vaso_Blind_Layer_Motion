# DEMOGRAPHIC ANALYSIS FOR BLIND VASO LAYERS MOTION STUDY
# This script analyzes demographic characteristics between Blind (EB) and Sighted (SC) groups
# including age, sex, and education level comparisons

# Create dataset with participant information
# Group: Blind or Sighted control
# Age: participant age in years
# Sex: M (male) or F (female)
# Education: years of completed education

df <- data.frame(
  group = c(rep("Blind", 10), rep("Sighted", 10)),
  age = c(52,36,45,25,27,33,42,48,44,37,
          54,29,50,24,57,26,30,24,38,31),
  sex = c("M","M","F","F","M","M","M","M","M","M",
          "M","M","M","F","M","F","F","M","F","M"),
  education = c(15,15,15,12,15,12,12,12,17,12,
                15,15,17,15,15,17,17,15,21,21)
)

# Convert group and sex to factor variables for statistical tests
df$group <- factor(df$group)
df$sex   <- factor(df$sex)

library(dplyr)

# Descriptive statistics by group
# Calculate sample size, mean and SD for age and education, and count males/females
df %>%
  group_by(group) %>%
  summarise(
    n = n(),
    age_mean = mean(age),
    age_sd   = sd(age),
    edu_mean = mean(education),
    edu_sd   = sd(education),
    males    = sum(sex == "M"),
    females  = sum(sex == "F")
  )

# Check normality assumptions for age distribution by group
par(mfrow = c(2,2))
qqnorm(df$age[df$group=="Blind"]); qqline(df$age[df$group=="Blind"])
qqnorm(df$age[df$group=="Sighted"]); qqline(df$age[df$group=="Sighted"])

# Visualize distributions
boxplot(age ~ group, data = df)
boxplot(education ~ group, data = df)

# Statistical tests comparing groups

# Independent samples t-test for age differences between groups
t.test(age ~ group, data = df)

# Independent samples t-test for education differences between groups
t.test(education ~ group, data = df)

# Fisher's exact test for sex distribution across groups
sex_table <- table(df$group, df$sex)
fisher.test(sex_table)