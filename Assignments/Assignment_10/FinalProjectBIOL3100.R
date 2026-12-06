library(tidyverse)
library(zoo)
library(ggstatsplot)

#### Section 1 - Importing Data

A = read.csv("depth_profiles_all.csv")

#### Section 2 - Subsetting & Cleaning Data Frame

ti_df = A |> 
  select(Elapsed.Time, Ti49_ppm, sample, profile, path_id)

n_before = nrow(ti_df) #number of rows before filtering

## Remove impossible Ti values

ti_df = ti_df |> 
  filter(Ti49_ppm > 0, Ti49_ppm <= 50)

#### Section 3 - Smoothing & Zones

ti_df = ti_df |> 
  arrange(path_id, Elapsed.Time) |> 
  mutate(Ti_s = rollmean(Ti49_ppm, k = 7, fill = NA),
         t_end = max(Elapsed.Time),
         .by = path_id) |> 
  mutate(Zone = case_when(Elapsed.Time <= 10         ~ "Exterior",
                          Elapsed.Time >= t_end - 10 ~ "Interior",
                          TRUE                       ~ NA_character_))

## Checks
n_distinct(A$path_id)                                  # grains before cleaning
n_distinct(ti_df$path_id)                              # grains after cleaning
ti_df |> distinct(sample, path_id) |> count(sample)    # grains per sample
nrow(A) - nrow(ti_df)                                  # slices removed
summary(ti_df$Ti_s)                                    # mostly ~2-30 ppm?
ti_df |> distinct(path_id, t_end) |> pull(t_end) |> summary()   # profile lengths (min 30.29 s)

#### Section 4 - One row per grain: median exterior Ti and median interior Ti

grains = ti_df |> 
  filter(!is.na(Zone)) |> 
  group_by(sample, path_id, Zone) |> 
  summarise(med_Ti = median(Ti_s, na.rm = T), .groups = "drop") |> 
  pivot_wider(names_from = Zone, values_from = med_Ti) |> 
  rename(exterior_Ti = Exterior, interior_Ti = Interior) |> 
  drop_na(exterior_Ti, interior_Ti) |> 
  mutate(diff_Ti = interior_Ti - exterior_Ti)

grains
nrow(grains) #grains in test
summary(grains$diff_Ti) #look before testing
mean(grains$diff_Ti > 0) #share of grains with higher-Ti interiors

#### Section 5 - Paired Wilcoxon signed-rank test on Ti

wilcox.test(grains$interior_Ti, grains$exterior_Ti, paired = TRUE, conf.int = TRUE)

#### Section 6 - New Skill: ggstatsplot paired test (Paired Wilcoxon signed-rank Test)
grains_long = grains |> 
  pivot_longer(c(exterior_Ti, interior_Ti), names_to = "Zone", values_to = "Ti") |> 
  mutate(Zone = factor(Zone, levels = c("interior_Ti", "exterior_Ti"),      # interior first
                       labels = c("Interior (last 10 s)", "Exterior (first 10 s)")))

grains_long |> 
  arrange(path_id, Zone) |> 
  ggwithinstats(x = Zone,
                y = Ti,
                type = "nonparametric",
                point.path = FALSE,
                xlab = NULL,
                ylab = "Median Ti per grain (ppm)")


#### Section 7 - Convert to temperature (interpretation; minimum T where aTiO2 = 1)

cond = tibble(sample = c("JM25-42_", "JM25-43_", "JM25-44_", "JM25-45a_", 
                         "JM25-46_", "JM25-48_", "JM25-49_", "JM25-51_", 
                         "JMDC-08_", "JMDC-10_"),
              aTiO2 = c(1, 1, 1, 1, 1, 1, 1, 0.6, 0.6, 0.6),
              P_GPa = c(0.13, 0.13, 0.13, 0.13, 0.13, 0.13, 0.13, 0.13, 
                        0.2, 0.2))

grains = grains |> 
  left_join(cond, by = "sample") |> 
  mutate(f          = 1 / (1 + 10^-(3.37 - 0.77 * P_GPa)),
         exterior_T = 4800 / (5.847 - 0.121 * P_GPa - 0.005615 * P_GPa^3 +
                                  log10(aTiO2) - log10(exterior_Ti * f)) - 273.15,
         interior_T = 4800 / (5.847 - 0.121 * P_GPa - 0.005615 * P_GPa^3 +
                                  log10(aTiO2) - log10(interior_Ti * f)) - 273.15,
         diff_T     = interior_T - exterior_T)

anyNA(grains$aTiO2) # Should be false
summary(grains$diff_T)
median(grains$diff_T) #Typical interior - exterior temp difference (deg C)

