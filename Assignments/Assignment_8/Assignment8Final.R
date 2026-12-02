library(tidyverse)
library(modelr)
library(easystats)
library(broom)
library(fitdistrplus)

#### Importing data
df = read.csv("../../Data/mushroom_growth.csv")

#### Exploring Relationships
df |> 
  ggplot(aes(x = Light,
             y = GrowthRate,
             color = Species)) +
  geom_point() +
  geom_smooth(method = 'lm', se = F)

df |> 
  ggplot(aes(x = Nitrogen,
             y = GrowthRate,
             color = Species)) +
  geom_point() +
  geom_smooth(method = 'lm', se = F)

df |> 
  ggplot(aes(x = Humidity,
             y = GrowthRate,
             color = Species)) +
  geom_point()

df |> 
  ggplot(aes(x = Temperature,
             y = GrowthRate,
             color = Species)) +
  geom_point() +
  geom_smooth(method = 'lm', se = F)

#### Creating models
mod1 = lm(data = df,
           formula = GrowthRate ~ Light)
summary(mod1)

mod2 = lm(data = df,
          formula = GrowthRate ~ Nitrogen)
summary(mod2)

mod3 = aov(data = df,
           formula = GrowthRate ~ Humidity)
summary(mod3)

mod4 = lm (data = df,
           formula = GrowthRate ~ Light + Nitrogen + Temperature)
summary(mod4)

#### Calculating Mean Square Error
mean(mod1$residuals^2)
mean(mod2$residuals^2)
mean(mod3$residuals^2)
mean(mod4$residuals^2)

predictiondf = df |> 
  add_predictions(mod4)

predictiondf |> 
  dplyr::select("GrowthRate", "pred")

#### Adds predictions to hypothetical values
newdf = expand_grid(Light = c(30, 40),
                    Nitrogen = c(50),
                    Temperature = c(30))

newdf = newdf |> 
  add_predictions(mod4)

df_pred = df |> 
  add_predictions(mod4) |> 
  mutate(Source = "Real Data")

newdf = newdf |> 
  mutate(Source = "Hypothetical")

#### plots predictions alongside real data

bind_rows(df_pred, newdf) |> 
  ggplot(aes(x = Light, color = Source)) +
  geom_point(aes(y = GrowthRate), color = 'black', alpha = 0.4) +
  geom_point(aes(y = pred), size = 3) +
  labs(y = 'Growth Rate', title = "Real data and model predictions")


