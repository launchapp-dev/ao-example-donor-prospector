# Donor Prospecting & Stewardship Pipeline

## Overview

A multi-agent fundraising pipeline that takes raw prospect lists and transforms them into prioritized, cultivation-ready donor profiles with personalized outreach sequences. The pipeline screens wealth indicators, researches philanthropic history and affinity, scores prospect readiness, generates tailored solicitation strategies, and manages post-gift stewardship — producing analytics reports on the full fundraising funnel.

**Vertical:** Nonprofit Fundraising
**Key AO Features:** Multi-agent pipeline, decision contracts, scheduled workflows, phase routing with rework loops, output contracts

---

## Agents

| Agent | Model | Role |
|---|---|---|
| **prospect-researcher** | claude-sonnet-4-6 | Screens wealth indicators, researches giving history, builds prospect profiles |
| **scoring-analyst** | claude-haiku-4-5 | Scores prospects on likelihood, capacity, and affinity; ranks pipeline |
| **outreach-writer** | claude-sonnet-4-6 | Generates personalized cultivation and solicitation sequences |
| **readiness-reviewer** | claude-sonnet-4-6 | Reviews prospect readiness — decides ready-to-ask, needs-cultivation, or disqualified |
| **stewardship-coordinator** | claude-haiku-4-5 | Manages post-gift touchpoints, thank-you sequences, impact reports |
| **pipeline-reporter** | claude-haiku-4-5 | Produces fundraising analytics: conversion rates, pipeline value, stage distribution |

---

## Phase Pipeline

### Phase 1: `ingest-prospects`
- **Mode:** command
- **What:** Validates and normalizes the raw prospect list from `data/prospects.csv`. Checks required fields (name, source, initial wealth indicator) and writes `data/validated-prospects.json`.
- **Script:** `scripts/ingest.sh`

### Phase 2: `research-prospects`
- **Mode:** agent
- **Agent:** prospect-researcher
- **What:** For each validated prospect, researches wealth indicators (real estate, business ownership, stock holdings), philanthropic history (past gifts, board memberships, foundation affiliations), and affinity signals (event attendance, alumni status, cause alignment). Writes structured profiles to `data/prospect-profiles/`.
- **MCP:** filesystem, sequential-thinking
- **Writes:** `data/prospect-profiles/<name>.json` per prospect

### Phase 3: `score-prospects`
- **Mode:** agent
- **Agent:** scoring-analyst
- **What:** Reads prospect profiles and applies scoring rubric from `config/scoring-rubric.yaml`. Produces a ranked list with scores for: capacity (0-100), likelihood (0-100), affinity (0-100), and composite score. Writes `data/scored-prospects.json`.
- **MCP:** filesystem
- **Writes:** `data/scored-prospects.json`

### Phase 4: `assess-readiness`
- **Mode:** agent
- **Agent:** readiness-reviewer
- **What:** Reviews each scored prospect and renders a verdict on pipeline stage.
- **Decision Contract:**
  - `verdict`: `ready-to-ask` | `needs-cultivation` | `disqualified`
  - `reasoning`: Evidence-based explanation
  - `prospects`: Array of `{ name, verdict, reasoning, recommended_ask_amount }` for each prospect
- **Routing:**
  - `ready-to-ask` — advance to outreach generation
  - `needs-cultivation` — advance (cultivation sequence instead of solicitation)
  - `disqualified` — skip to reporting

### Phase 5: `generate-outreach`
- **Mode:** agent
- **Agent:** outreach-writer
- **What:** For each prospect, generates a multi-touch outreach sequence based on their readiness stage. Ready-to-ask prospects get a solicitation sequence (warm-up, ask, follow-up). Needs-cultivation prospects get a cultivation sequence (engagement, deepening, qualifying). Reads templates from `templates/` and personalizes based on prospect profile and affinity signals.
- **MCP:** filesystem, sequential-thinking
- **Writes:** `output/outreach-sequences/<name>.md` per prospect

### Phase 6: `review-outreach`
- **Mode:** agent
- **Agent:** readiness-reviewer
- **What:** Reviews generated outreach sequences for tone, personalization quality, and strategic alignment with donor profile.
- **Decision Contract:**
  - `verdict`: `approve` | `rework` | `reject`
  - `reasoning`: Specific feedback on what to fix
- **Routing:**
  - `approve` — advance to stewardship planning
  - `rework` — loop back to `generate-outreach` (max 3 attempts)
  - `reject` — skip to reporting

### Phase 7: `plan-stewardship`
- **Mode:** agent
- **Agent:** stewardship-coordinator
- **What:** For each approved prospect, creates a stewardship plan: thank-you timing, impact report schedule, recognition preferences, renewal strategy, and cultivation calendar. Writes to `output/stewardship-plans/`.
- **MCP:** filesystem
- **Writes:** `output/stewardship-plans/<name>.json`

