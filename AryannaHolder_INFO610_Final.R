# Load necessary packages 
library(dplyr)
library(stringr)
library(nycOpenData)

setwd("/Users/aryholder/Documents/Education/Graduate/Pratt/04. Fall 2026/Intro to Stats/Final")

# get the Affordable Housing Production by Building dataset
raw_affordableHousing <- nyc_any_dataset(
  "https://data.cityofnewyork.us/resource/hg8x-zxpr.json",
  limit = 10000,
  timeout_sec = 60
)

# filter affordableHousing data to only show completed projects in Brooklyn
# convert building_id from integer to character so it matches the field in the violations dataset
clean_affordableHousing <- raw_affordableHousing %>%
  filter(
    !is.na(project_completion_date),
    reporting_construction_type == "New Construction",
    project_name != "CONFIDENTIAL",
    borough == "Brooklyn",
    !is.na(building_id)
  ) %>%
  mutate(building_id = as.character(building_id))

# make one address field to use in the report and remove unnecessary fields
affordableHousing <- clean_affordableHousing %>%
  mutate(
    address = paste(
      paste(house_number, street_name),
      borough, "NY", postcode,
      sep = "_"
    ),
    full_address = str_replace_all(address, "_", ", ")
  ) %>%
  select(
    -c(
      house_number, street_name, borough, postcode,
      latitude_internal, longitude_internal,
      reporting_construction_type, address
    )
  )

# calculate project completion time in days and months, remove zeroes
affordableHousing <- affordableHousing %>%
  mutate(
    days_to_complete = as.numeric(
      difftime(
        as.Date(project_completion_date),
        as.Date(project_start_date),
        units = "days"
      )
    ),
    months_to_complete = days_to_complete / 30
  ) %>%
  filter(!is.na(days_to_complete), days_to_complete != 0)

# summarize project completion times
summary(affordableHousing$days_to_complete)
summary(affordableHousing$months_to_complete)

# grab the Housing Maintenance Code Violations, separated by class, already filtered where Borough is Brooklyn, the certified date/building_id are not null, and the violation is original, not reissued
hmcvA <- read.csv("Housing-Maintenance-Code-Violations_ClassA.csv")
hmcvB <- read.csv("Housing-Maintenance-Code-Violations_ClassB.csv")
hmcvC <- read.csv("Housing-Maintenance-Code-Violations_ClassC.csv")

# capture all the classes in a variable
violation_classes <- c("A", "B", "C")

# append them into one violations dataset
violations <- rbind(hmcvA, hmcvB, hmcvC) %>%
  rename(building_id = BuildingID) %>% #wanted an exact string match to the affordable housings dataset field names
  mutate(building_id = as.character(building_id)) %>%
  filter(
    !is.na(ViolationID),
    ViolationID != "NA",
    Class %in% violation_classes
  )

# count unique violations by class, without dupes
classes <- violations %>%
  semi_join(affordableHousing, by = "building_id") %>%
  distinct(ViolationID, Class) %>%
  mutate(Class = factor(Class, levels = violation_classes)) %>%
  count(Class, name = "total", .drop = FALSE)

classes

# plot the number of violations in each class.
barplot(
  height = classes$total,
  names.arg = classes$Class,
  col = "#8C0101",
  main = "Housing Maintenance Violations by Class",
  xlab = "Class of Violation",
  ylab = "Number of Violations",
  las = 1
)

# join the datasets on building_id
joined <- left_join(affordableHousing, violations, by = "building_id")

#group the joined data by id
grouped <- joined %>%
  group_by(building_id) %>%
  summarize(
    full_address = first(full_address),
    latitude = first(latitude),
    longitude = first(longitude),
    days_to_complete = first(days_to_complete),
    months_to_complete = first(months_to_complete),
    total_violations = n_distinct(ViolationID, na.rm = TRUE),
  )

# Fit the initial linear regression using project duration in months.
duration_model <- lm(
  total_violations ~ months_to_complete,
  data = grouped
)

summary(duration_model)
confint(duration_model, "months_to_complete")

#calculate the building with the most violations
mostViolations <- grouped %>%
  filter(total_violations == max(total_violations)) %>%
  select(building_id, full_address, months_to_complete, total_violations)

print(mostViolations)

#fit model
model_data <- model.frame(duration_model)

# define model
poissonModel <- glm(
  total_violations ~ months_to_complete,
  data = model_data,
  family = poisson()
)

summary(poissonModel)

# convert the coefficient to a ratio.
exp(coef(poissonModel)["months_to_complete"])

#
anova(poissonModel, "Chisquare")

# Exclude the building with 507 violations for the sensitivity check.
without_top <- grouped %>%
  filter(building_id != "948178")

# Refit the linear model to get the new slope, p-value, and R-squared.
linear_without_top <- lm(
  total_violations ~ months_to_complete,
  data = without_top
)
summary(linear_without_top)

