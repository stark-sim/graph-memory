# Graph Memory

A Bayesian graph-backed memory system for AI coding agents, powered by SQLite + FTS5.

This skill upgrades the classic "Memory Bank" pattern into a structured, evidence-based memory graph where beliefs carry confidence, evidence supports or contradicts beliefs, and conflicts trigger structured revision rather than silent overwrite.

## Features

- **SQLite + FTS5 source of truth**: Typed nodes, relational edges, full-text search, ACID updates.
- **Bayesian belief updating**: Every belief/hypothesis/claim has a confidence score derived from linked evidence.
- **Conflict resolution workflow**: When strong evidence contradicts a belief, create revisions, supersede old beliefs, or reject them — while preserving history.
- **Human-readable blueprint**: `graph-memory/blueprint.md` remains the curated project narrative.
- **Markdown export views**: `active.md`, `progress.md`, `systemPatterns.md`, etc. are generated from the graph.
- **Cross-project learning**: Reusable patterns can be shared across projects via a `global` namespace.
- **Motivation handoff**: The companion `motivation-analysis` skill decides why
  work should happen; Graph Memory persists the result and later commit evidence.

## Installation

### Via `npx skills` (recommended)

Works with Claude Code, Cursor, Codex, Kimi Code, and any agent that supports the open `SKILL.md` format:

```bash
npx skills add stark-sim/graph-memory --full-depth
```

`--full-depth` discovers both `graph-memory` and `motivation-analysis`. Add `-g`
for a global install, or select them explicitly:

```bash
npx skills add stark-sim/graph-memory --full-depth \
  --skill graph-memory motivation-analysis -g -a codex -y
```

### Manual

1. Clone or download this repository.
2. Place the contents into your project's skill directory or agent skill path.
3. Ensure `SKILL.md` is discoverable by your agent.
4. Inject the protocol from `templates/rules-protocol.md` into your agent's rules file (`CLAUDE.md`, `AGENTS.md`, `.cursorrules`, etc.).

### Quick Setup

Once the skill is loaded, tell your agent:

```
set up graph memory
```

The agent will:
1. Create `graph-memory/` in your project root.
2. Initialize `graph-memory/graph.db` with nodes/edges/FTS5 tables.
3. Create `graph-memory/RULES.md` and `graph-memory/blueprint.md`.
4. Inject the memory protocol into your agent's rules file.

## Project Structure

```
graph-memory/
├── README.md              # This file
├── SKILL.md               # Skill definition and workflows
├── skills/
│   └── motivation-analysis/
│       └── SKILL.md       # Independent pre-action reasoning skill
├── references/
│   ├── schema.sql         # Canonical SQLite schema
│   └── maintenance.md     # Export, integrity, prune, and migration details
├── templates/
│   ├── RULES.md           # Immutable memory system rules
│   ├── rules-protocol.md  # Protocol to inject into agent rules files
│   └── blueprint.md       # Template for project blueprint
```

After setup, your project will have:

```
project-root/
├── graph-memory/
│   ├── RULES.md           # Immutable (do not modify)
│   ├── blueprint.md       # Human-readable project blueprint
│   ├── active.md          # Generated export of active context
│   ├── progress.md        # Generated export of progress timeline
│   ├── graph.db           # SQLite source of truth
│   └── ...
```

## Core Concepts

### Work Lifecycle

For non-trivial work:

1. `motivation-analysis` produces a verdict and acceptance criteria.
2. Graph Memory persists `task`, `decision`, and their governing/dependency edges.
3. Implementation proceeds only after the graph write is verified.
4. Verification and the relevant Git commit become linked `evidence` before
   the next task node starts.

### Node Types

- `belief` — held conclusion with confidence and evidence
- `hypothesis` — tentative belief awaiting evidence
- `evidence` — observation, experiment, or data point
- `claim` — asserted statement (not yet validated)
- `assumption` — explicit premise
- `decision` — architectural or product decision
- `revision` — record of belief change
- `uncertainty` — known unknown
- ...and more (see `SKILL.md` for full taxonomy)

### Edge Types

- `SUPPORTS` / `CONFIRMS` — evidence supports a belief
- `CONTRADICTS` / `REFUTES` — evidence opposes a belief
- `QUESTIONS` — raises doubt
- `SUPERSEDES` / `REPLACED_BY` — belief replacement
- `INCONSISTENT_WITH` — mutual exclusion
- `BASED_ON`, `ASSUMES`, `IMPLIES`, `PART_OF`, `DEPENDS_ON`...

### Belief Confidence

Confidence is derived from evidence weights using a sigmoid-style update:

```
confidence = 1 / (1 + exp(-(for_weight - against_weight)))
```

| Confidence | Status | Action |
|------------|--------|--------|
| > 0.75 | `held` | Keep and use |
| 0.4 – 0.75 | `questioned` | Flag for more evidence |
| < 0.4 | `rejected` / `revised` | Revise or supersede |

## Commands

Once the protocol is injected, your agent responds to:

- `"graph memory status"` — show current state
- `"update memory"` / `"refresh memory"` — update from current project state
- `"export memory"` — regenerate markdown views
- `"prune memory"` — decay importance and consolidate
- `"new evidence"` / `"revise belief"` — run conflict resolution

## Why Not Just Use Memory Bank?

Memory Bank is excellent for human-readable, flat project context. Graph Memory solves problems that flat files struggle with:

- **Relationships**: a decision can belong to multiple projects/components.
- **Revision history**: old beliefs are preserved when superseded.
- **Evidence tracking**: beliefs are linked to the evidence that supports or contradicts them.
- **Scalability**: SQLite handles millions of nodes; markdown files do not.
- **Cross-project reuse**: reusable patterns can be linked across projects.

## License

MIT
