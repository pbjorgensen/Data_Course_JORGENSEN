#### Importing Data
library(tidyverse)
library(performance)
df = read.csv("unicef-u5mr.csv")

#### Tidying dataframe
longdf = df |> 
  pivot_longer(cols = starts_with("U5MR."), names_to = "Year", 
                      names_prefix = "U5MR.", names_transform = list(Year = as.numeric),
                      values_to = "U5MR")

#### Plotting U5MR over time
plot1 = longdf |> 
  ggplot(aes(x = Year,
             y = U5MR))+
  geom_path()+
  facet_wrap(~Continent)

plot1

ggsave("JORGENSEN_Plot_1.png", plot = plot1, width = 8, height = 6, dpi = 250)

#### Mean U5MR for all countries plot
plot2 = longdf |> 
  drop_na() |> 
  group_by(Continent, Year) |> 
  summarise(Mean_U5MR = mean(U5MR)) |> 
  ggplot(aes(x = Year,
             y = Mean_U5MR,
             color = Continent))+
  geom_line(linewidth = 2)

plot2

ggsave("JORGENSEN_Plot_2.png", plot = plot2, width = 8, height = 6, dpi = 250)

#### Three models
mod1 = glm(data = longdf,
        formula = U5MR ~ Year)
mod2 = glm(data = longdf,
        formula = U5MR ~ Year + Continent)
mod3 = glm(data = longdf,
        formula = U5MR ~ Year * Continent)

compare_performance(mod1, mod2, mod3)
# I think model 3 is best because it has the smallest RMSE and highest R^2 value, I think this means
# that the model fits the data the best out of all three models

longerdf = longdf |> 
  mutate(mod1 = predict(mod1, longdf),
         mod2 = predict(mod2, longdf),
         mod3 = predict(mod3, longdf)) |> 
  pivot_longer(cols = c(mod1, mod2, mod3),
               names_to = "Model",
               values_to = "Pred")

View(longerdf)

plot3 = longerdf |> 
  ggplot(aes(x = Year,
             y = Pred,
             color = Continent)) +
  geom_line(linewidth = 1) +
  facet_wrap(~ Model) +
  labs(title = "Model Predictions",
       y = "Predicted U5MR")

plot3

ggsave("JORGENSEN_Plot_3.png", plot = plot3, width = 8, height = 6, dpi = 250)

