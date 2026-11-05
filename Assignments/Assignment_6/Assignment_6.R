library(tidyverse)
library(here)

# Steps out of Assignment 6 Folder
dat = read_csv('../../Data/BioLog_Plate_Data.csv')

View(dat)
dat

# Tidys data into long form, adds sample type column
dat_long = dat |> 
  pivot_longer(cols = c('Hr_24','Hr_48','Hr_144'), names_to = 'Time Interval', values_to = 'Absorbance Value') |> 
  mutate(`Sample Type` = if_else(str_detect(`Sample ID`, regex("Soil", ignore_case = T)), "Soil", "Water"), 
         `Time Interval` = parse_number(`Time Interval`))
View(dat_long)

# Plots data
dat_long |> 
  filter(Dilution == 0.1) |> 
  ggplot(aes(x = `Time Interval`,
             y = `Absorbance Value`,
             color = `Sample Type`))+
  geom_smooth(se = F)+
  facet_wrap(~ Substrate)

library(gganimate)
library(gifski)

# Defines Absorbance mean
dat_mean = dat_long |> 
  group_by(`Sample ID`, `Dilution`, `Time Interval`, `Substrate`) |> 
  summarize('Mean Absorbance' = mean(`Absorbance Value`, na.rm = T), .groups = 'drop')
View(dat_mean)

# Growth animation plot
growth_animation = dat_mean |> 
  filter(Substrate == "Itaconic Acid") |> 
  ggplot(aes(x = `Time Interval`,
             y = `Mean Absorbance`,
             color = `Sample ID`,
             group = `Sample ID`))+
  geom_line()+
  facet_wrap(~ `Dilution`)+
  transition_reveal(`Time Interval`)

animate(growth_animation, renderer = gifski_renderer())