### Phase 8: `generate-report`
- **Mode:** agent
- **Agent:** pipeline-reporter
- **What:** Produces a comprehensive fundraising analytics report: prospect pipeline summary, stage distribution, total pipeline value, conversion projections, top prospects, and recommended next actions. Reads all pipeline data and writes `output/pipeline-report.md`.
- **MCP:** filesystem
- **Writes:** `output/pipeline-report.md`

---

## Workflows

### 1. `full-prospecting` (default)
Full end-to-end pipeline from raw prospects to stewardship plans and analytics.

```
ingest-prospects
  -> research-prospects
  -> score-prospects
  -> assess-readiness
     [disqualified -> generate-report]
  -> generate-outreach
  -> review-outreach
     [rework -> generate-outreach, max 3]
     [reject -> generate-report]
  -> plan-stewardship
  -> generate-report
```

### 2. `weekly-pipeline-review`
Scheduled weekly — re-scores existing prospects, updates readiness, refreshes outreach for stale sequences, and produces updated analytics.

```
score-prospects
  -> assess-readiness
  -> generate-report
```

### 3. `outreach-cycle`
Focused workflow for generating and reviewing outreach for a batch of ready prospects.

```
generate-outreach
  -> review-outreach
     [rework -> generate-outreach, max 3]
  -> plan-stewardship
```

---

## Schedules

| Schedule | Cron | Workflow | Purpose |
|---|---|---|---|
| `weekly-review` | `0 9 * * 1` | weekly-pipeline-review | Monday 9 AM — re-score and report on pipeline health |

---

## MCP Servers

| Server | Purpose |
|---|---|
| `filesystem` | Read/write prospect data, profiles, outreach sequences, reports |
| `sequential-thinking` | Structured reasoning for prospect research and outreach personalization |

---

## Directory Structure

```
examples/donor-prospector/
├── .ao/workflows/
│   ├── agents.yaml
│   ├── phases.yaml
│   ├── workflows.yaml
│   ├── schedules.yaml
│   └── mcp-servers.yaml
├── config/
│   ├── scoring-rubric.yaml          # Capacity/likelihood/affinity weights and thresholds
│   └── pipeline-config.yaml         # Stage definitions, ask ranges, cultivation timeline
├── data/
│   ├── prospects.csv                # Raw input: prospect names, sources, initial indicators
│   ├── validated-prospects.json     # (generated) Normalized prospect list
│   ├── scored-prospects.json        # (generated) Ranked and scored prospects
│   └── prospect-profiles/           # (generated) One JSON per prospect
├── templates/
│   ├── solicitation-sequence.md     # Template for ready-to-ask outreach
│   ├── cultivation-sequence.md      # Template for needs-cultivation outreach
│   └── thank-you-letter.md          # Template for stewardship thank-you
├── scripts/
│   └── ingest.sh                    # Validates and normalizes prospects.csv
├── output/
│   ├── outreach-sequences/          # (generated) Personalized outreach per prospect
│   ├── stewardship-plans/           # (generated) Post-gift plans per prospect
│   └── pipeline-report.md           # (generated) Fundraising analytics
├── PLAN.md
├── CLAUDE.md
└── README.md
```

---

## Features Demonstrated

- [x] **Multi-agent pipeline** — 6 specialized agents with distinct models and roles
- [x] **Decision contracts** — Readiness assessment (ready-to-ask/needs-cultivation/disqualified) and outreach review (approve/rework/reject)
- [x] **Phase routing** — Disqualified prospects skip to reporting; rejected outreach skips to reporting
- [x] **Rework loops** — Outreach review can loop back up to 3 times
- [x] **Scheduled workflows** — Weekly pipeline review on Monday mornings
- [x] **Multiple workflow variants** — Full pipeline, weekly review, and focused outreach cycle
- [x] **Output contracts** — Structured JSON profiles, scored rankings, stewardship plans
- [x] **Command phases** — Data ingestion via bash script
- [x] **Model variety** — Sonnet for research/writing, Haiku for scoring/reporting

---

## Design Decisions

1. **Separate research and scoring agents**: Research is creative and benefits from Sonnet's depth; scoring is formulaic and fast on Haiku.
2. **Readiness reviewer doubles as outreach reviewer**: Same agent ensures strategic consistency between prospect assessment and outreach quality.
3. **Three-verdict readiness contract**: `ready-to-ask` vs `needs-cultivation` produces fundamentally different outreach sequences — the decision must be explicit, not implicit in scoring thresholds.
4. **Stewardship as a pipeline phase**: Most fundraising tools treat stewardship as an afterthought. Including it in the pipeline demonstrates AO managing the full donor lifecycle, not just acquisition.
5. **Weekly scheduled review**: Donor pipelines are living — prospects warm up and cool down. The scheduled re-scoring keeps the pipeline current without manual intervention.
