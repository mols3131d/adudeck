# Decks

덱은 하나의 학습 주제를 독립적으로 다루는 작업 단위다. 별도 지시가 없으면 이 저장소의 `decks/`에서 관리한다.

## State

파일시스템에서는 덱의 위치가 상태를 나타낸다.

| 상태                   | 위치                     | 기준                                                      |
| ---------------------- | ------------------------ | --------------------------------------------------------- |
| active                 | `decks/<name>/`          | 현재 학습하거나 수정·확장 중이다.                         |
| [backlog](./_backlog/) | `decks/_backlog/<name>/` | 지금은 진행하지 않지만 후속 학습, 보충, 변경 계획이 있다. |
| [archive](./_archive/) | `decks/_archive/<name>/` | 현재 진행 중이거나 예정된 작업이 없다.                    |

작업 계획이 바뀌면 세 상태 사이에서 덱 디렉터리 전체를 옮긴다. 같은 덱을 여러 상태에 동시에 두지 않는다.
`decks/` 바로 아래에서 이름이 `_`로 시작하는 디렉터리는 덱이 아닌 관리용 공간으로 예약한다.

## Storage

다른 저장소는 사용자가 현재 덱이나 작업에 대해 명시적으로 지정한 경우에만 사용한다. 에이전트가 임의로 외부 저장소를
선택하거나 덱을 이동, 복제, 미러링, 동기화하지 않는다.

어느 저장소에서든 한 덱의 학습 자료는 한 묶음으로 유지한다. 파일시스템이 아닌 경우에도 해당 저장소의 정책에 따라
위 세 상태를 같은 의미로 표현한다.

## Naming

Filesystem deck directory name은 다음 형식을 기본으로 한다.

```text
<domain>[-<subdomain>]-<topic>[-<extension>...]
```

- `-`는 의미 필드의 경계를 구분한다.
- `_`는 하나의 필드 안에서 띄어쓰기를 표현한다.
- `subdomain`과 `extension`은 필요한 경우에만 사용한다.
- 현재 구분할 필요가 없는 난이도나 범위 suffix를 선제적으로 붙이지 않는다.

예: `language-c`, `data_engineering-duckdb_python`.

## Layout

Filesystem deck의 root는 작은 semantic surface만 공유한다.

```text
<deck>/
├── README.md
├── textbook/
├── playground/
└── tests/
```

- `README.md`는 deck의 entrypoint다. 작은 deck은 `README.md`만으로 충분할 수 있다.
- `textbook/`은 `README.md`에서 분리된 primary textbook material과 그에 필요한 supporting resource의 기본 위치다.
- `playground/`는 hands-on investigation artifact와 그에 필요한 supporting resource의 기본 위치다.
- 덱의 자동화 테스트와 검증 스크립트는 해당 덱의 `tests/`에 모은다. 테스트가 있을 때만 만들고 필요할 때 직접 실행한다.
- `textbook/`과 `playground/`는 optional이다. 현재 material이 요구할 때만 생성한다.
- 각 surface의 내부 구조는 해당 deck이 소유한다. Flat file과 nested directory를 모두 허용하며, 하나의 응집된 학습
  단위가 여러 file이나 resource를 함께 가져야 하면 directory로 bundle할 수 있다.
- 내부 directory 이름이나 단계, chapter, bundle taxonomy를 repository-wide 규칙으로 표준화하지 않는다. 이미 선택한
  내부 구조가 있다면 구체적인 학습 필요가 생기기 전까지 그 deck 안의 일관성을 우선한다.
- 다른 top-level directory도 구체적인 deck-local 책임이 있을 때 사용할 수 있다. `textbook/`이나 `playground/`와 같은
  책임을 나누는 competing namespace는 새로 만들지 않는다.
- 기존 deck의 다른 naming이나 layout은 명시적으로 migration하기 전까지 그 deck 안의 일관성을 유지한다. Migration을
  시작하면 같은 책임을 legacy namespace와 canonical surface에 나누지 말고 해당 책임 전체를 일관되게 수렴시킨다.

## Content

- deck 내부 link는 relative path를 우선한다.
- movable deck 내부에는 repository 위치에 의존하는 공통 정책 link를 두지 않는다.
- directory와 file은 현재 content가 요구할 때 만든다. 예상되는 미래 구조를 미리 만들지 않는다.
- 공통 repository policy를 deck마다 복사하지 않는다.

## Boundary

Deck content는 해당 deck의 목표와 학습 내용만 설명한다. repository 전체의 운영 정책은 `docs/`가 담당하고, agent 실행
규칙의 canonical source는 `.rulesync/`가 담당한다.
