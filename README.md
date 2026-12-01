# Business Insights — Customer Service CSAT Analysis

A data analytics case study: did introducing an agent self-assessment form actually improve
guest satisfaction (CSAT) for a retail customer service operation? Built as a technical
assessment for a Business Analyst role, using a real-world-style dataset of guest surveys and
agent self-ratings.

## Business Context

A beauty retailer ("Client ABC") introduced a self-assessment form in March 2024: after
certain interactions, agents rate their own professionalism, clarity, empathy, and
problem-solving. The hypothesis was simple — more self-awareness should lead to better agent
behavior, and better CSAT as a result.

This project tests that hypothesis directly against the data, and goes further to find the
"why" behind the scores.

## Data

Two sources, January–September 2024:
- **4,395 guest satisfaction surveys** (`csat_data.csv`) — every surveyed interaction.
- **117 agent self-assessments** (`self_audit_data.csv`) — a sample covering 35 of 85 agents.

## Approach

**SQL (DuckDB)** — a single pipeline (`business_insights_pipeline.sql`) that loads the raw
CSVs, types and cleans them, and labels every row (pre/post period, tenure bucket, agent
audit status, self-perception accuracy). The result is 3 clean tables:

| Table | Grain |
|---|---|
| `fact_csat` | One row per guest survey |
| `fact_self_audit` | One row per agent self-assessment |
| `dim_agent` | One row per agent, linking the two fact tables |

**A deliberate design decision:** an earlier version of this model used 10 additional
pre-aggregated summary tables, one per dashboard chart. It was rebuilt down to these 3 tables
after recognizing that the extra tables added complexity without adding accuracy for a
dataset of this size — and were themselves the source of a real bug (a measure that summed
already-calculated percentages instead of recalculating a weighted average). The rule applied
throughout: **SQL cleans and labels each row; Power BI's DAX measures handle all aggregation**
— which keeps a single measure correct at any level of detail, from a single topic up to the
full dataset.

**Power BI** — a 7-page interactive dashboard (`dashboard/business_insights_dashboard.pbix`)
with drill-down (topic hierarchy) and drillthrough (agent- and topic-level detail pages). See
`dashboard/POWERBI_GUIDE.md` for the model and page-by-page build notes, and
`dashboard/measures.dax` for the full DAX measure library.

**Presentation** — an executive summary (`presentation/businessInsights.pptx`) written for a
non-technical audience, leading each finding with its plain-language conclusion before any
chart or number.

## Key Findings

- **CSAT hasn't improved since the form launched.** Overall satisfaction stayed roughly flat
  (~68%) before and after the March 2024 rollout.
- **Agents are far more confident than guests actually are.** 57% of the time, an agent
  expected a satisfied guest who turned out not to be — agents almost never underestimate
  themselves.
- **Channel matters more than the form does.** Voice interactions scored 71% CSAT; every
  text-based channel (chat, email, text, social) sat around 55-57% — a 14+ point gap unrelated
  to the self-assessment hypothesis, found by continuing to explore past the original brief.
- **A few specific issues drive most dissatisfaction**, concentrated in Salon appointment
  handling and Store guest-service interactions.

## Data Limitations (documented, not hidden)

- Three survey fields (`professionalism`, `knowledge`, `understand_needs`) are blank across
  100% of the 4,395 guest surveys — verified against the raw export, not an artifact of this
  pipeline. Excluded from analysis for that reason.
- No free-text guest comment field exists in the data; the guest's contact-reason category is
  used as the closest available proxy where the brief asks about "guest comments."
- Only 35 of 85 agents have ever completed a self-assessment, which limits how confidently
  any pre/post comparison can be attributed to the form itself rather than to who was selected
  to use it.

## Tech Stack

SQL (DuckDB) · Power BI (DAX) · Power Query

## Repository Structure

```
business_insights_pipeline.sql   — the full SQL pipeline, staging to export
dashboard/
  business_insights_dashboard.pbix
  POWERBI_GUIDE.md                — model & build notes
  measures.dax                    — DAX measure library
  business_insights_theme.json    — report theme
presentation/
  businessInsights.pptx
data/
  raw/                            — source CSVs
  clean/                          — output of the SQL pipeline
```
