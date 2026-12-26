"""Filesystem deck operations. Run from the repository through mise run deck:*."""

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit

from markdown_it import MarkdownIt

ROOT = Path(__file__).resolve().parents[1]
STATES = {
    "active": Path("decks"),
    "backlog": Path("decks/_backlog"),
    "archive": Path("decks/_archive"),
}
NAME = re.compile(r"[a-z0-9]+(?:_[a-z0-9]+)*(?:-[a-z0-9]+(?:_[a-z0-9]+)*)+")
MARKDOWN = MarkdownIt("commonmark").enable("table")


def inventory() -> dict[str, Path]:
    found = {}
    for state, base in STATES.items():
        if base.is_symlink():
            raise ValueError(f"상태 디렉터리는 심볼릭 링크일 수 없습니다. {base}")
        if not base.exists() and state != "active":
            continue
        for path in sorted(base.iterdir()):
            if path.name.startswith(".") or (
                state == "active" and path.name.startswith("_")
            ):
                continue
            if path.is_symlink():
                raise ValueError(f"덱 경로에 심볼릭 링크를 사용할 수 없습니다. {path}")
            if not path.is_dir():
                continue
            if path.name in found:
                raise ValueError(f"덱 중복 — {found[path.name]} / {path}")
            found[path.name] = path
    return found


def registry() -> dict[str, tuple[str, str]]:
    entries = {}
    targets = set()
    for line in Path("scripts/deck-tests.txt").read_text().splitlines():
        name, target, runner = line.split()
        if not NAME.fullmatch(name) or not re.fullmatch(r"[a-z0-9-]+-deck", target):
            raise ValueError(f"테스트 등록 이름 오류 — {line}")
        if runner != "run_" + target.replace("-", "_") and not re.fullmatch(
            r"[a-zA-Z0-9_][a-zA-Z0-9_/-]*\.py", runner
        ):
            raise ValueError(f"테스트 실행 경로 오류 — {line}")
        if name in entries or target in targets:
            raise ValueError(f"테스트 등록 중복 — {name} / {target}")
        entries[name] = target, runner
        targets.add(target)
    return entries


def documents(root: Path):
    for folder, dirs, files in root.walk():
        dirs[:] = [
            d
            for d in dirs
            if not d.startswith(".") and d not in {"__pycache__", "node_modules"}
        ]
        for name in files:
            doc = folder / name
            if (
                doc.suffix.lower() == ".md"
                and name != "AGENTS.md"
                and not doc.is_symlink()
            ):
                yield doc


def link_errors(doc: Path):
    for block in MARKDOWN.parse(doc.read_text(encoding="utf-8")):
        for token in block.children or ():
            if token.type not in ("link_open", "image"):
                continue
            href = token.attrGet("href" if token.type == "link_open" else "src")
            url = urlsplit(href)
            if url.scheme or url.netloc or not url.path:
                continue
            path = unquote(url.path)
            dest = Path(path[1:]) if path.startswith("/") else doc.parent / path
            if not dest.resolve().is_relative_to(Path.cwd()) or not dest.exists():
                line = (block.map or [0])[0] + 1
                yield f"{doc}:{line} — 링크 대상을 확인하세요. {href}"


def warn_chapters(path: Path):
    # File names can suggest a confusing reading order, but cannot decide it.
    numbers = {}
    for entry in sorted((path / "textbook").glob("*")):
        match = re.match(r"(\d+)[_-]", entry.name)
        if match and (entry.is_dir() or entry.suffix == ".md"):
            numbers.setdefault(match[1], []).append(entry.name)
    for number, siblings in numbers.items():
        if len(siblings) > 1:
            print(
                f"확인 권장 — {path}/textbook의 {number}번 항목 {', '.join(siblings)}. "
                "같은 장의 본문과 해설이면 한 디렉터리에 묶으세요.",
                file=sys.stderr,
            )


