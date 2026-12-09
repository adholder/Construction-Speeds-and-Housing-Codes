# Construction Speeds and Housing Codes for Brooklyn Affordable Housing
## Introduction
New York City is arguably the most popular city in the world. Everyone wants to live here. The city can only hold so many people but that does not stop real estate developers from trying to cram as many people as possible into apartment buildings, as fast as they can arrive here. NYC’s Mandatory Inclusionary Housing rule states that any new building with 10 or more units must have a share of those units deemed affordable. To meet the city’s growing demand, more and more of these buildings are being constructed all over the city, in areas previously seen as undesirable, especially in the “outerboroughs.” This study compares the time it took for these buildings to be constructed to how many housing codes they have violated, focusing on one of the fastest-growing and most popular boroughs, Brooklyn.

## Methodology

### Research Question 
Does a new apartment building’s completion time have an impact on how many housing maintenance codes it violates?

### Hypotheses
**Null Hypothesis (H<sub>0</sub>)**: Building construction speed has no relationship to housing maintenance code violations<br>**Alternative Hypothesis (H<sub>A</sub>)**: Building construction speed has an indirect relationship to housing maintenance code violations

### Sourcing
I am using two datasets curated by the NYC Department of Housing Preservation & Development (HPD), hosted on the NYC Open Data portal: [Housing Maintenance Code Violations](https://data.cityofnewyork.us/Housing-Development/Housing-Maintenance-Code-Violations/wvxf-dwi5/about_data) and [Affordable Housing Production by Building](https://data.cityofnewyork.us/Housing-Development/Affordable-Housing-Production-by-Building/hg8x-zxpr/about_data). I took time to read the data dictionaries for both to understand more about the process and which fields to focus on. <br><br>_Find the cleaned files for the Housing Maintenance Code Violations in [this folder](https://drive.google.com/drive/folders/1gY9ThekRk7OwHpcPKOXslWE4wlYI_S9n?usp=sharing)._

### Cleaning
In the Affordable Housing Production by Building dataset, I focused on records where:
- “Project Completion Date” is not null
- “Reporting Construction Type” is “New Construction”
- “Project Name” is not “CONFIDENTIAL”.

<br>

In the Housing Maintenance Codes Violations dataset, I focused on records where: 
- “Borough” is “Brooklyn”
- “Class” is not “I”
- “Certified Date” is not null.
<br>
Because these datasets are owned by the same agency, they used many similar fields, most importantly, the **Building ID**, that I used to join the two.
<br>

## Analysis
After cleaning the data, my analysis comprised of 1,329 buildings. I measured the duration of these buildings’ construction from their start date to completion date and expressed it in 30-day months, to make it easier to absorb than only counting days. 

<br>

The histogram gave me a sense of how much completion times varied. The median was 17.23 months, which is indicated by the vertical abline. The most common range was about five to ten months, with a right-skewed distribution, and a few durations around 120 months. 

<br>

In the scatterplot, to my surprise, many buildings had low violation counts across a wide range of durations. I used a simple linear regression to test that relationship. Each 30 day increment of project duration was associated with about 0.113 more qualifying violations per building (p = 0.0000353). The model’s R² was about 0.013, meaning that duration explained less than 1.3% of the variation in violation counts.

<br>

Because the outcome was a count, I also fit a Poisson regression. In this model, each increment of 30 days was associated with about 1.62% more expected violations per building (95% CI 0.88% to 2.37%, p = 0.000060), very close to the full-sample estimate of 1.68%.

## Conclusion and Limitations
Both models led me to reject the null hypothesis of no association at the 0.05 level; the direction was the opposite of what I expected. Buildings with longer completion times tend to have slightly more violations.

<br>

There was one major outlier in this dataset that originally skewed my results even more. 560 Winthrop Street had a whopping 507 violations against it. I removed it so my results here could be a bit more accurate but I’d like to do some more digging to find out exactly what happened there. 

<br>

I also hadn’t realized that so many of the buildings were listed as “confidential.” I really would have liked to include more buildings here but those had no data on them, so I had to exclude those as well. 

<br>

The datasets used in this study only included buildings from about 2012 onward, so there are still many buildings with affordable units allocated throughout Brooklyn that were constructed prior to that year that were not included.
