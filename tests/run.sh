#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
GRAPH="$ROOT/SKILL.md"
MOTIVATION="$ROOT/skills/motivation-analysis/SKILL.md"

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

[[ -f "$GRAPH" ]] || fail "missing graph-memory skill"
[[ -f "$MOTIVATION" ]] || fail "missing motivation-analysis skill"

rg -q '^name: graph-memory$' "$GRAPH" || fail "wrong graph-memory identity"
rg -q 'motivation-analysis persistence' "$GRAPH" || fail "persistence trigger missing"
rg -q 'REQUIRED SUB-SKILL.*motivation-analysis' "$GRAPH" || fail "skill handoff missing"
rg -q 'decision PART_OF task' "$GRAPH" || fail "decision-to-task mapping missing"
rg -q 'preference GOVERNS decision' "$GRAPH" || fail "GOVERNS direction missing"
rg -q 'commit.*evidence|evidence.*commit' "$GRAPH" || fail "commit evidence missing"
rg -q 'Do not start implementation until' "$GRAPH" || fail "pre-implementation persistence gate missing"

rg -q '^name: motivation-analysis$' "$MOTIVATION" || fail "wrong motivation skill identity"
rg -q '^description: Use before starting any non-trivial' "$MOTIVATION" || fail "pre-action trigger missing"
rg -q 'VERDICT: IMPLEMENT.*DEFER.*REJECT' "$MOTIVATION" || fail "verdict contract missing"
rg -q 'graph-memory.*before implementation' "$MOTIVATION" || fail "graph handoff missing"
rg -q 'Verify the nodes and edges exist' "$MOTIVATION" || fail "persistence verification missing"

[[ $(wc -l < "$GRAPH") -lt 200 ]] || fail "graph-memory core is becoming too large"
rg -q -- '--full-depth' "$ROOT/README.md" || fail "multi-skill install flag missing"

schema_output=$(cd "$ROOT" && sqlite3 :memory: <<'SQL'
.bail on
.read references/schema.sql
INSERT INTO nodes (id,type,layer,project,title) VALUES
('pref','preference','blueprint','test','method'),
('task','task','active','test','work'),
('decision','decision','active','test','why'),
('evidence','evidence','progress','test','proof');
INSERT INTO edges (source,target,type) VALUES
('pref','decision','GOVERNS'),
('decision','task','PART_OF'),
('evidence','decision','CONFIRMS');
UPDATE nodes SET title='updated' WHERE id='decision';
PRAGMA foreign_key_check;
SELECT COUNT(*) FROM node_search WHERE node_search MATCH 'updated';
SQL
)
[[ "$schema_output" = "1" ]] || fail "schema or FTS verification failed"

echo "PASS: motivation-analysis and graph-memory lifecycle contract"
