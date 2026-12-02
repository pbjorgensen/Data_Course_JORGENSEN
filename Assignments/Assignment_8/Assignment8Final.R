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

#### Non-linear relationships model with a linear model

nl_df = read.csv("../../Data/non_linear_relationship.csv")

nl_df |> 
ggplot(aes(x = predictor,
           y = response)) +
geom_point()

## Log-transforming the data
mod_log = lm(log(response) ~ predictor, data = nl_df)

nl_log = nl_df |> 
  mutate(pred_log = exp(predict(mod_log)))

## Plotting data log-transformed and regressing
nl_log |> 
ggplot(aes(x = predictor, y = log(response))) +
  geom_point() +
  geom_smooth(method = "lm", se = FALSE, color = "red")

## Applying predicted log regression but in non-log space
nl_log |> 
  ggplot(aes(x = predictor)) +
    geom_point(aes(y = response)) +
    geom_line(aes(y = pred_log), color = "red", linewidth = 1)