#### Section 8 - Paired Wilcoxon signed-rank test on T

wilcox.test(grains$interior_T, grains$exterior_T, paired = TRUE, conf.int = TRUE)

### Section 9 - Figure: paired exterior vs interior for every grain

# Ti paired figure
grains |> 
  pivot_longer(c(exterior_Ti, interior_Ti), names_to = "Zone", values_to = "Ti") |> 
  mutate(Zone = factor(Zone, levels = c("interior_Ti", "exterior_Ti"),
                       labels = c("Interior (final 10 s)", "Exterior (initial 10 s)"))) |> 
  ggplot(aes(Zone, Ti, group = path_id)) +
  geom_line(color = "grey70") +
  geom_point(aes(color = Zone), size = 2) +
  scale_color_manual(values = c("#8a2e53", "#db939c"), guide = "none") +
  labs(x = NULL, y = "Median Ti (ppm)") +
  theme_bw()

## Long format for temperature
grains_long_T = grains |> 
  pivot_longer(c(exterior_T, interior_T), names_to = "Zone", values_to = "Temp") |> 
  mutate(Zone = factor(Zone, levels = c("interior_T", "exterior_T"),
                       labels = c("Interior (final 10 s)", "Exterior (initial 10 s)")))

kde_mode = function(x) { d = density(x, na.rm = TRUE); d$x[which.max(d$y)] }   # x-value at the peak

zone_stats_T = grains_long_T |> 
  summarise(median = median(Temp), mode = kde_mode(Temp), .by = Zone)
zone_stats_T                                                     # print the values

## Figure D1: temperature density curves with medians
ggplot(grains_long_T, aes(x = Temp, fill = Zone, color = Zone)) +
  geom_density(alpha = 0.35, linewidth = 0.8) +
  geom_vline(data = zone_stats_T, aes(xintercept = median, color = Zone),
             linetype = "dashed", linewidth = 0.8, show.legend = FALSE) +
  geom_text(data = zone_stats_T, aes(x = median, y = Inf, label = paste0("median ", round(median), " \u00b0C"),
                                     color = Zone),
            hjust = -0.1, vjust = 1.5, show.legend = FALSE) +
  scale_fill_manual(values = c("#8a2e53", "#db939c")) +
  scale_color_manual(values = c("#8a2e53", "#db939c")) +
  labs(x = "Ti-in-zircon temperature (\u00b0C)", y = "Density", fill = NULL, color = NULL,
       caption = "Dashed = median. Minimum temperatures where aTiO2 = 1") +
  theme_minimal() +
  theme(legend.position = "bottom")

## Figure D2: temperature density curves with modes (peaks)
ggplot(grains_long_T, aes(x = Temp, fill = Zone, color = Zone)) +
  geom_density(alpha = 0.35, linewidth = 0.8) +
  geom_vline(data = zone_stats_T, aes(xintercept = mode, color = Zone),
             linetype = "dotted", linewidth = 0.8, show.legend = FALSE) +
  geom_text(data = zone_stats_T, aes(x = mode, y = Inf, label = paste0("mode ", round(mode), " \u00b0C"),
                                     color = Zone),
            hjust = -0.1, vjust = 1.5, show.legend = FALSE) +
  scale_fill_manual(values = c("#8a2e53", "#db939c")) +
  scale_color_manual(values = c("#8a2e53", "#db939c")) +
  labs(x = "Ti-in-zircon temperature (\u00b0C)", y = "Density", fill = NULL, color = NULL,
       caption = "Dotted = mode (peak of each curve). Minimum temperatures where aTiO2 = 1") +
  theme_minimal() +
  theme(legend.position = "bottom")

## Figure E: KDE of interior - exterior temperature differences
ggplot(grains, aes(x = diff_T)) +
  geom_density(fill = "#8a2e53", color = "#8a2e53", alpha = 0.35, linewidth = 0.8) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_vline(xintercept = median(grains$diff_T), color = "#db939c", linewidth = 1) +
  annotate("text", x = median(grains$diff_T), y = Inf,
           label = paste0("median ", round(median(grains$diff_T)), " \u00b0C"),
           hjust = -0.1, vjust = 1.5, color = "#db939c") +
  labs(x = "Interior - exterior temperature (\u00b0C)", y = "Density") +
  theme_minimal()

temp_by_sample = grains_long_T |> 
  group_by(sample, Zone) |> 
  summarise(n_grains = n(),
            median   = median(Temp),
            p05      = quantile(Temp, 0.05),
            p95      = quantile(Temp, 0.95),
            min      = min(Temp),
            max      = max(Temp),
            .groups  = "drop") |> 
  mutate(across(where(is.numeric), round))

temp_by_sample
