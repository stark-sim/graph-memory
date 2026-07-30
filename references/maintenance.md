# Graph Memory Maintenance

Read this reference only for export, conflict resolution, pruning, archival, or
migration. Normal work should follow the lifecycle in `SKILL.md`.

## Export

Export active work:

```sql
SELECT title, content, status, importance, updated_at
FROM nodes
WHERE layer = 'active' AND project = :project AND status != 'closed'
ORDER BY importance DESC, updated_at DESC;
```

Export recent progress:

```sql
SELECT title, content, status, source, created_at
FROM nodes
WHERE layer = 'progress' AND project IN (:project, 'global')
ORDER BY created_at DESC
LIMIT 30;
```

Generate Markdown atomically and avoid rewriting unchanged files.

## Evidence Reconciliation

```sql
SELECT
  target,
  SUM(CASE WHEN type IN ('SUPPORTS', 'CONFIRMS') THEN weight ELSE 0 END) AS for_weight,
  SUM(CASE WHEN type IN ('QUESTIONS', 'CONTRADICTS', 'REFUTES') THEN weight ELSE 0 END) AS against_weight
FROM edges
WHERE type IN ('SUPPORTS', 'CONFIRMS', 'QUESTIONS', 'CONTRADICTS', 'REFUTES')
GROUP BY target;
```

Use evidence quality and context, not only arithmetic. Mixed evidence should
question a belief; decisive contradictory evidence should create a revision
and replacement. Never delete the old conclusion.

## Integrity Checks

```sql
PRAGMA foreign_key_check;
SELECT id FROM nodes
WHERE type = 'evidence'
AND NOT EXISTS (SELECT 1 FROM edges WHERE edges.source = nodes.id);
SELECT source, target FROM edges
WHERE type = 'GOVERNS'
AND NOT EXISTS (
  SELECT 1 FROM nodes s, nodes t
  WHERE s.id = edges.source AND s.type = 'preference'
    AND t.id = edges.target AND t.type IN ('decision', 'task')
);
```

## Prune And Archive

- Lower importance only for old inactive nodes.
- Consolidate true duplicates with a replacement node and `REPLACED_BY` edges.
- Never prune blueprint nodes, unresolved risks, or evidence attached to held
  beliefs.
- Back up `graph.db` before archival and verify the archive can be opened.

## Migration

Map flat Memory Bank files conservatively:

- project brief to `project`/`blueprint` nodes;
- active context to active `task`, `risk`, `decision`, and `preference` nodes;
- progress to `session`, `evidence`, `lesson`, and closed `task` nodes;
- system and tech context to blueprint `component`, `dependency`, and
  `decision` nodes.

Keep the old files as read-only input until graph queries and exports reproduce
the required context.