# Refit the Poisson model to get its goodness-of-fit metrics.
poisson_without_top <- glm(
  total_violations ~ months_to_complete,
  data = without_top,
  family = poisson()
)
summary(poisson_without_top)

# Refit the quasi-Poisson model to account for overdispersion.
quasi_without_top <- glm(
  total_violations ~ months_to_complete,
  data = without_top,
  family = quasipoisson()
)
anova(quasi_without_top, test = "F")

# Convert the duration coefficient to a percent change per 30 days.
100 * (exp(coef(quasi_without_top)["months_to_complete"]) - 1)

# Put the 95% confidence interval in the same percentage units.
100 * (exp(confint.default(quasi_without_top, "months_to_complete")) - 1)

# Plot each building's violation count, excluding 560 Winthrop Street.
plot(
  total_violations ~ months_to_complete,
  data = without_top,
  xlab = "Project Duration (30-day months)",
  ylab = "Violations per Building",
  main = "Project Duration and Housing Maintenance Violations",
  pch = 18,
  col = "#8C0101"
)

# Add the regression line fitted to the same buildings.
abline(linear_without_top, col = "#AAE0F5", lwd = 2)

# make a histogram that shows how many months it takes to complete the buildings
hist(
  grouped$months_to_complete,
  breaks = 40,
  col = "#8C0101",
  border = "black",
  main = "Time to Complete\nBrooklyn Affordable Housing Projects",
  xlab = "Project duration (~30-day months)",
  ylab = "Buildings"
)

# mark the median project completion time.
abline(
  v = median(grouped$months_to_complete, na.rm = TRUE),
  col = "#AAE0F5",
  lwd = 2
)

median(without_top$months_to_complete, na.rm = TRUE)

# Get the 10 highest violation counts after excluding 560 Winthrop Street.
top10_without_top <- grouped %>%
  filter(building_id != "948178") %>%
  arrange(desc(total_violations), building_id) %>%
  select(building_id, full_address, total_violations, months_to_complete) %>%
  head(10)

# Print the table for the poster.
print(top10_without_top)

counts <- rev(top10_without_top$total_violations)

bar_positions <- barplot(
  height = counts,
  names.arg = rev(top10_without_top$building_id),
  horiz = TRUE,
  las = 1,
  cex.names = 0.8,
  col = "#8C0101",
  main = "Top 10 Buildings by Violation Count",
  xlab = "Violations",
  xlim = c(0, 200)
)

#
text(
  x = counts,
  y = bar_positions,
  labels = counts,
  pos = 2,
  font = 2,
  col = "white",
)

library(sf)
library(ggplot2)

# Read the borough boundaries 
boroughs <- st_read("borough_boundaries.geojson", quiet = TRUE)
names(boroughs) <- tolower(names(boroughs))
brooklyn <- boroughs %>%
  filter(boroname == "Brooklyn") %>%
  st_transform(26918)  # Use a coordinate system measured in meters.

# Keep unique violations for buildings in the reduced analysis sample.
# Use the latitude and longitude from the violations files.
map_violations <- violations %>%
  rename_with(tolower) %>%
  semi_join(without_top, by = "building_id") %>%
  filter(class %in% c("A", "B", "C"),
         !is.na(latitude), !is.na(longitude)) %>%
  distinct(violationid, .keep_all = TRUE) %>%
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) %>%
  st_transform(26918) %>%
  st_filter(brooklyn)

# Put each location into a 500-meter square and count by class.
xy <- st_coordinates(map_violations)
cell_size <- 500

heat_counts <- map_violations %>%
  st_drop_geometry() %>%
  mutate(
    x = floor(xy[, "X"] / cell_size) * cell_size + cell_size / 2,
    y = floor(xy[, "Y"] / cell_size) * cell_size + cell_size / 2,
    class = factor(class, levels = c("A", "B", "C"),
                   labels = c("Class A", "Class B", "Class C"))
  ) %>%
  count(class, x, y, name = "violations")

# Add Class A, B, and C counts within each square.
heat_total <- heat_counts %>%
  group_by(x, y) %>%
  summarize(total_violations = sum(violations), .groups = "drop")

ggplot() +
  geom_sf(data = brooklyn, fill = "grey90", color = NA) +
  geom_tile(
    data = heat_total,
    aes(x = x, y = y, fill = total_violations),
    width = cell_size,
    height = cell_size
  ) +
  geom_sf(data = brooklyn, fill = NA, color = "black", linewidth = 0.25) +
  scale_fill_gradient(low = "#FDD49E", high = "#8C0101") +
  labs(
    title = "Housing Maintenance Violations in Brooklyn Affordable Housing",
    fill = "Violations per\n500 sqm"
  ) +
  theme_void()
