---
name: motivation-analysis
description: Use before starting any non-trivial feature, fix, refactor, research, infrastructure change, architecture decision, optimization, or behavior removal when the work needs clear rationale, alternatives, trade-offs, or acceptance criteria.
---

# Motivation Analysis

## Principle

Decide why before deciding how. Produce the smallest defensible decision that
prevents unnecessary work, exposes dependencies, and defines completion.

This skill owns pre-action reasoning. `graph-memory` owns durable persistence;
implementation skills own execution.

## Analyze

Answer these questions before implementation:

1. **Problem** - What concrete gap or pain requires action?
2. **Current state** - What exists now, and why is it insufficient?
3. **End state** - What observable result and evidence define done?
4. **Prior art** - How do established tools, frameworks, or peers solve it?
5. **Approach** - What is the smallest suitable solution here?
6. **Why this approach** - Why reuse, adapt, or reject the prior art?

For optimization, simplification, deletion, or behavior removal, also state:

- why the current/default behavior exists;
- what capability or guarantee is sacrificed;
- why that sacrifice is acceptable here.

End with `VERDICT: IMPLEMENT`, `DEFER`, or `REJECT`. Ask for confirmation when
the verdict introduces a material trade-off, scope change, or new risk.

## Persistence Handoff

When the project has Graph Memory or agent rules require it, use
`graph-memory` before implementation:

1. Create or update an active `task` node.
2. Save the analysis as a `decision` node with the verdict.
3. Link `decision PART_OF task`.
4. Link the methodology `preference GOVERNS decision`.
5. Store discovered ordering with `DEPENDS_ON`, `BLOCKS`, or `LEADS_TO`.
6. Verify the nodes and edges exist before starting implementation.

After verification and each relevant Git commit, let `graph-memory` attach an
`evidence` node with the test result and commit as `source`.

If Graph Memory is absent and not required, present the analysis inline. Do not
install or initialize a memory system implicitly.

## Trivial Work

Skip the full analysis only for low-risk, unambiguous one-step work. State the
problem and done condition inline; the commit message may be the durable record.
