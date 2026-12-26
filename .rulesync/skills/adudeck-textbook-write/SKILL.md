---
name: adudeck-textbook-write
description: >-
  Write or deepen textbook prose, worked examples, exercises, checkpoints and independent
  assessments from an established learning scope. Use for instructional authoring. Leave
  curriculum decisions, deck orchestration and runnable experiments to their respective owners.
targets: ["claudecode", "codexcli", "copilot", "copilotcli", "antigravity-ide", "antigravity-cli"]
---

# Adudeck Textbook Write

Use `adudeck-textbook` as the quality standard. Respect the accepted level, vocabulary, prerequisites,
unit order and outcomes. Surface changes to those decisions through `adudeck-deck-curriculum`.
Use existing evidence and verify unstable material details against relevant primary sources.
Keep documented properties, experimental results and uncertain interpretations distinct.

## Write for reasoning

- Open with a concrete question the learner can understand with the declared prerequisites.
  Establish why a concept is needed. Define it precisely and show what changes when it applies.
- Work through an example from assumptions to result. Show intermediate state, why each important
  step follows and how to check it. Address a plausible misconception where it arises.
- At the point where behavior matters, coordinate with `adudeck-playground`. Explain what to
  predict, what to inspect and why the evidence supports a conclusion. Keep the essential
  explanation available before the learner attempts an independent task.
- Give practice that requires tracing, debugging, modifying an assumption or making a decision.
  Reduce assistance as competence develops. Use hints and selected checks where useful.
- Assess transfer with an unfamiliar case and observable criteria. Check coverage of substantial
  outcomes and integrate earlier ideas when needed. Provide feedback after a meaningful attempt.

## Keep a clear reading path

A compact unit may remain one file. When one numbered chapter has separate answers or supporting
material, prefer one chapter directory, for example `01-scan/README.md` and `01-scan/solutions.md`.
Link the overview to the chapter, the exercise to its feedback and the feedback back to the task.
Avoid sibling chapters with the same number. Preserve coherent existing conventions. Keep runnable
investigations in the deck's established lab surface.

Follow the links, solve the task and compare your reasoning with the feedback. Check examples
against actual observations at the claimed level. Rework thin reasoning or unnecessary repetition,
then hand the validated scope and any remaining caveats to `adudeck-deck-build`.
