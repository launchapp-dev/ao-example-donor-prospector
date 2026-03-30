# Donor Prospecting & Stewardship Pipeline

A multi-agent AO workflow that manages the full donor lifecycle — from raw prospect list to personalized outreach sequences, stewardship plans, and fundraising analytics.

## Workflow Diagram

```
data/prospects.csv
       │
       ▼
┌─────────────────┐
│ ingest-prospects│  (command) Validate & normalize CSV → validated-prospects.json
└────────┬────────┘
         │
         ▼
┌─────────────────────┐
│ research-prospects  │  (prospect-researcher / Sonnet) Wealth indicators, giving
│                     │  history, affinity signals → prospect-profiles/*.json
└────────┬────────────┘
         │
         ▼
┌─────────────────┐
│ score-prospects │  (scoring-analyst / Haiku) Capacity + Likelihood + Affinity
│                 │  → scored-prospects.json (ranked)
└────────┬────────┘
         │
         ▼
┌──────────────────┐
│ assess-readiness │  (readiness-reviewer / Sonnet) Decision contract:
│                  │  ready-to-ask | needs-cultivation | disqualified
└────────┬─────────┘
         │
    ┌────┴──────────────────────────┐
    │ disqualified                  │ ready-to-ask / needs-cultivation
    ▼                               ▼
┌──────────────┐          ┌───────────────────┐
│ generate-    │◄─────────┤ generate-outreach  │  (outreach-writer / Sonnet)
│   report     │  reject  │                   │  Solicitation or cultivation
│              │          │  sequences per    │  sequence per prospect
└──────────────┘          │  prospect         │
    ▲                     └────────┬──────────┘
    │                              │
    │                              ▼
    │                   ┌──────────────────┐
    │                   │ review-outreach  │  (readiness-reviewer / Sonnet)
    │           reject  │                 │  approve | rework | reject
    └───────────────────┤                 │  (max 3 rework loops)
                        └────────┬────────┘
                                 │ approve
                                 ▼
                        ┌─────────────────────┐
                        │ plan-stewardship    │  (stewardship-coordinator / Haiku)
                        │                     │  Thank-you sequence, impact
                        │                     │  reporting, renewal strategy
                        └────────┬────────────┘
                                 │
                                 ▼
                        ┌──────────────────┐
                        │ generate-report  │  (pipeline-reporter / Haiku)
                        │                  │  Pipeline analytics, rankings,
                        │                  │  conversion metrics, next actions
                        └──────────────────┘
                                 │
                                 ▼
                        output/pipeline-report.md
```

## Quick Start

```bash
cd examples/donor-prospector
ao daemon start

# Run the full pipeline
ao workflow run full-prospecting

# Run just the weekly review (re-score + report)
ao workflow run weekly-pipeline-review

# Regenerate outreach for a ready batch
ao workflow run outreach-cycle
```

The weekly pipeline review also runs automatically every Monday at 9 AM via the built-in schedule.

## Agents

| Agent | Model | Role |
|---|---|---|
| **prospect-researcher** | claude-sonnet-4-6 | Screens wealth indicators, researches giving history and philanthropic affinity, builds detailed prospect profiles |
| **scoring-analyst** | claude-haiku-4-5 | Applies three-factor scoring rubric (capacity, likelihood, affinity) and produces ranked pipeline |
| **outreach-writer** | claude-sonnet-4-6 | Generates personalized solicitation or cultivation sequences tailored to each prospect |
| **readiness-reviewer** | claude-sonnet-4-6 | Reviews prospect readiness (ready-to-ask/needs-cultivation/disqualified) and outreach quality (approve/rework/reject) |
| **stewardship-coordinator** | claude-haiku-4-5 | Creates post-gift stewardship plans: thank-you sequences, impact reporting, renewal strategy |
| **pipeline-reporter** | claude-haiku-4-5 | Produces fundraising analytics: pipeline value, stage distribution, conversion rates, next actions |

## AO Features Demonstrated

| Feature | Where |
|---|---|
| **Multi-agent pipeline** | 6 specialized agents with distinct models and roles |
| **Decision contracts** | `assess-readiness` (ready-to-ask/needs-cultivation/disqualified) and `review-outreach` (approve/rework/reject) |
| **Phase routing** | Disqualified prospects skip directly to `generate-report`; rejected outreach skips to `generate-report` |
| **Rework loops** | `review-outreach` can loop back to `generate-outreach` up to 3 times |
| **Scheduled workflows** | `weekly-pipeline-review` runs every Monday at 9 AM |
| **Multiple workflow variants** | Full pipeline, weekly review, and focused outreach cycle |
| **Command phases** | `ingest-prospects` validates CSV input via bash script |
| **Output contracts** | Structured JSON for prospect profiles, scores, and stewardship plans |
| **Model variety** | Sonnet for research/writing/judgment; Haiku for scoring/reporting |

## Requirements

**No external API keys required** — this example uses local filesystem MCP only.

| Requirement | Details |
|---|---|
| **AO daemon** | `ao daemon start` |
| **Node.js** | For MCP server (`@modelcontextprotocol/server-filesystem`) |
| **Python 3** | For `scripts/ingest.sh` data normalization |

### MCP Servers

```yaml
# Declared in .ao/workflows/mcp-servers.yaml
filesystem:       @modelcontextprotocol/server-filesystem
sequential-thinking: @modelcontextprotocol/server-sequential-thinking
```

## Adding Your Own Prospects

Edit `data/prospects.csv` and add rows with these required fields:

| Column | Required | Values |
|---|---|---|
| `name` | Yes | Full name |
| `source` | Yes | How you found them |
| `initial_wealth_indicator` | Yes | `low` / `medium` / `high` |
| `relationship_warmth` | No | `cold` / `cool` / `warm` / `very-warm` |
| `notes` | No | Free text |
| `email` | No | Contact email |
| `city`, `state` | No | Location |

## Customizing for Your Organization

1. **Org context**: Edit `config/pipeline-config.yaml` — update `organization.name`, `mission`, and `ask_ranges`
2. **Scoring weights**: Adjust `config/scoring-rubric.yaml` — change factor weights and capacity thresholds
3. **Agent prompts**: Update `agents.yaml` system prompts to reference your org's mission and programs
4. **Templates**: Edit `templates/` to reflect your org's voice and program names

## Output Files

After running the full pipeline:

```
output/
├── outreach-sequences/          # Personalized outreach per prospect (Markdown)
├── stewardship-plans/           # Post-gift plans per prospect (JSON)
└── pipeline-report.md           # Full fundraising analytics report
```
