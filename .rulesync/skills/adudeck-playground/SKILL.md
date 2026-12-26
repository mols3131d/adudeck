---
name: adudeck-playground
description: >-
  Design, implement or review hands-on investigations where learners manipulate an input,
  inspect state, diagnose failures or test predictions. Use for executable labs and observation
  design. Leave curriculum decisions and the surrounding textbook narrative to their owners.
targets: ["claudecode", "codexcli", "copilot", "copilotcli", "antigravity-ide", "antigravity-cli"]
---

# Adudeck Playground

Start from an accepted outcome. Choose the smallest experiment that makes its mechanism
observable. Coordinate the learner narrative with `adudeck-textbook-write` and route curriculum
changes to `adudeck-deck-curriculum`.

## Design the investigation

1. **Predict.** Specify what should change, what should remain invariant and a plausible wrong
   prediction. Give the learner time to commit to an answer before showing observations.
1. **Observe.** Make the relevant state, execution path or side effect visible. Prefer a few
   related observations tied to the same input. Expose intermediate state if the final result
   conceals the mechanism. Identify internal diagnostics and disclose instrumentation effects.
1. **Intervene.** For a causal claim vary one relevant input while controlling other conditions.
   For comparisons name confounders. For diagnostics limit claims to what the probe can show.
   Change the learner's reasoning, not merely the spelling of a command.
1. **Interpret.** Reconcile expected and observed behavior, including alternative causes, setup
   and version differences. Ask the learner to transfer the reasoning to a new case.

## Implement and validate

Use isolated disposable state and synthetic inputs when possible. Make setup, working directory,
execution, observation, reset, dependency versions and cleanup clear. Limit cleanup to lab-owned
resources. Automate incidental preparation while preserving learner choices. Verify unstable APIs
against primary documentation and pin versions when observation fidelity depends on them.

Choose meaningful cases from these checks. Do not invent risky effects for coverage.

| Case | Evidence to establish |
| --- | --- |
| Normal | Run the documented commands and match the observation the explanation uses. |
| Counterexample | Change an assumption and check the predicted difference and invariant, even when both runs exit successfully. |
| Failure | In isolation provoke a relevant failure, verify its cause, partial effects and propagation. |
| Rerun | Reset or repeat a stateful operation. Inspect what persisted, what was repeated and what recovery restored. |

For example, adding a non-null filter can silently change a denominator. Check the row counts
and resulting rate, then deliberately break the baseline in a temporary copy to verify the test
detects it. Use durable semantic assertions and avoid matching unrelated log formatting.

Register inexpensive repeatable tests through the repository's deck test mechanism where useful.
Keep expensive and external paths separate. State exactly which checks ran, what was observed,
and which claims remain unverified. Syntax, setup, component execution, complete execution and
learner-visible evidence are distinct. Return material limits to `adudeck-deck-build`.
