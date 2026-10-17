library(tidyverse)

# 1. Reading in dataset ####
df = read.csv('cleaned_covid_data.csv')

# 2. Subsetting data ####
A_states = df |> 
  filter(grepl("^A", Province_State))

# 3. Plotting subset ####
A_states |> 
  mutate(Last_Update = ymd(Last_Update)) |> 
  ggplot(aes(x = Last_Update, 
             y = Deaths)) +
  geom_point() +
  geom_smooth(method = 'loess', se = F) +
  facet_wrap(~Province_State, scales = 'free')

# 4. New data frame for Fatality rate ####
state_max_fatality_rate = df |> 
  filter(!is.na(Case_Fatality_Ratio)) |> 
  group_by(Province_State) |> 
  summarise (Maximum_Fatality_Ratio = max(Case_Fatality_Ratio, na.rm = T)) |> 
  arrange(desc(Maximum_Fatality_Ratio))

# 5. Plotting Fatality rate data by state ####
state_max_fatality_rate |> 
  arrange(desc(Maximum_Fatality_Ratio)) |> 
  mutate(Province_State = fct_inorder(Province_State)) |> 
  ggplot(aes(x = Province_State,
             y = Maximum_Fatality_Ratio)) +
  geom_col() +
  labs(x = 'State/Province',
       y = 'Max Fatality Ratio',
       title = 'Maximum Fatality Ratio by Province') +
  theme(plot.title = element_text(hjust = 0.5),
        axis.text.x = element_text(vjust = 0.5, angle = 90))

# 6. BONUS: Plotting cumulative deaths for entire US over time ####
df |> 
  mutate(date_clean = ymd(Last_Update)) |> 
  group_by(date_clean) |> 
  summarise(Cumulative_Deaths = sum(Deaths, na.rm = T),.groups = 'drop') |> 
  ggplot(aes(x = date_clean,
             y = Cumulative_Deaths)) +
  geom_point() +
  geom_smooth(method = 'loess', se = F) +
  labs(x = 'Year and Month',
       y = 'Total Deaths',
       title = 'Cumulative Deaths in the US During the COVID-19 Pandemic') +
  theme(plot.title = element_text(hjust = 0.5))
