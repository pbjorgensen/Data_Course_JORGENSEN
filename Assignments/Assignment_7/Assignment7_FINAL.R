library(tidyverse)

#### Importing the dataset
df = read.csv("Utah_Religions_by_County.csv")

#### Making the dataset longer by collapsing columns into a single religion column
LongDf = df |> 
  pivot_longer(cols = c(Assemblies.of.God:Orthodox), names_to = "Religion", values_to = "Proportion")

#### Exploring the data

## The proportion of each county that is a specific religion
LongDf |> 
  filter(Proportion > 0) |> 
  ggplot(aes(x = reorder(County, Proportion, FUN = sum),
             y = Proportion,
             fill = Religion)) +
  geom_col()+
  theme(axis.text.x = element_text(angle = 90))

## Correlation between the proportion of religious people and population (maybe a slight positive correlation?)
LongDf |> 
  filter(Proportion > 0) |> 
  ggplot(aes(x = Religious,
             y = Pop_2010))+
  geom_point()+
  geom_smooth(method = 'lm', se = F)

## Relative to the county population, how many people are part of a specific religion
LongDf |> 
  filter(Proportion > 0) |> 
  ggplot(aes(x = reorder(County, Pop_2010),
             y = Pop_2010 * Proportion,
             fill = Religion)) +
  geom_col()+
  labs(x = NULL, y = "Number of People")+
  theme(axis.text.x = element_text(angle = 90))

## Wanted to see if the LDS Proportion changed with population (which I now realize was just question 1)
LongDf |> 
  filter(Religion == "LDS") |> 
  ggplot(aes(x = Pop_2010,
             y = Proportion))+
  geom_point()+
  geom_smooth(method = 'lm', se = F)+
  scale_x_log10()
  

##### Questions:
## Does the population of a county correlate with the proportion of any specific religious group in that county?

LongDf |> 
  filter(Proportion > 0) |> 
  ggplot(aes(x = Pop_2010, y = Proportion)) +
  geom_point() +
  geom_smooth(method = 'lm', se = FALSE) +
  scale_x_log10() + 
  facet_wrap(~Religion, scales = 'free_y') +
  labs(x = "County population (log)", y = "Proportion")
  # In general it seems like there is some correlation with population, however, each religion has a different correlation. 
  # For religions with very few points it is hard to say if the correlation is accurate. For religions with more data points it is
  # possible that some are negatively correlated and some are positively correlated with population.

## Does the proportion of any specific religion in a given county correlate with the proportion of non-religious people
LongDf |> 
  filter(Proportion > 0) |> 
  ggplot(aes(x = Non.Religious,
             y = Proportion)) +
  geom_point()+
  geom_smooth(method = 'lm', se = F)+
  facet_wrap(~Religion, scales = 'free_y')
  # There are some good correlations with this question, particularly the LDS religion has what seems to be a good fit showing
  # that as the proportion of non religious people in that county increases, the LDS proportion decreases. Evangelical has a decent
  # fit as well showing the opposite relationship. Southern Baptist is similar to Evangelical in that way. The rest of the religions
  # do not have a very good fit.