---
name: deep-research
description: Run a thorough, source-heavy investigation on a topic. Use when the user asks for deep research, comprehensive analysis, an in-depth report, a multi-source investigation, or a cited research brief with provenance tracking.
---

# Deep Research

Use this skill to execute Feynman's deep research workflow as a standalone Codex skill.

## Workflow

1. Read `references/deepresearch-workflow.md` before starting the research run.
2. Treat the user's request as the topic argument that would have been passed to `/deepresearch`.
3. Follow the workflow exactly: create the plan artifact first, wait for explicit user confirmation, gather evidence, draft, cite, review, deliver, and write provenance.
4. Use only tools visible in the active session. If a named Feynman/Pi tool is unavailable, continue in degraded mode and record the blocked capability in the plan and provenance.

## Subagents

The original Feynman workflow can delegate to these bundled agents:

- `references/agents/researcher.md`
- `references/agents/verifier.md`
- `references/agents/reviewer.md`

If the target environment supports subagents, use these files as the source prompts for the matching roles. If it does not, keep the same responsibilities in the main agent:

- Researcher: gather evidence and write numbered source notes.
- Verifier: add inline citations and verify URLs.
- Reviewer: run an adversarial evidence-integrity pass before delivery.

## Outputs

Write artifacts using the workflow's slug rules:

- Plan: `outputs/.plans/<slug>.md`
- Draft: `outputs/.drafts/<slug>-draft.md`
- Cited draft: `outputs/.drafts/<slug>-cited.md`
- Final brief: `outputs/<slug>.md` or `papers/<slug>.md`
- Provenance: sidecar `.provenance.md` next to the final brief

Do not finish with chat-only output after plan approval. If a capability fails, write a partial or blocked final artifact and mark verification honestly.

## Installation Unit

Install the whole `deep-research` folder, not just `SKILL.md`, so the workflow and subagent reference prompts remain available.
