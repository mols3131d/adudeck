# Automation Policy

자동 수정은 명시적인 format task와 local hook에 한정한다. CI는 추적 중인 source를 변경하지 않고 검증한다.

## Ownership

| 영역 | 도구 | 책임 |
| --- | --- | --- |
| task entrypoint | mise | 사람, editor, CI가 호출하는 repository task와 orchestration |
| multi-step workflow | `scripts/` | formatting, testing, setup, update의 실행 순서와 failure boundary |
| Python project | uv | dependency, lock, `.venv` |
| Bash | shfmt, ShellCheck | 저장소 스크립트 포맷과 정적 검사 |
| GitHub Actions | actionlint | 워크플로 문법과 표현식 검사 |
| Markdown | rumdl | auto-format |
| JSON/JSONC | Biome | auto-format/check |
| TOML | Tombi | auto-format/lint |
| Git hooks | Lefthook | staged auto-fix와 local guard |
| agent assets | Rulesync | canonical scoped Rules/Skills에서 local target-native projection 생성과 Git exclude 관리 |

## Local

### 초기 설정과 복구

Git, Bash, mise를 준비하고 저장소 루트에서 `mise run setup`을 실행한다. 설정 파일을 신뢰할지 묻는 경우 먼저
`mise.toml`을 검토한다.

1. mise가 선언된 버전의 도구를 설치한다.
1. uv가 루트와 `tools/`, 활성 `decks/` 바로 아래에서 잠금 파일이 있는 Python 프로젝트를 각각 동기화한다.
   동기화 중에는 상위 셸의 `UV_PROJECT_ENVIRONMENT`와 `VIRTUAL_ENV`를 해제하고 프로젝트별 `.venv`를 사용한다.
   `setup`은 `--locked --inexact`로 필수 의존성을 맞추면서 기존 실습용 선택 패키지를 유지한다.
1. 기존 Git 커밋 템플릿이 없으면 `.gitmessage`를 설정하고 Lefthook으로 로컬 훅을 설치한다.
1. Rulesync가 Git의 `info/exclude`를 구성하고 잠긴 외부 스킬을 복원한 뒤 로컬 에이전트 파일을 생성한다.

중간에 실패하면 원인을 해결한 뒤 `setup`을 다시 실행한다. 잠금 파일이 맞지 않으면 먼저 선언과 잠금 파일의
변경 내역을 확인한다. 에이전트 파일만 오래됐다면 `mise run rulesync:generate`로 다시 생성한다.

도구 버전, Python 의존성, 외부 스킬을 의도적으로 갱신할 때는 `mise run update`를 실행한다. Python은 3.14 계열을
유지한다. `update`에서는 기본 의존성에 없는 패키지가 제거될 수 있다. 실행 후 `mise.toml`, 각 `uv.lock`,
`rulesync.lock`의 변경을 검토하고 `mise run check`로 검증한다.

### 일상 작업

| 명령 | 실행 범위 |
| --- | --- |
| `mise run check` | 포맷, 훅 설정, 기존 에이전트 파일, 기본 테스트 전체 |
| `mise run check smoke scripts` | 동일한 공통 검사와 루트 Python, 자동화 스크립트 테스트 |
| `mise run test langchain-deck` | 지정한 테스트만 실행. 여러 대상을 공백으로 구분할 수 있다. |
| `mise run format:check` | Bash, Markdown, JSON/JSONC, TOML 포맷 검사 |
| `mise run format` | 포맷 수정 |

`check`는 추적 파일과 에이전트 파일을 수정하지 않는다. 테스트는 `uv run --locked`로 실행하므로 필요한 경우
가상환경과 캐시가 갱신된다. 로컬 커밋 훅은 스테이징한 파일의 포맷을 수정하고 다시 스테이징한다.

## CI

CI는 `ci/validated` 단일 상태 보고를 유지하면서 변경 영향 범위에 비례해 검증한다.

- `mise run ci:fast`는 로컬 에이전트 파일을 생성한 다음 `mise run check`를 실행한다. CI는 `CI_TEST_TARGETS`로
  테스트 범위를 전달하며 `smoke`와 `scripts`는 항상 포함한다.
- branch push는 `origin/main` 대비 변경 경로(`scripts/test.sh --ci-scope`)를 계산해 영향받는 subproject test와
  OpenTelemetry external runtime acceptance만 선택 실행한다. 파일을 옮기면 이전 경로와 새 경로를 모두 반영한다.
  로컬에서는 `mise run test --ci-scope origin/main`으로 커밋 전 변경까지 포함한 범위를 확인한다.
- 공통 설정(`mise.toml`, `pyproject.toml`, `uv.lock`, `scripts/*`, `.github/workflows/*`)이나 미분류 경로가 변경되면,
  또는 `main` push·`workflow_dispatch`·base 비교 불가 시에는 전체 테스트와 external acceptance로 fail-safe 확장한다.
- CI는 포맷 불일치와 HEAD 대비 추적 파일 변경을 오류로 보고한다. 자동 commit/push는 하지 않는다.
- Rulesync 생성물은 `info/exclude`로 미추적 상태를 유지한다. 루트 `AGENTS.md`는 추적되는 entrypoint이므로
  Rulesync의 자동 orphan 삭제를 비활성화하며, 사용하지 않는 projection은 경로를 검토한 후 명시적으로 retire한다.

## Tests

언어나 runtime이 실제로 사용될 때만 최소 테스트를 추가한다.

- Python/TypeScript 같은 code에는 작은 smoke/unit test부터 시작한다.
- `scripts` 테스트는 각 Bash 파일을 `bash -n`으로 검사하고 ShellCheck, actionlint, CI 범위 선택 테스트를 실행한다.
  [덱 검사와 관리 명령의 회귀 테스트](deck-authoring.md)도 포함한다.
- `scripts/deck-tests.txt`에 등록된 덱은 어느 상태에서 변경해도 해당 테스트를 선택한다.
  미등록 실행 코드 변경은 전체 검사로 확장한다. 기존 미등록 보관 자료와 수동 Airflow 실습은 예외다.
- test framework, coverage, matrix는 실제 failure mode가 생길 때 확장한다.
- 테스트 수 자체를 목표로 하지 않는다.

## Cloud and API

LLM, chatbot, external API처럼 호출 비용이 발생하는 검증은 fast CI와 분리한다.

- 기본 PR push에서 자동 호출하지 않는다.
- 별도 workflow나 explicit trigger를 사용한다.
- case/request/token/cost budget을 실행 코드에서 제한한다.
- cloud smoke와 full eval은 실제 eval harness가 생긴 뒤 추가한다.

즉, **cheap checks are automatic; expensive checks are explicit**이 기본 경계다.
