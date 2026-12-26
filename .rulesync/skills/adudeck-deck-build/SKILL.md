---
name: adudeck-deck-build
description: >-
  Create, continue, expand or finish a deck in reviewed learning increments. Use to choose the next
  unit, coordinate the textbook and lab, or review integration and completion. For curriculum alone
  use adudeck-deck-curriculum. For a directory move alone follow the deck rules.
targets: ["claudecode", "codexcli", "copilot", "copilotcli", "antigravity-ide", "antigravity-cli"]
---

# Adudeck Deck Build

## Find the right work

1. Read the applicable repository and deck rules. For filesystem decks, use `mise run deck:list <topic>`
   from the repository root. Search alternate names and compare the outcomes in relevant READMEs
   across active, backlog and archive. An empty name search alone does not establish novelty.
1. Continue an existing deck when the intended competence matches. If its state should change,
   follow the user's intent and deck policy. If similar names teach distinct capabilities, explain
   the difference before creating anything. For example, building an ETL client and diagnosing a
   query plan can require different assessments.
1. Recover the goal, prerequisites, outcomes, order, coverage and validation limits. Route a missing
   or inconsistent baseline to `adudeck-deck-curriculum`. For a new filesystem deck, use
   `mise run deck:new <name>` after resolving scope. Keep the baseline in its README when work
   spans increments. Preserve accepted material and avoid speculative chapter trees or manifests.

## Build and review one increment

Pick the smallest reachable competence. On a new deck, calibrate an early representative unit
end to end before repeating its teaching pattern. Calibrate a substantially different mode when
its prerequisites are met. The unit can span several files.

1. Name the observable outcome and what would count as a convincing wrong answer. Follow
   `adudeck-textbook` for the quality bar, `adudeck-textbook-write` for actual teaching material,
   and `adudeck-playground` when direct observation matters.
1. Walk the reading and execution path as a learner. Compare a prediction with evidence, inspect
   the explanation and try the independent task. Run `mise run deck:check` and the applicable
   `mise run deck:test <name>`. Use the learner commands too. Report what ran, what was observed
   and which checks remain unverified. Never infer competence or live behavior from CI.
1. Fix local gaps where they arise. Send changes to prerequisites, outcomes, sequence or scope
   back to curriculum review. Pause only dependent work. Revisit affected examples, later units and
   cumulative checks after accepted changes. Use `mols-rpi` when complex replanning warrants it.
1. Review terminology, difficulty, dependencies, evidence and links against earlier accepted units.
   Record the accepted scope, meaningful caveats, unresolved changes and next dependency in the
   existing overview or work handoff. Keep project logistics out of the learning material.

A plain request to create a deck ends with one reviewed calibration unit and its repairs.
For explicit multi-unit requests repeat the review before each expansion. Prefer small Git changes
and follow repository publication guidance. Never infer permission to publish or move a deck from
unit completion.

## Completion

Reassess the whole learning contract after coupled changes. Check every substantial outcome has
a developed explanation, appropriate practice and judgeable assessment. Required labs must reach
their stated evidence boundary. Resolve stale content, assessment gaps, unsupported claims and
material integration findings before claiming completion. Report optional work separately.