def check(decks, tests, name=None):
    errors = []
    if name is None:
        for missing in tests.keys() - decks.keys():
            errors.append(f"등록된 덱을 찾지 못했습니다. {missing}")
    for key, path in decks.items():
        if name and key != name:
            continue
        if not NAME.fullmatch(key):
            errors.append(f"{path} — docs/decks.md의 이름 규칙을 확인하세요.")
        if not (path / "README.md").is_file() or (path / "README.md").is_symlink():
            errors.append(f"{path}/README.md 누락")
        if path.parent != STATES["archive"]:
            warn_chapters(path)
        project = path / "pyproject.toml"
        lock = path / "uv.lock"
        if key in tests:
            _, runner = tests[key]
            if runner.endswith(".py") and not (path / runner).is_file():
                errors.append(f"등록된 테스트 파일 누락 — {path / runner}")
        if (
            key in tests
            or lock.exists()
            or (project.exists() and path.parent != STATES["archive"])
        ):
            if not project.is_file() or not lock.is_file():
                errors.append(f"{path} — pyproject.toml과 uv.lock이 모두 필요합니다.")
            else:
                result = subprocess.run(
                    ["uv", "lock", "--offline", "--check", "--project", path],
                    check=False,
                    env={
                        k: v
                        for k, v in os.environ.items()
                        if k not in ("VIRTUAL_ENV", "UV_PROJECT_ENVIRONMENT")
                    },
                    capture_output=True,
                    text=True,
                )
                if result.returncode:
                    errors.append(
                        f"{path} — uv.lock 확인 실패\n{result.stderr.strip()}"
                    )
        for doc in documents(path):
            errors.extend(link_errors(doc))
    if name is None:
        for doc in [
            Path("README.md"),
            *documents(Path("docs")),
            *(p / "README.md" for p in STATES.values()),
        ]:
            if doc.is_file():
                errors.extend(link_errors(doc))
    if errors:
        raise ValueError("\n".join(errors))


def create(name, state, title):
    if title and len(title.splitlines()) != 1:
        raise ValueError("덱 제목은 한 줄로 적어 주세요.")
    if not NAME.fullmatch(name):
        raise ValueError("덱 이름 예시 — data_engineering-duckdb")
    dest = STATES[state] / name
    dest.mkdir(parents=True, exist_ok=False)
    try:
        (dest / "README.md").write_text(f"# {title or name}\n", encoding="utf-8")
    except OSError:
        dest.rmdir()
        raise
    print(dest / "README.md")


def move(decks, tests, name, state):
    source = decks[name]
    dest = STATES[state] / name
    if dest.exists() or dest.is_symlink():
        raise ValueError(f"이미 존재하는 경로입니다. {dest}")
    dest.parent.mkdir(exist_ok=True)
    source.rename(dest)
    try:
        check(inventory(), tests)
    except BaseException:
        dest.rename(source)
        print(f"이동 취소 — {source} 복구", file=sys.stderr)
        raise
    print(f"{source} -> {dest}")
    if (dest / ".venv").exists():
        print(
            "이동한 .venv의 실행 파일에 이전 경로가 남을 수 있습니다. 덱 루트에서 uv run --locked로 확인하세요.",
            file=sys.stderr,
        )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("list").add_argument("query", nargs="?", default="")
    new = commands.add_parser("new")
    new.add_argument("name")
    new.add_argument("--state", choices=STATES, default="active")
    new.add_argument("--title")
    change = commands.add_parser("move")
    change.add_argument("name")
    change.add_argument("state", choices=STATES)
    for command in ("check", "test"):
        commands.add_parser(command).add_argument("name", nargs="?")
    args = parser.parse_args()
    decks, tests = inventory(), registry()
    if args.command == "list":
        for name, path in decks.items():
            if args.query.casefold() in name.casefold():
                state = next(s for s, base in STATES.items() if base == path.parent)
                print(f"{state:8} {path}/README.md  {tests.get(name, ('-',))[0]}")
        return
    name = args.name
    if args.command == "new":
        if name in decks:
            raise ValueError(f"기존 덱을 확인하세요. {decks[name]}/README.md")
        create(name, args.state, args.title)
        return
    if name is not None and name not in decks:
        raise ValueError(f"덱을 찾지 못했습니다. {name}")
    if args.command == "move":
        move(decks, tests, name, args.state)
        return
    check(decks, tests, name)
    print(f"덱 검사 통과 — {name or str(len(decks)) + '개'}", flush=True)
    if args.command == "test":
        if name and name not in tests:
            raise ValueError(f"등록된 테스트가 없습니다. {name}")
        targets = [tests[key][0] for key in ([name] if name else tests)]
        if not targets:
            raise ValueError("등록된 테스트가 없습니다.")
        raise SystemExit(subprocess.call(["bash", "scripts/test.sh", *targets]))


if __name__ == "__main__":
    os.chdir(ROOT)
    try:
        main()
    except (OSError, ValueError) as exc:
        sys.exit(str(exc))
