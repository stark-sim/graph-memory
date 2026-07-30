# Graph Memory Rules

> This file is immutable after creation. It defines how agents interact with the graph memory system.

## Source of Truth

- `graph-memory/graph.db` is the writable source of truth for all memory nodes and edges.
- `graph-memory/blueprint.md` is the human-readable project blueprint.
- All other `.md` files in `graph-memory/` are generated export views from `graph.db`.

## Bayesian Memory Principle

No memory is absolute. Every `belief`, `hypothesis`, and `claim` is provisional and must be linked to evidence. Confidence is updated as evidence accumulates. When strong evidence contradicts an existing belief, the belief must be revised, superseded, or rejected — never silently overwritten.

## What to Remember

- Project scope, goals, and constraints
- Architecture and design decisions
- Beliefs and hypotheses with their evidence trails
- Active tasks, decisions, risks, and blockers
- Completed milestones and lessons learned
- User preferences and conventions
- Reusable patterns that may apply to other projects

## What NOT to Remember

- API keys, tokens, passwords, or any secrets
- Large raw logs or stack traces (summarize instead)
- Duplicate information (merge or reference instead)
- Transient debugging steps with no lasting value
- Un-evidenced opinions presented as facts

## Memory Layers

| Layer | Lifecycle | Examples |
|-------|-----------|----------|
| **active** | Hours to days | Current task, open decision, active risk, newly gathered evidence |
| **progress** | Days to weeks | Session summary, completed feature, lesson, belief revision |
| **blueprint** | Months to years | Project vision, architecture, reusable pattern, well-established belief |

## Node Types

Use these types consistently:

- `project` — project root node
- `blueprint` — high-level design or goal
- `decision` — an architectural or product decision
- `fact` — a stable, observed fact
- `belief` — a held conclusion with confidence and evidence
- `hypothesis` — a tentative belief awaiting evidence
- `evidence` — an observation, experiment, measurement, or data point
- `claim` — an asserted statement (not yet validated)
- `assumption` — an explicit premise taken as given
- `lesson` — something learned from experience
- `preference` — user preference or convention
- `task` — a unit of work
- `session` — a work session
- `component` — a system component, module, or service
- `api` — an internal or external API
- `risk` — a known risk or blocker
- `dependency` — a package, service, or system dependency
- `revision` — a record of belief change
- `uncertainty` — a known unknown

## Edge Types

- `PART_OF` — composition
- `DEPENDS_ON` — dependency
- `SUPPORTS` — evidence supports a belief (increases confidence)
- `CONTRADICTS` — evidence weakens a belief (decreases confidence)
- `CONFIRMS` — strong support from high-quality evidence
- `REFUTES` — strong contradiction, may trigger rejection
- `BASED_ON` — belief is based on this evidence
- `ASSUMES` — belief relies on this assumption
- `IMPLIES` — logical implication
- `UPDATES` — new belief refines old belief
- `SUPERSEDES` — new belief replaces old belief
- `REPLACED_BY` — old belief is replaced by new belief
- `INCONSISTENT_WITH` — two beliefs cannot both be true
- `QUESTIONS` — raises doubt without fully contradicting
- `SIMILAR_TO` — analogy or related pattern
- `LEADS_TO` — causality or sequence
- `ADAPTS_FROM` — cross-project reuse
- `BLOCKS` — blocker relationship
- `RELATES_TO` — generic association
- `GOVERNS` — methodology `preference` governs a `decision` or `task`

## Belief Confidence Scoring

Confidence is derived from evidence weights. Use a sigmoid-style update:

```
confidence = 1 / (1 + exp(-(for_weight - against_weight)))
```

Guidelines:

| Confidence | Status | Action |
|------------|--------|--------|
| > 0.75 | `held` | Keep and use |
| 0.4 – 0.75 | `questioned` | Flag for more evidence |
| < 0.4 | `rejected` / `revised` | Revise or supersede |

## Update Rules

1. Prefer updating a node to creating a duplicate.
2. When information changes, mark old nodes as `superseded` via a `REPLACED_BY` edge and create a `revision` node.
3. Always link new nodes to existing relevant nodes.
4. Every `belief`, `hypothesis`, and `claim` must be linked to `evidence` with `SUPPORTS`, `CONTRADICTS`, `CONFIRMS`, `REFUTES`, or `QUESTIONS`.
5. When evidence conflicts with a belief, recompute confidence and decide: keep, question, revise, or reject.
6. Update `updated_at` when modifying a node.
7. Regenerate markdown export views after meaningful changes.
8. Run prune/consolidate when the database grows large or stale.
9. Run Bayesian consolidation periodically to recompute belief confidence from evidence.
10. Before non-trivial implementation, persist the `motivation-analysis`
    result as `decision PART_OF task` and link
    `preference GOVERNS decision`.
11. After each independently verified task node and relevant Git commit, add
    linked evidence with the commit or deployed revision as `source`.
