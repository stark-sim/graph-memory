---
name: graph-memory
description: Set up and manage a Bayesian Graph Memory system backed by SQLite + FTS5 for AI coding agents. Beliefs carry confidence, evidence supports or contradicts beliefs, and conflicts trigger structured revision. Includes Markdown export views and a human-readable project blueprint. Upgrades the Memory Bank pattern with graph relationships, evidence-based belief updating, scalable structured storage, and cross-project learning while preserving file-based readability. Use when the user mentions memory bank, graph memory, Bayesian memory, belief revision, evidence tracking, SQLite memory, project blueprint, cross-session context, or upgrading from flat markdown memory.
---

# Graph Memory with SQLite

## Overview

This skill upgrades the proven **Memory Bank** pattern into a **graph-backed memory system**:

- **SQLite + FTS5** is the source of truth: typed nodes, relational edges, full-text search, ACID updates.
- **Markdown files** are human-readable **export views**, especially `graph-memory/blueprint.md` for the project-level blueprint.
- **Graph structure** captures relationships, history, and cross-project analogies that flat files cannot express.

It keeps everything that made Memory Bank work — cross-session continuity, agent-agnostic rules, human-readable project context — while solving flat-file limits: duplication, stale copies, hard cross-references, and unbounded growth.

---

## What We Keep from Memory Bank

| Memory Bank Strength | How It Survives Here |
|---------------------|----------------------|
| Cross-session continuity | Agent reads `graph-memory/` + queries `graph-memory/graph.db` at session start |
| Agent-agnostic protocol | Injects a Graph Memory protocol into `CLAUDE.md` / `AGENTS.md` / `.cursorrules` etc. |
| Layered context (active / progress / blueprint) | Becomes explicit memory `layer` attributes on graph nodes |
| Human-readable project docs | `blueprint.md` and optional exported views are still markdown |
| No secrets in memory | Hard rule: never write keys/tokens/passwords to memory files or DB |
| User confirmation on writes | Setup and major updates still require approval |
| `RULES.md` immutability | `graph-memory/RULES.md` remains immutable after creation |
| Date stamps for temporal entries | Every node/edge carries `created_at` and `updated_at` |

---

## Bayesian Memory Philosophy

Graph Memory treats memory as **beliefs with confidence**, not facts carved in stone. Every node has a `confidence` score and tracks `evidence_for` / `evidence_against`. When new evidence arrives:

1. **Attach it** to relevant beliefs with `SUPPORTS`, `CONTRADICTS`, `CONFIRMS`, `REFUTES`, or `QUESTIONS` edges.
2. **Recompute confidence** based on cumulative evidence weight.
3. **Decide the impact**:
   - If confidence stays high → keep the belief, note the supporting evidence.
   - If confidence drops → mark the belief as `questioned`.
   - If strong contradictory evidence accumulates → create a `revision` node and a new, updated belief that `SUPERSEDES` the old one.
   - If the old belief is clearly wrong → mark it `rejected`.

This prevents two common failures:
- **Never revising**: continuing to act on outdated "facts" because they were recorded once.
- **Chaotic overwriting**: flipping beliefs on every minor contradiction without tracking the reasoning.

**Key principle:** A memory's strength comes from the quality and quantity of its evidence links, not from how recently it was written.

---

## Belief Lifecycle

```
hypothesis ──evidence──► belief (held)
                            │
              ┌─────────────┼─────────────┐
              ▼             ▼             ▼
         confirmed     questioned      refuted
              │             │             │
              ▼             ▼             ▼
          stronger      revised      rejected
          belief        belief        (kept for history)
```

| Stage | Status | Meaning |
|-------|--------|---------|
| `hypothesis` | open | A tentative belief awaiting evidence |
| `held` | held | A belief with sufficient supporting evidence |
| `questioned` | questioned | Evidence is mixed or confidence dropped below threshold |
| `revised` | revised | A new belief has superseded this one |
| `rejected` | rejected | Strong evidence shows this belief is wrong |
| `superseded` | superseded | Replaced by a newer, better belief |

---

## Architecture

```
project-root/
├── graph-memory/
│   ├── RULES.md              # Immutable memory system rules (unchanged)
│   ├── blueprint.md          # Human-readable project blueprint (REQUIRED)
│   ├── active.md             # Exported view of active-layer nodes
│   ├── progress.md           # Exported view of progress-layer timeline
│   ├── systemPatterns.md     # Exported view of architecture decisions
│   ├── techContext.md        # Exported view of tech stack nodes
│   ├── productContext.md     # Exported view of product nodes
│   └── graph.db              # SQLite source of truth
│       ├── nodes             # Typed memory nodes
│       ├── edges             # Relationships between nodes
│       └── node_search       # FTS5 virtual table for full-text search
```

