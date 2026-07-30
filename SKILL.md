---
name: graph-memory
description: Use when a project needs cross-session progress recovery, durable task or decision history, motivation-analysis persistence, commit and verification evidence, belief revision, or Graph Memory setup, status, update, export, migration, or maintenance.
---

# Graph Memory

## Purpose

Preserve work as a queryable evidence graph: what is being done, why it was
chosen, what proved it, and what later revised it.

Graph Memory owns persistence and recovery. `motivation-analysis` owns
pre-action reasoning. Git owns source history. Keep these responsibilities
separate and connect them with explicit nodes, edges, and commit sources.

## Source Of Truth

- Write agent-managed state to `graph-memory/graph.db` first.
- Treat Markdown files as exported views, except human-curated `blueprint.md`.
- Read `blueprint.md`, `active.md`, and recent `progress.md` at session start.
- Never store passwords, tokens, private keys, or credential-bearing config.
- Never rewrite `graph-memory/RULES.md` after setup.

## Work Lifecycle

### 1. Recover

Before resuming substantial work:

1. Read the blueprint and exported active/progress views.
2. Query open tasks, decisions, risks, blockers, and recent evidence.
3. Reconcile the graph with `git status` and recent commits.

### 2. Prepare

**REQUIRED SUB-SKILL:** Use `motivation-analysis` before non-trivial work.

When Graph Memory exists or agent rules require it, persist the accepted or
rejected analysis before implementation in one transaction:

1. Create or update an active `task`.
2. Create a `decision` containing the analysis and verdict.
3. Link `decision PART_OF task`.
4. Ensure one methodology `preference` exists, then link
   `preference GOVERNS decision`.
5. Add `DEPENDS_ON`, `BLOCKS`, or `LEADS_TO` edges discovered by the analysis.
6. Query the inserted nodes and edges. Do not start implementation until they
   exist.

For a rejected proposal, keep the decision with `VERDICT: REJECT`; close the
task so the same idea is not repeatedly rediscovered.

### 3. Checkpoint

After each independently verified task node, update memory before moving on:

1. Create an `evidence` node containing the exact verification command and
   result.
2. Set `source` to the relevant commit (`<repo>@<sha>`), deployed revision,
   artifact, or URL.
3. Link evidence to the task or decision with `SUPPORTS` or `CONFIRMS`.
4. Update task status and blockers.
5. Export active/progress views.

When graph files live in the same Git repository, first commit the
implementation, then record that SHA in Graph Memory and make a small follow-up
memory commit. The memory-only commit does not need to cite itself.

Do not wait until the end of a large batch. One verified task node and its Git
commit form one progress checkpoint.

### 4. Revise

Treat beliefs and decisions as provisional:

- Link mild support with `SUPPORTS`; strong support with `CONFIRMS`.
- Link doubt with `QUESTIONS`, disagreement with `CONTRADICTS`, and decisive
  disproof with `REFUTES`.
- When evidence changes the conclusion, create a `revision` and a replacement
  belief or decision. Link `new SUPERSEDES old`, set old to `superseded`, and
  keep the history.

## Data Contract

| Need | Representation |
|---|---|
| Current work | `task`, layer `active` |
| Motivation and verdict | `decision PART_OF task` |
| Method applied | `preference GOVERNS decision` |
| Assumption | `decision ASSUMES assumption` |
| Ordering or dependency | `DEPENDS_ON`, `BLOCKS`, `LEADS_TO` |
| Test, observation, commit | `evidence` linked to task/decision/belief |
| Changed conclusion | `revision`, `SUPERSEDES`, `REPLACED_BY` |
| Reusable cross-project lesson | blueprint node in project `global` |

Use stable IDs. Set `importance`, `confidence`, `status`, and `source`
explicitly for decisions, beliefs, evidence, and active tasks. Evidence must
never float without an evidence edge.

## Operations

### Setup

1. Confirm the target project and whether Graph Memory is wanted.
2. Create `graph-memory/graph.db` from `references/schema.sql`.
3. Create `RULES.md` and `blueprint.md` from `templates/`.
4. Add `templates/rules-protocol.md` to the project's agent rules.
5. Seed only verified project facts and validate the schema.

Do not initialize Graph Memory merely because `motivation-analysis` ran.

### Status And Read

Read blueprint first, then query open active nodes and recent progress. Search
`node_search` only when direct task or project queries are insufficient.

### Update

Propose a concise human-readable graph diff for major changes. Use a
transaction, verify affected rows, and export Markdown views. Routine progress
and commit evidence required by project rules may be recorded without a new
approval unless it introduces a material decision.

### Export And Maintenance

Regenerate `active.md` and `progress.md` after meaningful updates. Read
`references/maintenance.md` only for export queries, conflict reconciliation,
pruning, archival, or migration.

## Rules

1. Preserve history through supersession; do not silently overwrite beliefs.
2. Link every evidence node to what it supports, questions, or refutes.
3. Use transactions for related writes and verify them before continuing.
4. Keep `blueprint.md` concise and update scope only with user approval.
5. Keep secrets in the local inventory, never in Graph Memory.
6. Record verified task checkpoints and their commits promptly, not as a large
   end-of-session batch.
