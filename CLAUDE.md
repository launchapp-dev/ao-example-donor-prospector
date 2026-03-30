# Donor Prospecting & Stewardship Pipeline — Project Context

## What This Project Does

This is a multi-agent AO workflow that manages the full donor lifecycle for a nonprofit
fundraising operation. It takes a raw CSV of prospects, runs them through research, scoring,
readiness assessment, outreach generation, and stewardship planning — fully automated.

## Directory Structure

```
donor-prospector/
├── .ao/workflows/          # AO workflow definitions (agents, phases, workflows, schedules)
├── config/                 # Scoring rubric and pipeline configuration
│   ├── scoring-rubric.yaml     # Three-factor scoring model (capacity/likelihood/affinity)
│   └── pipeline-config.yaml   # Org context, stage definitions, ask ranges
├── data/                   # Input and generated data
│   ├── prospects.csv           # Raw input — edit this to add new prospects
│   ├── validated-prospects.json    # (generated) Normalized prospect list
│   ├── scored-prospects.json       # (generated) Ranked and scored prospects
│   └── prospect-profiles/          # (generated) One JSON per prospect
├── templates/              # Outreach and stewardship templates for agents
├── scripts/
│   └── ingest.sh           # Validates and normalizes prospects.csv
└── output/                 # All generated outputs
    ├── outreach-sequences/     # (generated) Personalized outreach per prospect
    ├── stewardship-plans/      # (generated) Post-gift plans per prospect
    └── pipeline-report.md      # (generated) Fundraising analytics report
```

## Running the Pipeline

```bash
cd examples/donor-prospector
ao daemon start
ao workflow run full-prospecting
```

To run just the weekly review (re-score and report):
```bash
ao workflow run weekly-pipeline-review
```

To regenerate outreach for a ready batch:
```bash
ao workflow run outreach-cycle
```

## Adding New Prospects

Edit `data/prospects.csv` and add rows. Required columns:
- `name`: Full name
- `source`: How you found them (Alumni Database, Peer Referral, etc.)
- `initial_wealth_indicator`: low | medium | high

Then run the full pipeline or `ingest-prospects` phase to re-validate.

## Scoring Model

Composite score = (capacity × 0.4) + (likelihood × 0.4) + (affinity × 0.2)

Thresholds (from config/scoring-rubric.yaml):
- ≥ 60 → ready-to-ask
- 30-59 → needs-cultivation
- < 30 → disqualified

## Key Design Decisions

1. **Research and scoring are separate agents** — Research (Sonnet) is creative and depth-heavy;
   scoring (Haiku) is formulaic and fast. Keeping them separate prevents creative bias from
   inflating scores.

2. **Readiness reviewer is also outreach reviewer** — Strategic consistency. The same agent
   that decides a prospect is ready to ask should validate the ask message quality.

3. **Three-verdict readiness contract** — `ready-to-ask` vs `needs-cultivation` produces
   fundamentally different outreach sequences. This must be an explicit decision, not inferred
   from a score threshold.

4. **Stewardship is a pipeline phase** — Most systems treat stewardship as an afterthought.
   Including it ensures the full donor lifecycle is managed, not just acquisition.

5. **Weekly scheduled review** — Donor pipelines are living. Prospects warm and cool.
   The weekly re-score keeps the pipeline current without manual intervention.

## Agent Models

- **prospect-researcher**: claude-sonnet-4-6 — Deep, nuanced profile building
- **scoring-analyst**: claude-haiku-4-5 — Fast, consistent rubric application
- **outreach-writer**: claude-sonnet-4-6 — High-quality personalized writing
- **readiness-reviewer**: claude-sonnet-4-6 — Judgment-heavy decision making
- **stewardship-coordinator**: claude-haiku-4-5 — Structured plan generation
- **pipeline-reporter**: claude-haiku-4-5 — Analytics and reporting

## Organization Context

This example is pre-configured for "Meridian Foundation" (arts education, youth development).
To adapt for your organization, edit:
- `config/pipeline-config.yaml` — org name, mission, causes, ask ranges
- Agent system prompts in `.ao/workflows/agents.yaml` — update mission references
- Templates in `templates/` — update organization name and program names
