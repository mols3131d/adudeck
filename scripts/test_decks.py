"""Exercise the deck commands and regression boundaries without touching real decks."""

import os
import shutil
import subprocess
import sys
import unittest
from contextlib import chdir
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

import decks


class DeckCommands(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.enterContext(chdir(temp.name))
        Path("decks").mkdir()
        Path("scripts").mkdir()
        for script in ("decks.py", "test.sh"):
            shutil.copy(decks.ROOT / "scripts" / script, "scripts")
        self.registry = Path("scripts/deck-tests.txt")
        self.registry.write_text("")

    def cli(self, *args, fail=False):
        result = subprocess.run(
            [sys.executable, "scripts/decks.py", *args],
            check=False,
            text=True,
            capture_output=True,
        )
        if fail:
            self.assertNotEqual(result.returncode, 0, args)
            return result.stderr
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout

    def test_create_minimal_move_and_find(self):
        self.cli("new", "data-demo", "--title", "My demo")
        source = Path("decks/data-demo")
        self.assertEqual(list(source.iterdir()), [source / "README.md"])
        self.assertEqual((source / "README.md").read_text(), "# My demo\n")
        (source / ".env").write_text("fixture")
        for state in ("backlog", "archive", "active"):
            self.cli("move", source.name, state)
            self.assertFalse(source.exists())
            source = decks.STATES[state] / source.name
            self.assertEqual((source / ".env").read_text(), "fixture")
            self.assertIn(f"{source}/README.md", self.cli("list", "demo"))
        self.assertIn(
            "등록된 테스트가 없습니다", self.cli("test", source.name, fail=True)
        )

    def test_reject_invalid_name_and_cross_state_collision(self):
        for name in ("../outside-deck", "_archive", "topic", "demo--deck", "a-b/c"):
            with self.subTest(name=name):
                self.cli("new", name, fail=True)
        self.assertFalse(Path("outside-deck").exists())
        self.cli("new", "data-demo", "--state", "archive")
        self.assertIn("기존 덱", self.cli("new", "data-demo", fail=True))
        Path("decks/data-demo").mkdir()
        self.assertIn("중복", self.cli("check", fail=True))
        self.cli("move", "data-demo", "backlog", fail=True)
        self.assertTrue(Path("decks/_archive/data-demo/README.md").exists())

    def test_refuse_symlink_destination(self):
        self.cli("new", "data-demo")
        Path("outside").mkdir()
        Path("decks/_archive").symlink_to(Path("../outside"), target_is_directory=True)
        self.cli("move", "data-demo", "archive", fail=True)
        self.assertFalse(Path("outside/data-demo").exists())

    def test_markdown_links_images_and_references(self):
        root = Path("decks/data-demo")
        root.mkdir()
        self.assertIn("README.md", self.cli("check", fail=True))
        (root / "README.md").write_text(
            "[doc][ref] ![figure](x.png) [web](https://example.com) [here](#here)\n\n"
            "[ref]: file%20name.md#section\n\n"
            "`[sample](unused)`\n\n```md\n[example](unused)\n```\n"
        )
        doc = root / "file name.md"
        doc.touch()
        (root / "x.png").touch()
        self.cli("check")
        doc.unlink()
        (root / "x.png").unlink()
        errors = self.cli("check", fail=True)
        self.assertIn("README.md:1", errors)
        self.assertIn("file%20name.md", errors)
        self.assertIn("x.png", errors)
        self.assertNotIn("unused", errors)

    def test_chapter_number_warning_is_advisory(self):
        self.cli("new", "data-demo")
        chapter = Path("decks/data-demo/textbook")
        chapter.mkdir()
        (chapter / "01-scan.md").touch()
        (chapter / "01-check.md").touch()
        result = subprocess.run(
            [sys.executable, "scripts/decks.py", "check"],
            capture_output=True,
            text=True,
            check=True,
        )
        self.assertIn("01번", result.stderr)
        folder = chapter / "01-scan"
        folder.mkdir()
        (chapter / "01-scan.md").rename(folder / "README.md")
        (chapter / "01-check.md").rename(folder / "solutions.md")
        result = subprocess.run(
            [sys.executable, "scripts/decks.py", "check"],
            capture_output=True,
            text=True,
            check=True,
        )
        self.assertEqual(result.stderr, "")

    def test_failed_move_rolls_back_on_incoming_link(self):
        self.cli("new", "data-demo")
        Path("README.md").write_text("[deck](decks/data-demo/README.md)")
        self.assertIn(
            "README.md:1", self.cli("move", "data-demo", "backlog", fail=True)
        )
        self.assertTrue(Path("decks/data-demo/README.md").exists())
        self.assertFalse(Path("decks/_backlog/data-demo").exists())

    def test_registry_requires_locked_project_and_existing_runner(self):
        self.cli("new", "data-demo")
        line = "data-demo demo-deck tests/check.py\n"
        self.registry.write_text(line * 2)
        self.assertIn("중복", self.cli("check", fail=True))
        self.registry.write_text(line)
        errors = self.cli("check", fail=True)
        self.assertIn("uv.lock", errors)
        self.assertIn("tests/check.py", errors)
        self.registry.write_text("data-demo demo-deck ../escaped.py\n")
        self.cli("check", fail=True)

    def test_one_registration_drives_selection_and_execution(self):
        self.cli("new", "data-demo", "--state", "backlog")
        root = Path("decks/_backlog/data-demo")
        (root / "pyproject.toml").write_text(
            '[project]\nname = "demo"\nversion = "0.1"\nrequires-python = ">=3.14"\n'
        )
        subprocess.run(
            ["uv", "lock", "--offline", "--project", root],
            capture_output=True,
            check=True,
        )
        self.registry.write_text("data-demo demo-deck check.py\n")
        run = root / "check.py"
        run.write_text("print('fixture ran')\n")
        scope = subprocess.run(
            ["bash", "scripts/test.sh", "--ci-scope", "--stdin"],
            input="decks/data-demo/check.py\ndecks/_backlog/data-demo/check.py",
            text=True,
            capture_output=True,
            check=True,
        )
        self.assertIn("test_targets=smoke demo-deck scripts\n", scope.stdout)
        self.assertIn("otel_acceptance=false", scope.stdout)
        # A fixture has no mise.toml. Reloading mise here can drop the caller's uv.
        mise = Path("scripts/mise")
        mise.write_text("#!/bin/sh\necho 'unexpected mise reload' >&2\nexit 1\n")
        mise.chmod(0o755)
        with patch.dict(
            os.environ, PATH=f"{mise.parent.resolve()}{os.pathsep}{os.environ['PATH']}"
        ):
            self.assertIn("fixture ran", self.cli("test", "data-demo"))
        run.write_text("raise SystemExit('intentional failure')\n")
        self.assertIn("intentional failure", self.cli("test", fail=True))
        with (root / "pyproject.toml").open("a") as output:
            output.write('dependencies = ["unavailable-adudeck-test-package"]\n')
        self.assertIn("uv.lock", self.cli("check", fail=True))
