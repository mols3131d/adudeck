---
name: adudeck-textbook
description: >-
  Review textbook quality, instructional depth, examples, exercises, assessments and the need
  for hands-on evidence. Use to decide whether a resource teaches a defined competence.
  For writing use adudeck-textbook-write. For scope decisions use adudeck-deck-curriculum.
targets: ["claudecode", "codexcli", "copilot", "copilotcli", "antigravity-ide", "antigravity-cli"]
---

# Adudeck Textbook

Judge whether the learner can develop the intended competence using this material as their main
explanation. Apply the checks to a coherent learning unit, which may span several files.
A checklist of headings, command success or prose length cannot establish quality.

## Review

1. **Fit.** Compare the learner's starting point, outcomes and supplied evidence. Escalate a
   conflicting learning contract to `adudeck-deck-curriculum`. Flag disputed, version-sensitive
   or unsupported material claims for verification. Keep factual and instructional findings separate.
1. **Mechanism.** Follow the reasoning as a learner. Terms must be introduced before use. Look for
   why the mechanism works, the intermediate steps of a worked example, and a boundary or
   counterexample where a plausible mental model fails. Repair missing causal links.
1. **Observation.** Where execution, state or diagnosis materially helps, require a learner prediction,
   relevant evidence and interpretation. Check whether competing explanations can be distinguished.
   For example, a scan's output row count alone cannot establish physical bytes read.
1. **Transfer.** Ask what someone could copy without understanding. Require practice that changes
   reasoning, a criterion for judging answers and an independent case for substantial outcomes.
   Keep a meaningful attempt possible before revealing the answer. Check cumulative coverage
   when units depend on one another.
1. **Accessibility.** Start at the entry point and follow the actual examples, lab and feedback.
   Identify hidden setup, unsafe steps or missing context. Avoid unnecessary digressions and
   repeated scaffolding.

Report concrete gaps by location, the competence at risk, the smallest repair and how to verify it.
Do not pass a summary, glossary or command recipe when it lacks required teaching. Route explanatory
work to `adudeck-textbook-write`, observations to `adudeck-playground`, and integration to
`adudeck-deck-build`. Review only when the request is for review alone.
