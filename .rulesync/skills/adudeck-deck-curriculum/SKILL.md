---
name: adudeck-deck-curriculum
description: >-
  Establish, revise or audit one deck's learning goals, assumed prerequisites, scope, concept
  dependencies, unit order and assessment coverage. Use for curriculum decisions and changes,
  including findings during a build. Leave implementation to adudeck-deck-build.
targets: ["claudecode", "codexcli", "copilot", "copilotcli", "antigravity-ide", "antigravity-cli"]
---

# Adudeck Deck Curriculum

## Establish a baseline

Read the user's goal, relevant project context and any accepted overview. Reuse decisions that still
hold. Before substantial authoring, make the following inspectable at the level the task needs.

- **Goal and depth** — what will the learner be able to do independently, in what environment,
  and what is excluded? Distinguish a demonstration, a diagnosis and an independent implementation.
- **Entry knowledge** — separate assumed skills from concepts developed inside the deck.
  Resolve consequential ambiguities from context first. State reasonable assumptions and ask only
  when a missing choice would materially change the outcome or prerequisite chain.
- **Final assessment** — identify a new case, observable result or reasoning standard that
  distinguishes independent transfer from replay. Map each substantial outcome to a place where
  it is both developed and assessed.
- **Dependencies** — work backwards from that task. Identify the concepts, mechanisms and tools
  required to solve it. Group them into coherent units. Explain which earlier result or reasoning
  each later unit needs. Avoid imposing a conventional chapter count.
- **Evidence** — verify material version and behavior assumptions narrowly against primary sources.
  Distinguish established facts, teaching choices and uncertainty. Record assumptions that constrain
  the curriculum. Keep adjacent research outside the learning contract.

For example, comparing two file layouts requires knowing how to hold a query's result constant.
Teach that check before attributing changes in I/O to the layout.

Audit goal → outcomes → dependencies → practice → assessment. Repair cycles, unstated prerequisites,
terminology drift, orphan outcomes and unsupported assumptions. Hand the baseline to
`adudeck-deck-build` only for requested implementation. Reuse the overview for persisted decisions.
A curriculum-only request needs no chapter files or new planning format.

## Handle discoveries

- A local gap in explanation, practice or observation goes back to the author or playground.
- A prerequisite, outcome, dependency, version or scope change needs a curriculum decision.
  State the evidence, affected baseline and smallest justified change. Explain why local repair
  cannot solve it. Account for downstream assessments as well as directly affected units.
- Defer or split adjacent topics that do not support an existing goal.

Accept, reject, defer or split each proposed change. Retain unaffected work. After acceptance,
update the baseline, mark stale downstream material for the build owner and audit coverage again.
Never silently relax the user's requirements. Learning decisions do not change workspace metadata,
deck state, publication authority or the execution scope of `mols-rpi`.