**Principle:** The agent writes to `graph.db` first, then regenerates markdown views when they drift. Markdown is a **read-only export** for humans and git; SQLite is the **writeable source of truth** for the agent.

---

## Graph Schema

### Nodes

```sql
CREATE TABLE IF NOT EXISTS nodes (
    id TEXT PRIMARY KEY,
    type TEXT NOT NULL,        -- project | blueprint | decision | fact | belief | hypothesis | evidence | claim | assumption | lesson | preference | task | session | component | api | risk | revision | uncertainty
    layer TEXT NOT NULL,       -- active | progress | blueprint
    project TEXT NOT NULL,     -- project name or "global"
    title TEXT NOT NULL,
    content TEXT,
    importance REAL DEFAULT 0.5,  -- 0.0 to 1.0, dynamic attention weight
    confidence REAL DEFAULT 0.7,  -- 0.0 to 1.0, Bayesian certainty in the node's truth/usefulness
    evidence_for REAL DEFAULT 0.0, -- cumulative weight of supporting evidence
    evidence_against REAL DEFAULT 0.0, -- cumulative weight of contradicting evidence
    status TEXT,               -- open | closed | held | questioned | revised | superseded | rejected | ongoing | blocked
    replaced_by TEXT,          -- id of newer node when superseded
    source TEXT,               -- url, commit, file path, or session id
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

### Edges

```sql
CREATE TABLE IF NOT EXISTS edges (
    source TEXT NOT NULL,
    target TEXT NOT NULL,
    type TEXT NOT NULL,        -- PART_OF | DEPENDS_ON | REPLACED_BY | SUPERSEDES | SUPPORTS | CONTRADICTS | CONFIRMS | REFUTES | BASED_ON | ASSUMES | IMPLIES | UPDATES | INCONSISTENT_WITH | QUESTIONS | SIMILAR_TO | LEADS_TO | ADAPTS_FROM | BLOCKS | RELATES_TO
    weight REAL DEFAULT 1.0,
    note TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (source, target, type),
    FOREIGN KEY (source) REFERENCES nodes(id),
    FOREIGN KEY (target) REFERENCES nodes(id)
);
```

### Full-Text Search

```sql
CREATE VIRTUAL TABLE IF NOT EXISTS node_search USING fts5(
    title,
    content,
    content='nodes',
    content_rowid='rowid'
);
```

---

## Memory Layers

The old Memory Bank files map to graph layers as follows:

| Old File | Layer | Node Types | Export View |
|----------|-------|-----------|-------------|
| `activeContext.md` | `active` | `task`, `decision`, `risk`, `preference`, `hypothesis`, `evidence` | `active.md` |
| `progress.md` | `progress` | `session`, `task`, `lesson`, `revision`, `evidence` | `progress.md` |
| `systemPatterns.md` | `blueprint` | `decision`, `belief`, `component`, `api`, `assumption` | `systemPatterns.md` |
| `techContext.md` | `blueprint` | `component`, `api`, `dependency`, `claim` | `techContext.md` |
| `productContext.md` | `blueprint` | `fact`, `decision`, `belief` | `productContext.md` |
| `projectbrief.md` | `blueprint` | `project` | `blueprint.md` |

**`blueprint.md` is special:** It is the only markdown file that may be hand-edited by humans. It should stay concise (under 300 lines) and describe the project's north star, scope, and architecture at a glance. The agent reads it at session start and updates it only when the user explicitly approves a scope change.

---

## Node Taxonomy

Use these types consistently. They distinguish between observations, beliefs, and the evidence that connects them.

| Type | Meaning | Example |
|------|---------|---------|
| `project` | Project root node | "Avalon Backend" |
| `blueprint` | High-level design or goal | "Use microservices with event sourcing" |
| `decision` | An architectural or product decision | "Choose PostgreSQL over MySQL" |
| `fact` | An observed, stable fact | "API runs on port 8080" |
| `belief` | A held conclusion with confidence | "This pattern scales to 10k RPS" |
| `hypothesis` | A tentative belief awaiting evidence | "Moving auth to a service will reduce coupling" |
| `evidence` | An observation, experiment, or data point | "Load test showed 8k RPS before latency spike" |
| `claim` | An asserted statement (not yet validated) | "React Server Components improve TTFB" |
| `assumption` | An explicit premise taken as given | "Users have stable internet" |
| `lesson` | Something learned from experience | "Don't deploy schema migrations on Friday" |
| `preference` | User preference or convention | "Use snake_case for DB columns" |
| `task` | A unit of work | "Implement OAuth2 login" |
| `session` | A work session | "2026-06-20 refactoring session" |
| `component` | A system component, module, or service | "User service" |
| `api` | An internal or external API | "POST /api/v1/users" |
| `risk` | A known risk or blocker | "No rate limiting on public endpoints" |
| `dependency` | A package, service, or system dependency | "PostgreSQL 15" |
| `revision` | A record of belief change | "Auth service decision revised after load test" |
| `uncertainty` | A known unknown | "Exact latency under 100k concurrent users" |

---

## Edge Taxonomy

Edges carry the reasoning. Always set a `weight` (0.0–1.0) when the strength of the relationship matters.

| Type | Direction | Meaning |
|------|-----------|---------|
| `PART_OF` | A → B | A is part of B |
| `DEPENDS_ON` | A → B | A depends on B |
| `SUPPORTS` | evidence → belief | Evidence supports the belief (increases confidence) |
| `CONTRADICTS` | evidence → belief | Evidence weakens the belief (decreases confidence) |
| `CONFIRMS` | evidence → belief | Strong support, high-quality evidence |
| `REFUTES` | evidence → belief | Strong contradiction, may trigger rejection |
| `BASED_ON` | belief → evidence | Belief is based on this evidence |
| `ASSUMES` | belief → assumption | Belief relies on this assumption |
| `IMPLIES` | A → B | A logically implies B |
| `UPDATES` | new-belief → old-belief | New belief updates/refines old belief |
| `SUPERSEDES` | new-belief → old-belief | New belief replaces old belief |
| `REPLACED_BY` | old-belief → new-belief | Old belief is replaced by new belief (inverse of SUPERSEDES) |
| `INCONSISTENT_WITH` | belief ↔ belief | Two beliefs cannot both be true |
| `QUESTIONS` | evidence/uncertainty → belief | Raises doubt without fully contradicting |
| `SIMILAR_TO` | A → B | Analogy or related pattern |
| `LEADS_TO` | A → B | Causality or sequence |
| `ADAPTS_FROM` | A → B | Cross-project reuse |
| `BLOCKS` | A → B | A blocks B |
| `RELATES_TO` | A → B | Generic association |
| `GOVERNS` | rule/preference → work | A principle, preference, or methodology node governed the production of this decision/task (use it to link each application of a working rule back to the rule) |

---

## Pre-Action Motivation Analysis (动机剖析)

Before starting any non-trivial work item — feature, fix, refactor, research, **not only optimizations** — answer six questions. Record the answers in the `decision`/`task` node's `content` (for trivial one-liners, the commit message is enough).

### The Six Questions

1. **What problem** — what gap or pain does this work address?
2. **Current state** — what does the code/system look like today, and why is it insufficient?
3. **End state** — what does "done" look like, and how is it verified?
4. **How others solve it** — how does the ecosystem (frameworks, peers, prior art) solve the same or a similar problem? Can their mechanism be reused directly?
5. **Our approach** — the concrete plan for this project.
6. **Why ours** — how does our approach differ from Q4's ready-made option, and why is the difference necessary?

### Sacrifice extension (optimization / subtraction work)

When the work **discards existing behavior** in exchange for speed, memory, or simplicity, append four more questions before implementing:

1. Why does the default exist — what problem does the current approach solve?
2. What is sacrificed — which capability, guarantee, or contract is discarded?
3. What does the sacrificed thing do — its purpose in the general case?
4. What does that mean for this project — is the sacrifice acceptable here specifically?

End with a verdict: **implement / defer / reject**. Never treat "faster / less memory / simpler" as an unqualified win — every optimization discards something. If rejected, still record the analysis (as a `decision` node with the rejection rationale) so the same idea is not re-proposed six months later.

### Mapping the analysis onto the graph

This is where the methodology lives — the graph is not just storage, it is the reasoning structure:

| Analysis output | Graph representation |
|-----------------|----------------------|
| The work item | `task` node (layer `active`) |
| The six-question write-up | `decision` node; `content` follows the six-question structure, `PART_OF` → the task |
| Q4 "how others solve it" | `belief` nodes with `confidence` and `BASED_ON` → evidence; when the ecosystem changes, revise via `SUPERSEDES`, never silent overwrite |
| Dependencies uncovered | `DEPENDS_ON` / `BLOCKS` edges — work-item ordering lives in edges, not in prose |
| Sequencing conclusions ("A before B") | `LEADS_TO` edges |
| The methodology rule itself | one `preference` node; each application links back via `GOVERNS` |
| Value assessment of the practice | a `belief` node that applications `SUPPORTS`/`CONTRADICTS` over time |

Analyzing before acting routinely pays off twice: it exposes **ordering errors** (a dependency found in Q5/Q6 flips the planned sequence) and **ready-made wheels** (Q4 finds an existing mechanism, shrinking the work). Skip the full write-up only for trivial changes; answer the questions inline instead.

---

## Intent Detection

Same four intents as Memory Bank, plus export/prune/migrate:

| Intent | Trigger Words |
|--------|---------------|
| **SETUP** | setup, init, create, install, 初始化, 安装, セットアップ |
| **UPDATE** | update, refresh, sync, 更新, 同步 |
| **STATUS** | status, check, 状态, 检查 |
| **READ** | read, show, review, 读取, 查看 |
| **EXPORT** | export, regenerate markdown, 导出, 生成 markdown |
| **PRUNE** | prune, consolidate, archive, 清理, 归档, 合并 |
| **MIGRATE** | migrate from memory bank, upgrade memory bank, 迁移 |

---

## SETUP Flow

### Step 1: Language & Profile

Ask the user:
1. Language for markdown files (default: match existing graph-memory or user's language).
2. Profile:
   - **Basic**: `blueprint.md` + `active.md` + `progress.md` + `graph.db`.
   - **Extended**: plus exported views for `systemPatterns.md`, `techContext.md`, `productContext.md`, and optional extended node types.

### Step 2: Agent Rules File

Ask which agent(s) they use, search for existing rules files, and inject the Graph Memory protocol (see protocol template below).

**Never assume the running agent is the target agent.**

### Step 3: Initialize `graph-memory/`

Create the directory and files:

```bash
mkdir -p graph-memory
```

Create `graph.db` schema:

```bash
sqlite3 graph-memory/graph.db << 'SQL'
CREATE TABLE IF NOT EXISTS nodes (
    id TEXT PRIMARY KEY,
    type TEXT NOT NULL,
    layer TEXT NOT NULL,
    project TEXT NOT NULL,
    title TEXT NOT NULL,
    content TEXT,
    importance REAL DEFAULT 0.5,
    status TEXT,
    replaced_by TEXT,
    source TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS edges (
    source TEXT NOT NULL,
    target TEXT NOT NULL,
    type TEXT NOT NULL,
    weight REAL DEFAULT 1.0,
    note TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (source, target, type),
    FOREIGN KEY (source) REFERENCES nodes(id),
    FOREIGN KEY (target) REFERENCES nodes(id)
);

CREATE INDEX IF NOT EXISTS idx_nodes_layer ON nodes(layer);
CREATE INDEX IF NOT EXISTS idx_nodes_project ON nodes(project);
CREATE INDEX IF NOT EXISTS idx_nodes_type ON nodes(type);
CREATE INDEX IF NOT EXISTS idx_edges_source ON edges(source);
CREATE INDEX IF NOT EXISTS idx_edges_target ON edges(target);

CREATE VIRTUAL TABLE IF NOT EXISTS node_search USING fts5(
    title, content,
    content='nodes',
    content_rowid='rowid'
);

CREATE TRIGGER IF NOT EXISTS nodes_ai AFTER INSERT ON nodes BEGIN
    INSERT INTO node_search(rowid, title, content)
    VALUES (new.rowid, new.title, new.content);
END;

CREATE TRIGGER IF NOT EXISTS nodes_au AFTER UPDATE ON nodes BEGIN
    UPDATE node_search SET title = new.title, content = new.content
    WHERE rowid = new.rowid;
END;

CREATE TRIGGER IF NOT EXISTS nodes_ad AFTER DELETE ON nodes BEGIN
    DELETE FROM node_search WHERE rowid = old.rowid;
END;
SQL
```

### Step 4: Create `RULES.md` and `blueprint.md`

- `RULES.md`: immutable system rules for memory management (from template).
- `blueprint.md`: human-readable project blueprint. Scan `README.md`, `package.json`, folder structure, git log, and existing rules files to fill it.

Get user approval before writing.

### Step 5: Seed Graph from Project Scan

Insert discovered project knowledge as nodes:

```sql
INSERT INTO nodes (id, type, layer, project, title, content, importance, confidence)
VALUES
('proj-<slug>', 'project', 'blueprint', '<project>', '<name>', '<vision>', 1.0, 1.0),
('stack-<slug>', 'component', 'blueprint', '<project>', 'Tech Stack', '<stack summary>', 0.8, 0.9),
('pattern-<slug>', 'decision', 'blueprint', '<project>', '<decision title>', '<rationale>', 0.8, 0.75);
```

Link them:

```sql
INSERT INTO edges (source, target, type) VALUES
('stack-<slug>', 'proj-<slug>', 'PART_OF'),
('pattern-<slug>', 'proj-<slug>', 'PART_OF');
```

### Step 6: Validation Checklist

```
[✓/✗] Rules file found and Graph Memory protocol injected
[✓/✗] graph-memory/ directory exists
[✓/✗] graph.db exists with nodes/edges/node_search tables
[✓/✗] RULES.md exists and is immutable
[✓/✗] blueprint.md exists
[✓/✗] Initial project nodes seeded
```

---

## UPDATE Flow

### Step 1: Read Current State

1. Read `blueprint.md`.
2. Query active and recent progress nodes:

```sql
SELECT * FROM nodes WHERE layer = 'active' AND project = '<project>' ORDER BY updated_at DESC;
SELECT * FROM nodes WHERE layer = 'progress' AND project = '<project>' ORDER BY created_at DESC LIMIT 20;
```

### Step 2: Detect Changes

Scan git status, recent commits, dependency changes, file structure changes.

### Step 3: Propose Graph Updates

For each detected change, propose one of:
- **Insert new node** (new task, decision, lesson, evidence, hypothesis, belief)
- **Update existing node** (status change, new information, confidence adjustment)
- **Insert edge** (new relationship, evidence link)
- **Mark superseded** (`REPLACED_BY` edge to new node)
- **Create revision** when evidence changes a belief

**Evidence evaluation sub-flow:**

When new evidence relates to an existing `belief`, `hypothesis`, `claim`, or `decision`:

1. Find related existing nodes:
   ```sql
   SELECT * FROM nodes
   WHERE type IN ('belief', 'hypothesis', 'claim', 'decision')
   AND project = '<project>'
   AND (title LIKE '%<keyword>%' OR content LIKE '%<keyword>%');
   ```

2. Link evidence with appropriate edge type:
   - Strong agreement → `CONFIRMS` (weight 0.8–1.0)
   - Mild agreement → `SUPPORTS` (weight 0.3–0.7)
   - Raises doubt → `QUESTIONS` (weight 0.2–0.5)
   - Disagreement → `CONTRADICTS` (weight 0.3–0.7)
   - Strong disagreement → `REFUTES` (weight 0.8–1.0)

3. Recompute confidence:
   ```sql
   -- Sum evidence weights
   SELECT 
     COALESCE(SUM(CASE WHEN type IN ('SUPPORTS', 'CONFIRMS') THEN weight END), 0) AS for_sum,
     COALESCE(SUM(CASE WHEN type IN ('CONTRADICTS', 'REFUTES', 'QUESTIONS') THEN weight END), 0) AS against_sum
   FROM edges
   WHERE target = '<belief-id>';
   ```

4. Decide belief status:
   - `for_sum - against_sum > 1.5` and confidence > 0.7 → `held`
   - `against_sum > for_sum` and confidence < 0.4 → `questioned`
   - `against_sum > for_sum + 2.0` → propose `revision` or `rejected`
   - New evidence completely changes understanding → create new belief with `SUPERSEDES` edge

Show the user the proposed SQL or a human-readable diff. Get approval.

### Step 4: Execute Approved Updates

```sql
BEGIN TRANSACTION;
INSERT OR REPLACE INTO nodes ...;
INSERT OR REPLACE INTO edges ...;
COMMIT;
```

### Step 5: Regenerate Markdown Views

Run the EXPORT flow for `active.md` and `progress.md` (and others if affected).

---

## Conflict Resolution / Belief Revision Flow

When new evidence strongly conflicts with an existing belief:

### Step 1: Detect Conflict

```sql
-- Find beliefs with significant contradictory evidence
SELECT n.id, n.title, n.confidence,
  COALESCE(SUM(CASE WHEN e.type IN ('SUPPORTS', 'CONFIRMS') THEN e.weight END), 0) AS for_weight,
  COALESCE(SUM(CASE WHEN e.type IN ('CONTRADICTS', 'REFUTES', 'QUESTIONS') THEN e.weight END), 0) AS against_weight
FROM nodes n
LEFT JOIN edges e ON e.target = n.id
WHERE n.type IN ('belief', 'hypothesis', 'claim', 'decision')
  AND n.status NOT IN ('rejected', 'superseded')
GROUP BY n.id
HAVING against_weight > for_weight + 1.5;
```

### Step 2: Evaluate

For each conflict, ask:
- Is the contradictory evidence higher quality than the supporting evidence?
- Is there a lot of contradictory evidence, or just one outlier?
- Does the belief rest on an `assumption` that may be wrong?
- Is the conflict about a `blueprint`-layer belief (high impact) or an `active`-layer detail?

### Step 3: Choose Resolution

| Situation | Action |
|-----------|--------|
| Evidence is weak or single-point | Add `CONTRADICTS` edge, lower confidence, mark `questioned` |
| Evidence is strong but belief still mostly valid | Create `revision` node; update belief with `UPDATES` edge |
| Evidence overturns the belief | Create new `belief` with `SUPERSEDES` edge; mark old `rejected` |
| Belief relies on wrong assumption | Create new assumption node; link old belief `DEPENDS_ON` wrong assumption; revise |
| Two beliefs are mutually inconsistent | Link with `INCONSISTENT_WITH`; identify which has stronger evidence |

### Step 4: Record Reasoning

Always create a `revision` or `evidence` node explaining what changed and why:

```sql
INSERT INTO nodes (id, type, layer, project, title, content, confidence)
VALUES ('rev-<slug>', 'revision', 'progress', '<project>', 'Revised auth service decision', 'Load test refuted single-node auth; moved to dedicated service.', 0.85);

INSERT INTO edges (source, target, type, note) VALUES
('rev-<slug>', 'old-belief-id', 'UPDATES', 'load test evidence refuted previous belief'),
('new-belief-id', 'old-belief-id', 'SUPERSEDES', 'better fits evidence');
```

---

## STATUS Flow

1. Read `blueprint.md`.
2. Query active nodes:

```sql
SELECT title, content, status, importance FROM nodes
WHERE layer = 'active' AND project = '<project>' AND status != 'closed'
ORDER BY importance DESC, updated_at DESC;
```

3. Query recent progress:

```sql
SELECT n.title, n.content, n.created_at
FROM nodes n
WHERE n.layer = 'progress' AND n.project = '<project>'
ORDER BY n.created_at DESC LIMIT 10;
```

4. Present a concise summary in the user's language.

---

## READ Flow

1. Read `blueprint.md`.
2. Query blueprint-layer nodes grouped by type.
3. Query active context.
4. Query recent progress timeline with edges.
5. Optionally search:

```sql
SELECT n.* FROM nodes n
JOIN node_search s ON n.rowid = s.rowid
WHERE node_search MATCH '<query>'
ORDER BY rank;
```

---

## EXPORT Flow

Regenerate markdown views from `graph.db`. This is the inverse of Memory Bank: instead of the agent editing markdown directly, it exports from the graph.

### Export `active.md`

```sql
SELECT title, content, status, importance, updated_at
FROM nodes
WHERE layer = 'active' AND project = '<project>' AND status != 'closed'
ORDER BY importance DESC, updated_at DESC;
```

Generate markdown with sections:
- Current Focus
- Active Decisions
- Open Risks/Issues
- User Preferences

### Export `progress.md`

```sql
SELECT title, content, status, created_at
FROM nodes
WHERE layer = 'progress' AND project = '<project>'
ORDER BY created_at DESC LIMIT 30;
```

Generate a chronological timeline.

### Export `blueprint.md`

Only regenerate if the user explicitly asks or if a scope-level node changed. Prefer keeping `blueprint.md` as a curated human document.

---

## PRUNE / CONSOLIDATE Flow

Run periodically (e.g., weekly or when node count exceeds a threshold).

### Decay Importance

```sql
UPDATE nodes
SET importance = importance * 0.95
WHERE layer = 'active' AND updated_at < datetime('now', '-7 days');
```

### Identify Low-Value Nodes

```sql
SELECT id, title, importance, layer
FROM nodes
WHERE importance < 0.2
AND updated_at < datetime('now', '-30 days')
AND layer != 'blueprint';
```

### Consolidate Duplicates

Use FTS5 or exact-title matching to find candidate duplicates. Propose merge to user:

```sql
-- Create merged node
INSERT INTO nodes (id, type, layer, project, title, content, importance, confidence)
VALUES ('merged-<slug>', 'fact', 'progress', '<project>', '<merged title>', '<combined content>', 0.7, 0.8);

-- Redirect old nodes
UPDATE nodes SET replaced_by = 'merged-<slug>', status = 'superseded' WHERE id IN ('old-1', 'old-2');
INSERT INTO edges (source, target, type) VALUES ('old-1', 'merged-<slug>', 'REPLACED_BY');
INSERT INTO edges (source, target, type) VALUES ('old-2', 'merged-<slug>', 'REPLACED_BY');
```

### Bayesian Consolidation

When multiple `evidence` nodes point to the same belief, consolidate redundant evidence and update the belief's confidence:

```sql
-- Recompute confidence from evidence edges
WITH evidence_sums AS (
  SELECT
    target,
    COALESCE(SUM(CASE WHEN type IN ('SUPPORTS', 'CONFIRMS') THEN weight END), 0) AS for_sum,
    COALESCE(SUM(CASE WHEN type IN ('CONTRADICTS', 'REFUTES', 'QUESTIONS') THEN weight END), 0) AS against_sum
  FROM edges
  WHERE type IN ('SUPPORTS', 'CONFIRMS', 'CONTRADICTS', 'REFUTES', 'QUESTIONS')
  GROUP BY target
)
UPDATE nodes
SET confidence = ROUND(1.0 / (1.0 + EXP(-(evidence_sums.for_sum - evidence_sums.against_sum))), 2),
    evidence_for = evidence_sums.for_sum,
    evidence_against = evidence_sums.against_sum,
    updated_at = CURRENT_TIMESTAMP
FROM evidence_sums
WHERE nodes.id = evidence_sums.target
  AND nodes.type IN ('belief', 'hypothesis', 'claim', 'decision');
```

After recomputation:
- confidence > 0.75 → `held`
- 0.4 < confidence < 0.75 → `questioned`
- confidence < 0.4 → propose `rejected` or `revision`

### Reconcile Inconsistencies

Find pairs of beliefs linked by `INCONSISTENT_WITH` or indirectly contradictory through evidence:

```sql
-- Direct inconsistencies
SELECT e.source, e.target, n1.title AS belief_a, n2.title AS belief_b
FROM edges e
JOIN nodes n1 ON e.source = n1.id
JOIN nodes n2 ON e.target = n2.id
WHERE e.type = 'INCONSISTENT_WITH';
```

For each inconsistency, propose:
- Reject the weaker belief (lower confidence / weaker evidence)
- Reframe both as special cases of a broader belief
- Mark both as `questioned` pending more evidence
- Create a `revision` explaining the resolution

### Archive

Move very old closed nodes to a separate archive SQLite file if `graph.db` grows large:

```bash
cp graph-memory/graph.db graph-memory/graph-archive-<date>.db
# Then delete old closed nodes from main db
```

---

## MIGRATE from Memory Bank Flow

If `memory-bank/` already exists with old markdown files:

1. Backup existing `memory-bank/`:
   ```bash
   cp -r memory-bank memory-bank-backup-<date>
   ```

2. Initialize `graph.db` if not present.

3. Parse existing files into nodes:
   - `projectbrief.md` → `project` node
   - `productContext.md` → `fact`/`decision` nodes
   - `systemPatterns.md` → `decision`/`component` nodes
   - `techContext.md` → `component`/`api` nodes
   - `activeContext.md` → `task`/`decision`/`preference` nodes (layer = active)
   - `progress.md` → `session`/`task`/`lesson` nodes (layer = progress)
   - Extended files → corresponding types

4. Create `blueprint.md` from `projectbrief.md` + key blueprint nodes.

5. Retain old files as read-only or move them to `memory-bank/legacy/`.

6. Validate and run EXPORT to generate new views.

---

## Cross-Project Learning

To enable memory reuse across projects:

1. Use a shared `global` project namespace:
   ```sql
   SELECT * FROM nodes WHERE project = 'global';
   ```

2. Link project nodes to global lessons:
   ```sql
   INSERT INTO edges (source, target, type, note)
   VALUES ('proj-a-decision-042', 'global-lesson-007', 'ADAPTS_FROM', 'similar auth pattern');
   ```

3. Query analogies:
   ```sql
   SELECT t.title, t.project, e.note
   FROM edges e
   JOIN nodes t ON e.target = t.id
   WHERE e.source = '<current-node>' AND e.type = 'SIMILAR_TO';
   ```

4. Store reusable patterns as `global` blueprint nodes.

---

## Agent Rules Protocol (Inject into CLAUDE.md / AGENTS.md / etc.)

```markdown
# Graph Memory Protocol

This project uses a graph-backed memory system in `graph-memory/`:

- **Source of truth:** `graph-memory/graph.db` (SQLite + FTS5 + graph).
- **Human-readable blueprint:** `graph-memory/blueprint.md` — read this first every session.
- **Exported views:** `graph-memory/active.md`, `graph-memory/progress.md`, etc.

## At Session Start

1. Read `graph-memory/blueprint.md`.
2. Read `graph-memory/active.md` and `graph-memory/progress.md` if they exist.
3. Query `graph-memory/graph.db` for active-layer nodes if you need deeper context.

## During Work

1. Capture significant decisions, tasks, lessons, and preferences as nodes in `graph.db`.
2. Capture important observations as `evidence` nodes and link them to beliefs/claims/decisions with `SUPPORTS`, `CONTRADICTS`, `CONFIRMS`, `REFUTES`, or `QUESTIONS`.
3. When new evidence conflicts with an existing belief, run the **Conflict Resolution / Belief Revision Flow**.
4. Link related nodes with edges (`PART_OF`, `DEPENDS_ON`, `REPLACED_BY`, `SIMILAR_TO`, `LEADS_TO`).
5. Prefer marking old nodes as `superseded` with a `REPLACED_BY` edge rather than deleting them.
6. Regenerate markdown export views after meaningful updates.

## Commands

When the user says any of these, invoke the `graph-memory` skill:
- "memory bank status" / "graph memory status"
- "update memory" / "refresh memory"
- "export memory" / "regenerate markdown"
- "prune memory" / "archive old memory"
- "this changes my belief" / "new evidence" / "revise belief" / "conflict detected"

## Rules

- NEVER modify `graph-memory/RULES.md`.
- NEVER write secrets (API keys, tokens, passwords) to memory files or `graph.db`.
- Keep `blueprint.md` concise; update it only when project scope changes.
- Use date stamps and source attribution for progress entries.
- Treat `belief` and `claim` nodes as provisional; update confidence when evidence changes.
- When strong evidence contradicts a belief, create a `revision` or `SUPERSEDES` relationship — don't silently overwrite.
```

---

## Important Rules

1. **NEVER modify `graph-memory/RULES.md` after creation.**
2. **NEVER write secrets** to any memory file or to `graph.db`.
3. **`blueprint.md` is the human-editable source** for project-level narrative; regenerate it only with user approval.
4. **SQLite is the agent-editable source of truth** for nodes and edges.
5. **Always get user confirmation** before setup writes and major graph mutations.
6. **Use transactions** when updating multiple related nodes/edges.
7. **Mark supersession, don't erase history**: use `REPLACED_BY` / `SUPERSEDES` edges and `revision` nodes.
8. **Run EXPORT after UPDATE** so markdown views stay in sync.
9. **Prune periodically** to prevent unbounded growth.
10. **Cross-project links are encouraged** but only for genuinely reusable patterns.
11. **Beliefs are not facts**: every `belief`, `hypothesis`, and `claim` must have an evidence trail and a `confidence` score.
12. **Evidence must be linked**: don't create floating `evidence` nodes; always connect them to beliefs/claims/decisions.
13. **Revise when evidence demands it**: strong, repeated contradictory evidence requires a `revision` or `rejected` status, not just a note.
14. **Record the reasoning**: when a belief changes, create a `revision` node explaining why.

---

## When to Use SQLite vs Markdown

| Operation | Use SQLite | Use Markdown |
|-----------|-----------|--------------|
| Agent writes memory | ✅ | ❌ |
| Full-text search | ✅ (FTS5) | ❌ (slow grep) |
| Relationship tracking | ✅ (edges) | ❌ |
| Concurrent updates | ✅ (ACID) | ❌ |
| Human reads project overview | ❌ | ✅ `blueprint.md` |
| Git diff review | ❌ (binary) | ✅ exported views |
| Cross-project reasoning | ✅ | ❌ |
| Scale to millions of memories | ✅ | ❌ |

---

## Summary

Graph Memory with SQLite keeps the **human readability** and **layered focus** of Memory Bank, but replaces flat markdown editing with a **Bayesian, structured, queryable graph**. Beliefs carry confidence, evidence is explicitly linked, and contradictions trigger revision rather than silent overwrite. `blueprint.md` remains the curated project narrative; everything else lives in `graph.db` and is exported to markdown for convenience.