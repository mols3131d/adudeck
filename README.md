# adudeck

**Agentic Education Deck** — AI 에이전트와 함께 공부하기 위한 개인 학습 workspace.

학습 주제를 deck 단위로 정리하고, AI가 생성·보조한 설명·예제·연습 자료를 활용해 학습·탐구·복습한다. 필요하면 공개된 외부
자료도 참고한다.

이 저장소는 개인적인 학습과 실험을 위한 공간이며, 서비스·사업·교육 상품·공식 교육과정을 제공하기 위한 프로젝트가 아니다.

## Layout

```text
.rulesync/           # canonical agent assets
decks/               # default filesystem deck storage
docs/                # repository-wide human-facing docs
tools/               # reusable learning utilities
rulesync.jsonc        # shared agent projection configuration
mise.toml             # toolchain and repository tasks
pyproject.toml        # uv-managed Python project
uv.lock               # reproducible Python lock
```

## Start

Git, Bash, mise가 있는 환경에서 저장소 루트로 이동해 실행한다.

```bash
mise run setup
mise run check
```

`setup`은 도구를 설치하고 프로젝트별 Python 가상환경, Git 훅, 로컬 에이전트 파일을 준비한다.
`check`는 기존 에이전트 파일을 다시 만들지 않고 소스와 테스트를 검증한다.
브랜치를 바꾼 뒤 에이전트 파일이 오래됐다는 메시지가 나오면 `mise run rulesync:generate`로 갱신한다.

VS Code에서는 `Terminal > Run Task...`에서 `adudeck: bootstrap`, `adudeck: check`, `adudeck: format`을 실행할 수 있다.

## Working Model

- 별도 지시가 없으면 deck은 `decks/`에서 filesystem으로 관리한다.
- 다른 storage는 사용자가 현재 deck 또는 작업에 대해 명시적으로 지정한 경우에만 사용한다.
- deck의 storage와 state 원칙은 [`docs/decks.md`](docs/decks.md)를 따른다.
- directory 사용법은 가까운 `README.md`에, repository-wide 정책은 `docs/`에 둔다.
- 루트 `AGENTS.md`는 추적하는 repository 진입점이며, scoped Rules와 Skills의 canonical source는 `.rulesync/`다.
  생성된 native 파일은 직접 수정하거나 Git에 추가하지 않는다.

덱을 찾을 때는 `mise run deck:list`, 덱 구조와 링크를 확인할 때는 `mise run deck:check`를 사용한다.
생성·이동과 실습 테스트는 [덱 제작과 검증](docs/deck-authoring.md)을 참고한다.

## 작업 관리

[이슈](https://github.com/mols3131d/adudeck/issues)와 [PR](https://github.com/mols3131d/adudeck/pulls)에서 기존 작업을
먼저 찾는다. 새 작업은 [이슈 양식](https://github.com/mols3131d/adudeck/issues/new/choose)으로 등록하고, 공개 전인
작업은 [비공개 작업 보드](https://github.com/users/mols3131d/projects/10)에 초안으로 남긴다.

[착수 가능](https://github.com/users/mols3131d/projects/10/views/2)에서 다음 작업을 고른다. 학습 자료는 `main`에서
해당 범위를 바로 공부할 수 있을 때 완료한다. 작업 분류와 검증 기준은 [작업 관리 절차](docs/work-management.md)를 따른다.

## Automation

- 빠르게 설정과 스크립트 검사하기 — `mise run check smoke scripts`
- 특정 덱만 테스트하기 — `mise run test langchain-deck`
- 포맷 수정하기 — `mise run format`

설정 복구, 버전 업데이트, CI의 테스트 선택 기준은 [자동화 문서](docs/automation.md)를 참고한다.

## Docs

- [`docs/VISON.md`](docs/VISON.md) — workspace vision과 learning principles
- [`docs/README.md`](docs/README.md) — 문서 배치와 정책 index
- [`docs/decks.md`](docs/decks.md) — deck storage, state, content 원칙
- [`docs/automation.md`](docs/automation.md) — local/CI/cloud automation 경계
