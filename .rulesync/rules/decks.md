---
root: false
description: Rules for learning decks and their state.
globs:
  - decks/**/*
agentsmd:
  subprojectPath: decks
---

# Deck Rules

Apply only to work under `decks/`.

- Treat each directory directly under `decks/` that does not start with `_` as an active learning deck.
- Treat `_backlog/` and `_archive/` as management namespaces, not decks.
- Keep a deck self-contained and focused on its learning scope.
- Prefer relative links within a deck so moving it between state locations preserves internal references.
- Do not create new decks or management namespaces without a concrete learning need.
- Move the whole deck directory when its state changes; do not keep copies in multiple states.
- Defer `_backlog/` and `_archive/` behavior to their state-specific rules.
- Before creating a deck, compare intended outcomes with existing decks in all states. Reuse matching work.
- State the working directory. Keep deck commands relative to the deck root and links portable across moves.
- Verify runnable learning paths at the claimed level. Separate predictions from observations and disclose unrun steps.
- Keep large data generation, paid services and live calls outside default tests. Use bounded fixtures for routine
  checks.
- Report what material is ready and what remains unverified. Do not record personal study progress or infer mastery.
