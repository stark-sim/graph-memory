# Graph Memory Protocol

This project uses a **Bayesian graph-backed memory system** in `graph-memory/`:

- **Source of truth:** `graph-memory/graph.db` (SQLite + FTS5 + graph).
- **Human-readable blueprint:** `graph-memory/blueprint.md` — read this first every session.
- **Exported views:** `graph-memory/active.md`, `graph-memory/progress.md`, etc.

## Core Idea

Memories are beliefs with confidence. Evidence supports or contradicts beliefs. When evidence strongly conflicts with an existing belief, revise or supersede the belief — don't silently overwrite it.

## At Session Start

1. Read `graph-memory/blueprint.md`.
2. Read `graph-memory/active.md` and `graph-memory/progress.md` if they exist.
3. Query `graph-memory/graph.db` for active-layer nodes if you need deeper context.
4. Pay special attention to `questioned` or `revised` beliefs.

## During Work

1. Before non-trivial work, use `motivation-analysis`.
2. Before implementation, persist its result as an active `task` plus a
   `decision PART_OF task`; link the methodology as
   `preference GOVERNS decision` and verify the rows exist.
3. After each independently verified task node and relevant Git commit, create
   an `evidence` node whose `source` identifies the commit or deployed revision.
   Link it to the task or decision, update status, and export the views before
   moving to the next node.
4. Capture other important observations as `evidence` nodes and link them to beliefs/claims/decisions:
   - Strong agreement → `CONFIRMS` or `SUPPORTS`
   - Disagreement → `CONTRADICTS` or `REFUTES`
   - Raises doubt → `QUESTIONS`
5. When new evidence conflicts with an existing belief:
   - Recompute confidence from cumulative evidence weights.
   - If confidence drops significantly, mark the belief `questioned` or create a `revision`.
   - If the belief is overturned, create a new belief with a `SUPERSEDES` edge and mark the old one `rejected`.
6. Prefer marking old nodes as `superseded` with a `REPLACED_BY` edge rather than deleting them.

## Memory Commands

When the user says any of these, invoke the `graph-memory` skill:
- "memory bank status" / "graph memory status"
- "update memory" / "refresh memory"
- "export memory" / "regenerate markdown"
- "prune memory" / "archive old memory"
- "new evidence" / "this contradicts" / "revise belief" / "belief conflict"

## Rules

- NEVER modify `graph-memory/RULES.md`.
- NEVER write secrets (API keys, tokens, passwords) to memory files or `graph.db`.
- Keep `blueprint.md` concise; update it only when project scope changes.
- Treat `belief`, `hypothesis`, and `claim` nodes as provisional; update confidence when evidence changes.
- Every `evidence` node must link to at least one task, belief, claim, or decision.
- `GOVERNS` points from a `preference` to the `decision` or `task` it governs.
- When strong evidence contradicts a belief, create a `revision` or `SUPERSEDES` relationship.
- Use date stamps and source attribution for progress entries.
