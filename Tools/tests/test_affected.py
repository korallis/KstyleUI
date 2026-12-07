"""Tests for Tools/regression/affected.py and run-all.sh --affected: picking the Lua tests a change can reach."""

import contextlib
import hashlib
import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

REGRESSION = Path(__file__).resolve().parents[1] / "regression"
sys.path.insert(0, str(REGRESSION))
import affected  # noqa: E402

BASH = shutil.which("bash")
GIT_ENV = {
    "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@example.com",
    "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@example.com",
    "GIT_CONFIG_GLOBAL": os.devnull, "GIT_CONFIG_SYSTEM": os.devnull,
}


def record(files=(), listings=(), names=(), sha="", idle=(), seen=None):
    made = {"files": sorted(files), "idle": sorted(idle), "listings": sorted(listings), "names": sorted(names), "sha": sha}
    if seen is not None:
        made["seen"] = seen
    return made


def lua():
    for candidate in (shutil.which("lua5.1"), os.path.expanduser("~/.local/bin/lua5.1"), shutil.which("luajit")):
        if candidate and os.access(candidate, os.X_OK):
            return candidate
    return None


class RecordFromTraceTest(unittest.TestCase):
    def test_keeps_repository_files_and_drops_outside_ones(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "repo"
            text = "\n".join([
                "f Core/Init.lua", "f ./Core/./Init.lua", f"f {root / 'Core/Scale.lua'}", f"f {Path(tmp) / 'other.lua'}", "f ../up.lua",
            ])
            result = affected.record_from_trace(text, root)
        self.assertEqual(result["files"], ["Core/Init.lua", "Core/Scale.lua"])

    def test_a_file_on_another_windows_drive_is_outside_the_repository(self):
        # Bug fix: on the windows-latest runner Lua lives on C: and the project on D:, and relpath raised ValueError.
        import ntpath
        text = "\n".join(["f C:\\Users\\runneradmin\\lua\\strict.lua", "f D:\\a\\KstyleUI\\KstyleUI\\Core\\Init.lua"])
        with mock.patch.object(affected.os, "path", ntpath), mock.patch.object(affected.os, "sep", "\\"):
            result = affected.record_from_trace(text, "D:\\a\\KstyleUI\\KstyleUI")
        self.assertEqual(result["files"], ["Core/Init.lua"])

    def test_a_language_file_run_with_no_game_language_is_idle_unless_the_test_also_reads_it(self):
        # Intent: the approved faster-gate plan, a language file change runs only the tests it can reach.
        text = "\n".join(["s Core/Locales/deDE.lua", "s Core/Locales/frFR.lua", "f Core/Locales/frFR.lua", "f Core/Init.lua"])
        result = affected.record_from_trace(text, "/work/repo")
        self.assertEqual(result["idle"], ["Core/Locales/deDE.lua"])
        self.assertEqual(result["files"], ["Core/Init.lua", "Core/Locales/frFR.lua"])

    def test_a_listing_records_its_folder_and_glob(self):
        text = "\n".join([
            "n ./KstyleUI_*", "n Tools/regression/perf", "n Tools/regression/fixtures/toc/Core/", "n .",
            "n Tools/render/scenes/gallery_*.lua", "n ../outside", "t *.lua",
        ])
        result = affected.record_from_trace(text, "/work/repo")
        self.assertEqual(result["listings"], [
            "*", "KstyleUI_*", "Tools/regression/fixtures/toc/Core/*", "Tools/regression/perf/*", "Tools/render/scenes/gallery_*.lua",
        ])
        self.assertEqual(result["names"], ["*.lua"])


class SelectTest(unittest.TestCase):
    tests = ["Tools/regression/test-" + name + ".lua" for name in ("a", "b", "c", "scan")]

    def cache(self, **changes):
        base = {
            self.tests[0]: record(["Core/Init.lua", "KstyleUI_A/A.lua", "KstyleUI_A/A.toc"]),
            self.tests[1]: record(["Core/Init.lua", "KstyleUI_B/B.lua", "Tools/regression/b_env.lua"]),
            self.tests[2]: record(["KstyleUI_C/C.lua"], listings=["KstyleUI_*", "KstyleUI_C/*.toc"]),
            self.tests[3]: record(["KstyleUI_A/A.lua"], names=["*.lua"]),
        }
        base.update(changes)
        return base

    def choose(self, changes, cache=None, guards=("test-scan",)):
        return affected.select(self.tests, changes, cache if cache is not None else self.cache(), guards)

    def stems(self, chosen):
        return sorted(Path(test).stem for test in chosen)

    def test_a_changed_file_selects_the_tests_that_load_it_and_the_guards(self):
        chosen, _ = self.choose({"KstyleUI_B/B.lua": "M"})
        self.assertEqual(self.stems(chosen), ["test-b", "test-scan"])
        self.assertEqual(chosen[self.tests[1]], "KstyleUI_B/B.lua changed")
        self.assertEqual(chosen[self.tests[3]], "source guard, always runs")

    def test_the_guards_run_even_when_nothing_they_load_changed(self):
        chosen, _ = self.choose({"docs/note.md": "M"})
        self.assertEqual(self.stems(chosen), ["test-scan"])

    def test_the_test_file_itself_selects_it(self):
        chosen, _ = self.choose({"Tools/regression/test-c.lua": "M"})
        self.assertEqual(chosen[self.tests[2]], "Tools/regression/test-c.lua itself changed")

    def test_a_shared_file_runs_everything_and_says_why(self):
        for path in ("Tools/regression/stubs/wow.lua", "Tools/regression/run_all.py", ".luacheckrc"):
            with self.subTest(path=path):
                chosen, notes = self.choose({path: "M"})
                self.assertEqual(self.stems(chosen), ["test-a", "test-b", "test-c", "test-scan"])
                self.assertIn(path, notes[0])

    def test_an_env_change_selects_only_readers_and_all_mandatory_guards(self):
        guards = ["Tools/regression/" + name + ".lua" for name in affected.GUARDS]
        tests = self.tests + guards
        cache = self.cache()
        cache.update({test: record(sha=affected.fingerprint(test)) for test in guards})
        chosen, _ = affected.select(tests, {"Tools/regression/b_env.lua": "M"}, cache)
        self.assertEqual(set(chosen), {self.tests[1], *guards})
        self.assertNotIn(self.tests[2], chosen, "an unrelated module must stay excluded")

    def test_an_env_change_with_missing_or_stale_records_runs_everything(self):
        for stale in (None, record(sha="old")):
            cache = self.cache()
            if stale is None:
                del cache[self.tests[2]]
            else:
                cache[self.tests[2]] = stale
            chosen, notes = self.choose({"Tools/regression/b_env.lua": "M"}, cache)
            self.assertEqual(set(chosen), set(self.tests))
            self.assertIn("record", notes[0])

    def test_a_file_that_half_the_tests_load_runs_everything(self):
        many = ["Tools/regression/test-{0}.lua".format(i) for i in range(20)]
        cache = {test: record(["Core/Init.lua"] if i < 10 else ["KstyleUI_X/X.lua"]) for i, test in enumerate(many)}
        chosen, notes = affected.select(many, {"Core/Init.lua": "M"}, cache, ())
        self.assertEqual(len(chosen), 20)
        self.assertIn("10 of 20", notes[0])
        few = {test: record(["KstyleUI_X/X.lua"] if i < 3 else []) for i, test in enumerate(many)}
        chosen, _ = affected.select(many, {"KstyleUI_X/X.lua": "M"}, few, ())
        self.assertEqual(len(chosen), 3, "a file few tests load selects only those tests")

    def test_a_language_file_selects_its_readers_and_not_the_tests_where_it_stayed_idle(self):
        # Intent: the approved faster-gate plan; before it, a language file every test loads ran every test.
        many = ["Tools/regression/test-{0}.lua".format(i) for i in range(20)]
        cache = {test: record(["Core/Locales/deDE.lua"] if i < 2 else ["Core/Init.lua"], idle=[] if i < 2 else ["Core/Locales/deDE.lua"])
                 for i, test in enumerate(many)}
        chosen, notes = affected.select(many, {"Core/Locales/deDE.lua": "M"}, cache, ())
        self.assertEqual(sorted(chosen), many[:2])
        self.assertEqual(notes, [])
        chosen, _ = affected.select(many, {"Core/Locales/deDE.lua": "D"}, cache, ())
        self.assertEqual(len(chosen), 20, "load_files.lua fails on a language file that is gone, so its deletion reaches every loader")

    def test_a_few_readers_of_a_small_suite_do_not_count_as_shared(self):
        cache = self.cache()
        chosen, _ = self.choose({"Core/Init.lua": "M"}, cache)
        self.assertEqual(self.stems(chosen), ["test-a", "test-b", "test-scan"])

    def test_adding_or_deleting_a_file_selects_tests_that_list_names(self):
        self.assertIn(self.tests[2], self.choose({"KstyleUI_Z/Z.lua": "A"})[0])
        self.assertIn(self.tests[2], self.choose({"KstyleUI_C/old.lua": "D"})[0])
        self.assertNotIn(self.tests[2], self.choose({"KstyleUI_C/Other.lua": "M"})[0], "an edit does not change a listing")
        self.assertIn(self.tests[3], self.choose({"Core/New.lua": "A"})[0])

    def test_a_new_module_folder_selects_every_test_that_lists_the_module_glob(self):
        cache = self.cache()
        cache[self.tests[1]] = record(["KstyleUI_B/B.lua"], listings=["KstyleUI_*"])
        chosen, _ = self.choose({"KstyleUI_New/x.lua": "A"}, cache)
        self.assertEqual(self.stems(chosen), ["test-b", "test-c", "test-scan"])
        self.assertEqual(chosen[self.tests[1]], "KstyleUI_New/x.lua was added")

    def test_a_module_toc_selects_the_tests_that_load_that_module(self):
        chosen, _ = self.choose({"KstyleUI_A/A.toc": "M", "KstyleUI_A/A.xml": "M"})
        self.assertEqual(self.stems(chosen), ["test-a", "test-scan"])
        self.assertIn("lists the files KstyleUI_A loads", chosen[self.tests[0]])

    def test_a_record_made_from_another_version_of_the_test_file_does_not_count(self):
        cache = self.cache()
        cache[self.tests[1]] = record(["KstyleUI_B/B.lua"], sha="abc")
        chosen, _ = self.choose({"docs/note.md": "M"}, cache)
        self.assertEqual(chosen[self.tests[1]], "the record was made from another version of this test file")

    def test_a_test_with_no_record_runs(self):
        cache = self.cache()
        del cache[self.tests[1]]
        chosen, _ = self.choose({"docs/note.md": "M"}, cache)
        self.assertEqual(chosen[self.tests[1]], "no record of what it loads yet")

    def test_a_file_no_test_loads_is_named(self):
        _, notes = self.choose({"docs/note.md": "M"})
        self.assertEqual(notes, ["no test file loads docs/note.md"])

    def test_an_empty_cache_runs_every_test(self):
        chosen, _ = self.choose({"docs/note.md": "M"}, {})
        self.assertEqual(len(chosen), 4)

    def test_a_record_left_out_as_out_of_date_runs_with_its_own_reason_and_the_kept_count_comes_first(self):
        # Task intent: a restored record that no longer holds must say so, not read as a test never recorded.
        cache = affected.Records(self.cache())
        del cache[self.tests[2]]
        cache.checked, cache.stale = 5, frozenset([self.tests[2], "Tools/regression/test-gone.lua"])
        chosen, notes = self.choose({"docs/note.md": "M"}, cache)
        self.assertEqual(chosen[self.tests[2]], "its saved record is out of date: something it read has changed since")
        self.assertEqual(notes, ["kept 3 of 5 saved records; the other 2 read something that has changed since they were made",
                                 "no test file loads docs/note.md"])
        empty = affected.Records()
        empty.checked = 0
        chosen, notes = self.choose({"Tools/regression/b_env.lua": "M"}, empty)
        self.assertEqual(len(chosen), 4)
        self.assertEqual(notes[0], "no saved records of what the tests load to start from")


class CacheTest(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.path = Path(self._tmp.name) / "deep" / "cache.json"

    def tearDown(self):
        self._tmp.cleanup()

    def test_records_merge_and_survive_a_round_trip(self):
        affected.save_cache(self.path, {"a": record(["x"])})
        affected.save_cache(self.path, {"b": record(["y"])})
        self.assertEqual(sorted(affected.load_cache(self.path)), ["a", "b"])
        affected.save_cache(self.path, {"a": record(["z"])})
        self.assertEqual(affected.load_cache(self.path)["a"]["files"], ["z"])
        self.assertNotIn(b"\r\n", self.path.read_bytes(), 'cache JSON must use LF: open writers with newline="\\n"')

    def test_a_missing_corrupt_or_old_cache_is_empty(self):
        self.assertEqual(affected.load_cache(self.path), {})
        self.path.parent.mkdir(parents=True)
        self.path.write_text("{not json")
        self.assertEqual(affected.load_cache(self.path), {})
        self.path.write_text(json.dumps({"version": 0, "tests": {"a": {}}}))
        self.assertEqual(affected.load_cache(self.path), {})

    def test_a_fingerprint_follows_the_bytes(self):
        self.path.parent.mkdir(parents=True)
        self.path.write_text("one")
        first = affected.fingerprint(self.path)
        self.path.write_text("two")
        self.assertNotEqual(first, affected.fingerprint(self.path))
        self.assertEqual(affected.fingerprint(self.path.parent / "missing"), "")

    def test_each_working_copy_keeps_its_own_records_and_a_new_one_starts_from_the_shared_copy(self):
        # Intent: the approved faster-gate plan, another working copy's run must not replace this one's records.
        # resolve(): git names the macOS temp folder by its real /private/var path.
        root = Path(self._tmp.name).resolve()
        one, two = root / "one", root / "two"
        environment = {key: value for key, value in os.environ.items() if key != "KSTYLEUI_DEPS_CACHE"}
        environment.update(GIT_ENV, XDG_CACHE_HOME=str(root / "cache"))
        with mock.patch.dict(os.environ, environment, clear=True):
            affected.git("init", "-q", str(one))
            affected.git("commit", "-q", "--allow-empty", "-m", "base", cwd=one)
            affected.git("worktree", "add", "-q", str(two), cwd=one)
            self.assertEqual(affected.cache_path(one), one / ".git" / "kstyleui-regression-deps.json")
            self.assertEqual(affected.cache_path(two), one / ".git" / "worktrees" / "two" / "kstyleui-regression-deps.json")
            for folder in (one, two):
                (folder / "x").write_text("same in both")
                (folder / "y").write_text("made in " + folder.name)
                (folder / "z").write_text("z")
            (one / "kind").mkdir()
            (two / "more").write_text("only in two")
            affected.git("add", "more", cwd=two)

            def made(**parts):
                return record(seen=affected.seen(record(**parts), one), **parts)

            affected.save_records({"a": made(files=["x"]), "b": made(files=["y"]), "c": record(["x"]),
                                   "d": made(files=["x"], listings=["m*"]), "e": made(files=["x"], names=["m*"]),
                                   "f": made(files=["x"], listings=["z*"], names=["*.lua"]), "g": made(listings=["sub/*"]),
                                   "h": made(listings=["kind"])}, one)
            (two / "sub").mkdir()
            (two / "sub" / "missing").write_text("a file named like the word for no folder")
            (two / "kind").write_text("a file where the record saw a folder")
            self.assertEqual(sorted(affected.load_records(two)), ["a", "f"],
                             "a new working copy takes only the shared records whose files, listings and tracked names it holds")
            affected.save_records({"a": record(["z"], seen=affected.seen(record(["z"]), two)), "f": record(["z"])}, two)
            self.assertEqual(affected.load_records(one)["a"]["files"], ["x"], "the other working copy's run left these records alone")
            self.assertEqual({name: entry["files"] for name, entry in affected.load_records(two).items()}, {"a": ["z"], "f": ["z"]})

    def test_a_folder_that_cannot_be_read_is_not_a_missing_folder(self):
        # Intent: the approved faster-gate plan, a shared record is reused only where the working copy provably matches.
        listed = record(listings=["gone/*"])
        missing = affected.seen(listed, self._tmp.name)
        with mock.patch.object(affected.os, "scandir", side_effect=PermissionError("denied")):
            with self.assertRaises(PermissionError):
                affected.seen(listed, self._tmp.name)
            with mock.patch.dict(os.environ, {"XDG_CACHE_HOME": self._tmp.name, "KSTYLEUI_DEPS_CACHE": ""}), \
                    mock.patch.object(affected, "cache_path", return_value=self.path):
                affected.save_cache(affected.shared_path(), {"a": dict(listed, seen=missing)})
                self.assertEqual(affected.load_records(self._tmp.name), {}, "an unread folder matches no record")

    def test_the_path_follows_the_environment(self):
        old = os.environ.get("KSTYLEUI_DEPS_CACHE")
        os.environ["KSTYLEUI_DEPS_CACHE"] = "/tmp/elsewhere.json"
        try:
            self.assertEqual(affected.cache_path(), Path("/tmp/elsewhere.json"))
        finally:
            if old is None:
                del os.environ["KSTYLEUI_DEPS_CACHE"]
            else:
                os.environ["KSTYLEUI_DEPS_CACHE"] = old


class GitRepoCase(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.repo = Path(self._tmp.name)
        self.git("init", "-q", "-b", "staging")

    def tearDown(self):
        self._tmp.cleanup()

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.repo, env=dict(os.environ, **GIT_ENV), check=True,
                              capture_output=True, text=True).stdout

    def write(self, files):
        for name, text in files.items():
            (self.repo / name).parent.mkdir(parents=True, exist_ok=True)
            (self.repo / name).write_text(text)

    def commit(self, files, message="c"):
        self.write(files)
        self.git("add", "-A")
        self.git("commit", "-q", "-m", message)


class ChangedFoldersTest(GitRepoCase):
    def test_a_folder_changes_a_listing_only_when_it_appears_or_goes(self):
        self.commit({"KstyleUI_Old/a.lua": "1\n", "KstyleUI_Gone/a.lua": "1\n"})
        self.write({"KstyleUI_Old/b.lua": "1\n", "KstyleUI_New/deep/x.lua": "1\n"})
        shutil.rmtree(self.repo / "KstyleUI_Gone")
        changes = {"KstyleUI_Old/b.lua": "A", "KstyleUI_New/deep/x.lua": "A", "KstyleUI_Gone/a.lua": "D"}
        cwd = os.getcwd()
        os.chdir(self.repo)
        try:
            folders = affected.changed_folders(changes)
        finally:
            os.chdir(cwd)
        self.assertEqual(folders, {"KstyleUI_New", "KstyleUI_New/deep", "KstyleUI_Gone"})
        self.assertFalse(affected.listing_hit("KstyleUI_*", "KstyleUI_Old/b.lua", folders), "an existing folder keeps its name")
        self.assertTrue(affected.listing_hit("KstyleUI_Old/*", "KstyleUI_Old/b.lua", folders), "a new file is a new name in its own folder")
        self.assertTrue(affected.listing_hit("KstyleUI_*", "KstyleUI_New/deep/x.lua", folders))
        self.assertTrue(affected.listing_hit("KstyleUI_*", "KstyleUI_Gone/a.lua", folders))
        self.assertFalse(affected.listing_hit("*.toc", "KstyleUI_New/deep/x.lua", folders), "the glob must match the folder's name")


class ChangedFilesTest(GitRepoCase):
    def test_reports_committed_staged_unstaged_untracked_and_deleted_files_against_the_merge_base(self):
        self.commit({"keep.lua": "1\n", "edit.lua": "1\n", "gone.lua": "1\n", "staged.lua": "1\n"})
        self.git("checkout", "-q", "-b", "work")
        self.commit({"committed.lua": "1\n"})
        self.git("checkout", "-q", "staging")
        self.commit({"moved-on.lua": "1\n"})
        self.git("checkout", "-q", "work")
        self.write({"edit.lua": "2\n", "staged.lua": "2\n", "fresh.lua": "1\n"})
        self.git("add", "staged.lua")
        (self.repo / "gone.lua").unlink()
        merge_base, changes = affected.changed_files("staging", cwd=self.repo)
        self.assertEqual(merge_base, self.git("rev-parse", "staging~1").strip())
        self.assertEqual(changes, {
            "committed.lua": "A", "edit.lua": "M", "staged.lua": "M", "fresh.lua": "A", "gone.lua": "D",
        })

    def test_a_rename_is_a_delete_and_an_add(self):
        self.commit({"old.lua": "same\n"})
        self.git("checkout", "-q", "-b", "work")
        self.git("mv", "old.lua", "new.lua")
        self.assertEqual(affected.changed_files("staging", cwd=self.repo)[1], {"old.lua": "D", "new.lua": "A"})

    def test_an_unknown_base_raises(self):
        self.commit({"a.lua": "1\n"})
        with self.assertRaises(RuntimeError):
            affected.changed_files("origin/nowhere", cwd=self.repo)


class WeighAtTheBaseTest(GitRepoCase):
    """Task intent: a pull request's own edits must not cost the records of the tests they reach, while a record that
    no longer holds at the merge base is still left out."""

    def setUp(self):
        super().setUp()
        self.cache = self.repo / "cache.json"
        environment = dict(os.environ, KSTYLEUI_DEPS_CACHE=str(self.cache), KSTYLEUI_DEPS_VERIFY="1")
        patch = mock.patch.dict(os.environ, environment, clear=True)
        patch.start()
        self.addCleanup(patch.stop)

    def made(self, **parts):
        return record(seen=affected.seen(record(**parts), self.repo), **parts)

    def load(self, base="staging"):
        merge_base, changes = affected.changed_files(base, cwd=self.repo)
        return affected.load_records(self.repo, merge_base, changes), affected.load_records(self.repo)

    def test_edited_deleted_and_added_files_count_as_the_merge_base_holds_them(self):
        self.commit({"x.lua": "1\n", "y.lua": "1\n", "z.lua": "1\n"})
        affected.save_cache(self.cache, {"edit": self.made(files=["x.lua"]), "gone": self.made(files=["y.lua"]),
                                         "new": self.made(files=["new.lua"]), "same": self.made(files=["z.lua"])})
        self.git("checkout", "-q", "-b", "work")
        self.commit({"x.lua": "2\n", "new.lua": "1\n"})
        self.git("rm", "-q", "y.lua")
        self.write({"x.lua": "3\n"})
        weighed, now = self.load()
        self.assertEqual(sorted(weighed), ["edit", "gone", "new", "same"])
        self.assertEqual((weighed.checked, weighed.stale), (4, frozenset()))
        self.assertEqual(sorted(now), ["same"], "weighed as the working copy is, the change's own edits cost three records")
        self.assertEqual(now.stale, frozenset(["edit", "gone", "new"]))

    def test_a_record_made_where_a_file_differed_from_the_merge_base_is_still_left_out(self):
        self.commit({"x.lua": "1\n", "z.lua": "1\n"})
        affected.save_cache(self.cache, {"old": self.made(files=["x.lua"]), "same": self.made(files=["z.lua"])})
        self.commit({"x.lua": "2\n"}, "staging moves on")
        self.git("checkout", "-q", "-b", "work")
        self.commit({"x.lua": "3\n"})
        weighed, _ = self.load()
        self.assertEqual(sorted(weighed), ["same"])
        self.assertEqual(weighed.stale, frozenset(["old"]))

    def test_listings_and_tracked_names_still_count_as_they_are_now(self):
        self.commit({"Mod/a.lua": "1\n"})
        affected.save_cache(self.cache, {"lists": self.made(listings=["Mod/*"]), "tracks": self.made(names=["Mod/*.lua"])})
        self.git("checkout", "-q", "-b", "work")
        self.commit({"Mod/b.lua": "1\n"})
        weighed, _ = self.load()
        self.assertEqual(weighed, {}, "an added name changes what both read")
        self.assertEqual(weighed.stale, frozenset(["lists", "tracks"]))

    def test_a_changed_module_toc_or_xml_still_counts_as_it_is_now_so_its_readers_run(self):
        # Review finding: a module XML may list a file outside its folder, so the module rule cannot stand in for its readers.
        self.commit({"KstyleUI_X/X.toc": "a.lua\n", "KstyleUI_X/X.xml": "<Ui/>\n", "KstyleUI_X/a.lua": "1\n"})
        affected.save_cache(self.cache, {"toc": self.made(files=["KstyleUI_X/X.toc"]), "xml": self.made(files=["KstyleUI_X/X.xml"]),
                                         "lua": self.made(files=["KstyleUI_X/a.lua"])})
        self.git("checkout", "-q", "-b", "work")
        self.commit({"KstyleUI_X/X.toc": "a.lua\nb.lua\n", "KstyleUI_X/X.xml": '<Ui><Script file="..\\Core\\c.lua"/></Ui>\n',
                     "KstyleUI_X/a.lua": "2\n"})
        weighed, _ = self.load()
        self.assertEqual(sorted(weighed), ["lua"], "the Lua file's edit still counts as the merge base holds it")
        self.assertEqual(weighed.stale, frozenset(["toc", "xml"]))
        _, changes = affected.changed_files("staging", cwd=self.repo)
        chosen, _ = affected.select(["lua", "toc", "xml"], changes, weighed)
        self.assertEqual(sorted(chosen), ["lua", "toc", "xml"])
        self.assertEqual(chosen["xml"], "its saved record is out of date: something it read has changed since")


class MergeTest(GitRepoCase):
    """Task intent: a push's checks run saves only records that hold at its commit, so none from an older commit
    stands where something it read has changed."""

    def made(self, test, *files, sha=None):
        """A record of test reading files, made from the test file as the repository holds it unless sha is given."""
        return record(files=files, sha=affected.fingerprint(self.repo / test) if sha is None else sha,
                      seen=affected.seen(record(files=files), self.repo))

    def test_keeps_for_each_test_the_first_record_that_holds_and_writes_nothing_when_none_does(self):
        self.commit({"x.lua": "1\n", "y.lua": "1\n", "test-a.lua": "a\n", "test-b.lua": "b\n", "test-gone.lua": "g\n"})
        old, gone = self.made("test-a.lua", "x.lua"), self.made("test-gone.lua", "x.lua")
        self.commit({"x.lua": "2\n"})
        fresh, same = self.made("test-a.lua", "x.lua", "y.lua"), self.made("test-b.lua", "y.lua")
        one, two, out = (self.repo / name for name in ("one.json", "two.json", "out.json"))
        affected.save_cache(one, {"test-a.lua": old, "test-b.lua": same, "test-gone.lua": gone})
        affected.save_cache(two, {"test-a.lua": fresh, "test-b.lua": same, "test-gone.lua": gone})
        kept, dropped = affected.merge([str(one), str(two), str(self.repo / "missing.json")], out, self.repo)
        self.assertEqual(kept, {"test-a.lua": fresh, "test-b.lua": same})
        self.assertEqual(dropped, {"test-gone.lua"})
        self.assertEqual(affected.load_cache(out), {"test-a.lua": fresh, "test-b.lua": same})
        out.unlink()
        self.assertEqual(affected.merge([str(one)], out, self.repo)[0], {"test-b.lua": same})
        self.assertEqual(affected.merge([str(self.repo / "missing.json")], out, self.repo), ({}, set()))
        affected.write_cache(one, {"test-gone.lua": gone})
        out.unlink()
        self.assertEqual(affected.merge([str(one)], out, self.repo), ({}, {"test-gone.lua"}))
        self.assertFalse(out.exists(), "nothing holds, so nothing is written for the workflow to save")

    def test_a_copy_made_from_an_older_test_file_loses_to_the_fresh_one_and_a_deleted_test_keeps_none(self):
        # Review finding: seen rarely covers the test file itself, so a restored copy of an edited test would otherwise win.
        self.commit({"x.lua": "1\n", "test-a.lua": "old\n", "test-gone.lua": "1\n"})
        restored, gone = self.made("test-a.lua", "x.lua"), self.made("test-gone.lua", "x.lua")
        self.commit({"test-a.lua": "new\n"})
        self.git("rm", "-q", "test-gone.lua")
        traced = self.made("test-a.lua", "x.lua")
        self.assertEqual(restored["seen"], traced["seen"], "both copies read the same files; only the test file differs")
        one, two, out = (self.repo / name for name in ("one.json", "two.json", "out.json"))
        affected.write_cache(one, {"test-a.lua": restored, "test-gone.lua": gone})
        affected.write_cache(two, {"test-a.lua": traced, "test-gone.lua": gone})
        self.assertEqual(affected.merge([str(one), str(two)], out, self.repo), ({"test-a.lua": traced}, {"test-gone.lua"}))
        affected.write_cache(one, {"test-a.lua": dict(traced, sha=""), "test-gone.lua": dict(gone, sha="")})
        out.unlink()
        self.assertEqual(affected.merge([str(one)], out, self.repo), ({}, {"test-a.lua", "test-gone.lua"}),
                         "a record with no test file hash is never kept, even for a test that is not there")

    def traced(self, name, shard, ran, tests=None):
        """Write save_traced's file for slice shard (I, N) that ran the tests ran and traced tests, and return its path."""
        path = self.repo / name
        with mock.patch.dict(os.environ, {"KSTYLEUI_DEPS_TRACED": str(path)}):
            affected.save_traced(ran, tests or {}, shard)
        return str(path)

    def test_a_test_that_ran_keeps_only_the_record_it_traced_even_where_a_restored_copy_holds(self):
        # Review finding: seen covers only the files its own record names, so a restored copy that never listed y.lua
        # still holds; only the new trace knows the test reads y.lua.
        self.commit({"x.lua": "1\n", "y.lua": "1\n", "test-a.lua": "a\n", "test-b.lua": "b\n", "test-c.lua": "c\n",
                     "test-d.lua": "d\n"})
        restored, traced = self.made("test-a.lua", "x.lua"), self.made("test-a.lua", "x.lua", "y.lua")
        other, unweighed = self.made("test-b.lua", "y.lua"), self.made("test-c.lua", "x.lua")
        del unweighed["seen"]
        self.assertTrue(affected.holds(restored, str(self.repo), {}), "the restored copy holds at this commit")
        restored_all = {"test-a.lua": restored, "test-b.lua": other, "test-c.lua": self.made("test-c.lua", "x.lua"),
                        "test-d.lua": self.made("test-d.lua", "x.lua")}
        one, two, out = (self.repo / name for name in ("one.json", "two.json", "out.json"))
        affected.write_cache(one, restored_all)
        affected.write_cache(two, dict(restored_all, **{"test-a.lua": traced, "test-c.lua": unweighed}))
        self.assertEqual(affected.merge([str(one), str(two)], out, self.repo)[0]["test-a.lua"], restored,
                         "told nothing of what ran, the first copy that holds wins")
        # Slice 2 ran test-a, test-c and test-d; test-d passed with no readable trace, so it ran with no record.
        slices = [self.traced("t1.json", (1, 2), []),
                  self.traced("t2.json", (2, 2), ["test-a.lua", "test-c.lua", "test-d.lua"],
                              {"test-a.lua": traced, "test-c.lua": unweighed})]
        kept, dropped = affected.merge([str(one), str(two)], out, self.repo, traced=slices)
        self.assertEqual(kept, {"test-a.lua": traced, "test-b.lua": other}, "test-b did not run, so its restored copy stands")
        self.assertEqual(dropped, {"test-c.lua", "test-d.lua"},
                         "a test that ran with a trace that cannot be weighed, or with none, keeps no restored copy")
        self.assertEqual(affected.load_cache(out), kept)

    def test_traced_files_must_show_every_slice_or_nothing_is_written(self):
        # Review finding: a slice whose file is missing could have run any test, so its restored copies prove nothing.
        self.commit({"x.lua": "1\n", "test-a.lua": "a\n"})
        one, out = self.repo / "one.json", self.repo / "out.json"
        affected.write_cache(one, {"test-a.lua": self.made("test-a.lua", "x.lua")})
        first, second = self.traced("t1.json", (1, 2), []), self.traced("t2.json", (2, 2), [])
        (self.repo / "old.json").write_text(json.dumps({"version": affected.VERSION, "tests": {}}), encoding="utf-8")
        older = self.traced("t3.json", (1, 2), [])
        data = json.loads(Path(older).read_text(encoding="utf-8"))
        Path(older).write_text(json.dumps(dict(data, version=affected.VERSION - 1)), encoding="utf-8")
        for traced, why in (([], "none"), ([first], "slice 2 of 2 is missing"), ([first, first], "slice 1 twice"),
                            ([first, second, self.traced("t4.json", (3, 3), [])], "slices of two different runs"),
                            ([first, str(self.repo / "missing.json")], "a file that is not there"),
                            ([first, str(self.repo / "old.json")], "a records file that does not say which tests ran"),
                            ([older, second], "an older version's file")):
            with self.subTest(why):
                with self.assertRaises(affected.MissingSlices):
                    affected.merge([str(one)], out, self.repo, traced=traced)
                self.assertFalse(out.exists())
        self.assertEqual(affected.merge([str(one)], out, self.repo, traced=[second, first])[0], affected.load_cache(one))

    def test_the_command_reports_what_it_kept(self):
        self.commit({"y.lua": "1\n", "test-b.lua": "b\n", "test-c.lua": "c\n"})
        cache = self.repo / "one.json"
        records = {"test-b.lua": self.made("test-b.lua", "y.lua"), "test-c.lua": self.made("test-c.lua", "y.lua")}
        affected.save_cache(cache, records)
        self.traced("fresh.json", None, ["test-c.lua"], {"test-c.lua": records["test-c.lua"]})
        command = [sys.executable, str(REGRESSION / "affected.py"), "merge", "--out", "out.json", "one.json", "--traced"]
        done = subprocess.run(command + ["fresh.json"], cwd=self.repo, capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stderr)
        digest = hashlib.sha256((self.repo / "out.json").read_bytes()).hexdigest()
        self.assertEqual(done.stdout, "records: kept 2 that hold at this commit, 1 of them traced in this run, from 2 files "
                                      "and dropped 0; wrote out.json, sha256 " + digest + "\n")
        self.assertEqual(sorted(affected.load_cache(self.repo / "out.json")), ["test-b.lua", "test-c.lua"])
        (self.repo / "out.json").unlink()
        done = subprocess.run(command + ["missing.json"], cwd=self.repo, capture_output=True, text=True)
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertTrue(done.stdout.startswith("records: missing.json does not say which tests its slice ran"), done.stdout)
        self.assertTrue(done.stdout.endswith("; wrote nothing\n"), done.stdout)
        self.assertFalse((self.repo / "out.json").exists())


@unittest.skipUnless(lua() and BASH, "needs a Lua interpreter and bash")
class RunAllAffectedTest(GitRepoCase):
    def setUp(self):
        super().setUp()
        regression = self.repo / "Tools" / "regression"
        regression.mkdir(parents=True)
        for name in ("run-all.sh", "run_all.py", "runner_platform.py", "affected.py", "trace.lua", "fs.lua", "load_files.lua"):
            shutil.copy(REGRESSION / name, regression / name)
        self.commit({
            "Mod/a.lua": "return 1\n",
            "Mod/b.lua": "return 2\n",
            "Tools/regression/test-a.lua": 'assert(dofile("Mod/a.lua") == 1)\n',
            "Tools/regression/test-b.lua": 'local f = assert(io.open("Mod/b.lua", "rb")); f:close()\n',
            "Tools/regression/test-c.lua": "assert(1 + 1 == 2)\n",
            "Tools/regression/test-d.lua": 'assert(dofile("Mod/a.lua") == 1)\ndofile("Tools/regression/fs.lua").list("Mod")\n',
        }, "base")
        self.cache = self.repo / "cache.json"

    def affected(self, base="HEAD", jobs="2", verify=None, traced=None, **settings):
        full = dict(os.environ, LUA=lua(), JOBS=jobs, KSTYLEUI_DEPS_CACHE=str(self.cache), KSTYLEUI_SLOTS="0",
                    KSTYLEUI_GATE_CONFIG=str(self.repo) + "-no-gate.env")
        full.update(settings)
        full.pop("CI", None)
        full.pop("KSTYLEUI_DEPS_VERIFY", None)
        full.pop("KSTYLEUI_DEPS_TRACED", None)
        if verify:
            full["KSTYLEUI_DEPS_VERIFY"] = verify
        if traced:
            full["KSTYLEUI_DEPS_TRACED"] = str(traced)
        if not jobs:
            del full["JOBS"]
        return subprocess.run([BASH, "Tools/regression/run-all.sh", "--affected", base], cwd=self.repo, env=full,
                              capture_output=True, text=True)

    def ran(self, result):
        return sorted(line.split(":")[0].strip() for line in result.stdout.splitlines() if line.startswith("  test-"))

    def test_the_first_run_runs_everything_and_records_what_each_test_loads(self):
        result = self.affected()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.ran(result), ["test-a", "test-b", "test-c", "test-d"])
        self.assertIn("no record of what it loads yet", result.stdout)
        records = affected.load_cache(self.cache)
        self.assertEqual(records["Tools/regression/test-a.lua"]["files"], ["Mod/a.lua"])
        self.assertEqual(records["Tools/regression/test-b.lua"]["files"], ["Mod/b.lua"])
        self.assertEqual(records["Tools/regression/test-c.lua"]["files"], [])
        self.assertEqual(records["Tools/regression/test-d.lua"]["listings"], ["Mod/*"])

    def test_a_test_edited_after_its_record_runs_again_even_when_the_base_is_unchanged(self):
        self.affected()
        self.commit({"Tools/regression/test-c.lua": "assert(2 + 2 == 4)\n"}, "edit c elsewhere")
        self.assertEqual(self.ran(self.affected(base="HEAD")), ["test-c"], "its record predates its last edit")
        self.assertEqual(self.ran(self.affected(base="HEAD")), [], "the run refreshed the record")

    def test_later_runs_pick_only_the_tests_that_load_a_changed_file(self):
        self.affected()
        self.write({"Mod/a.lua": "return 1 -- edited\n"})
        result = self.affected()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.ran(result), ["test-a", "test-d"])
        self.assertIn("affected: running 2 of 4 test files", result.stdout)
        self.assertIn("Mod/a.lua changed", result.stdout)
        self.assertTrue(result.stdout.rstrip().endswith("(affected mode: 2 of 4 test files ran; the other 2 did not; the nightly run runs them all)"))

    def test_a_run_writes_its_slice_the_tests_it_ran_and_the_records_it_traced_to_the_traced_file(self):
        # Review findings: the checks workflow's save job must tell a slice's new traces from the records it restored,
        # and know which tests ran even where a trace is missing or no test ran.
        self.affected()
        traced = self.repo / "traced.json"
        result = self.affected(verify="1", traced=traced)
        self.assertEqual(self.ran(result), [])
        self.assertEqual(json.loads(traced.read_text(encoding="utf-8"))["ran"], [], "a run of no test still says so")
        self.write({"Mod/a.lua": "return 1 -- edited\n"})
        result = self.affected(verify="1", traced=traced)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.ran(result), ["test-a", "test-d"])
        written, cache = json.loads(traced.read_text(encoding="utf-8")), affected.load_cache(self.cache)
        self.assertEqual((written["shard"], written["ran"]), ([1, 1], ["Tools/regression/test-a.lua", "Tools/regression/test-d.lua"]))
        self.assertEqual(len(cache), 4, "the cache file still carries the records of the tests that did not run")
        self.assertEqual(written["tests"], {test: cache[test] for test in written["ran"]})

    def test_a_test_that_passes_with_no_readable_trace_is_listed_as_run_with_no_record(self):
        # Review finding: the run still passes, as records never decide the gate, but the save must not take the
        # restored copy for a test that ran.
        self.affected()
        before = affected.load_cache(self.cache)["Tools/regression/test-c.lua"]
        self.commit({"Tools/regression/test-c.lua": 'assert(os.remove(os.getenv("KSTYLEUI_TRACE")))\n'}, "c drops its trace")
        traced = self.repo / "traced.json"
        result = self.affected(verify="1", traced=traced)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.ran(result), ["test-c"])
        written = json.loads(traced.read_text(encoding="utf-8"))
        self.assertEqual((written["ran"], written["tests"]), (["Tools/regression/test-c.lua"], {}))
        self.assertEqual(affected.load_cache(self.cache)["Tools/regression/test-c.lua"], before)
        ran, fresh = affected.load_traced([str(traced)])
        self.assertEqual((ran, fresh), ({"Tools/regression/test-c.lua"}, [{}]))

    def test_a_record_restored_from_another_commit_counts_only_where_the_files_it_read_are_unchanged(self):
        # Review finding on the checks workflow: a nightly record made before a helper started loading Mod/b.lua
        # must not leave out test-a when a pull request then changes only Mod/b.lua.
        self.affected()
        self.commit({"Mod/a.lua": 'dofile("Mod/b.lua")\nreturn 1\n'}, "a now loads b")
        self.write({"Mod/b.lua": "return 2 -- edited\n"})
        self.assertEqual(self.ran(self.affected()), ["test-b"], "unverified, the old record of test-a misses Mod/b.lua")
        result = self.affected(verify="1")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.ran(result), ["test-a", "test-b", "test-d"], "verified, the records that read the old Mod/a.lua count as none")
        self.assertIn("test-a: its saved record is out of date: something it read has changed since", result.stdout)
        self.assertIn("affected: kept 1 of 4 saved records; the other 3 read something that has changed since they were made", result.stdout)

    def test_verified_records_survive_a_change_to_what_they_read_and_its_readers_still_run(self):
        # Task intent: the checks workflow restores records and a pull request edits a file; the readers run because the
        # file changed, and an env helper change selects only its readers instead of every test file.
        self.commit({"Tools/regression/m_env.lua": "return 3\n",
                     "Tools/regression/test-b.lua": 'assert(dofile("Tools/regression/m_env.lua") == 3)\n'}, "b loads an env helper")
        self.affected()
        saved = self.cache.read_bytes()

        def change(branch, path, text):
            self.git("checkout", "-q", "-b", branch, "staging")
            self.write({path: text})
            self.git("commit", "-q", "-m", "edit", "--", path)
            self.cache.write_bytes(saved)
            return self.affected(base="staging", verify="1")

        result = change("change", "Mod/a.lua", "return 1 -- edited\n")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.ran(result), ["test-a", "test-d"])
        self.assertIn("test-a: Mod/a.lua changed", result.stdout)
        self.assertIn("affected: kept 4 of 4 saved records", result.stdout)
        result = change("env", "Tools/regression/m_env.lua", "return 3 -- edited\n")
        self.assertEqual(self.ran(result), ["test-b"], "the helper's reader only, not every test file")

    def test_a_language_file_change_runs_the_test_that_sets_a_language_and_not_the_one_that_does_not(self):
        # Intent: the approved faster-gate plan. A language file returns on its first line where GetLocale is unset.
        language = 'if not GetLocale or GetLocale() ~= "deDE" then\n\treturn\nend\nlocal _, ns = ...\nns.German = true\n'
        load = 'local Load = dofile("Tools/regression/load_files.lua")\nlocal env = Load({ "Core/Locales/deDE.lua" }, setmetatable({ %s }, { __index = _G }))\n'
        self.commit({
            "Core/Locales/deDE.lua": language,
            "Tools/regression/test-english.lua": load % "" + "assert(not env._addons.KstyleUI.German)\n",
            "Tools/regression/test-german.lua": load % 'GetLocale = function() return "deDE" end' + "assert(env._addons.KstyleUI.German)\n",
        }, "language file")
        first = self.affected()
        self.assertEqual(first.returncode, 0, first.stdout + first.stderr)
        self.write({"Core/Locales/deDE.lua": language + "ns.More = true\n"})
        self.assertEqual(self.ran(self.affected()), ["test-german"])

    def test_a_new_file_in_a_listed_folder_selects_the_test_that_lists_it(self):
        self.affected()
        self.write({"Mod/new.lua": "return 3\n"})
        self.assertEqual(self.ran(self.affected()), ["test-d"])

    def test_a_shared_file_runs_everything(self):
        self.affected()
        self.write({"Tools/regression/trace.lua": (REGRESSION / "trace.lua").read_text() + "\n"})
        result = self.affected()
        self.assertEqual(self.ran(result), ["test-a", "test-b", "test-c", "test-d"])
        self.assertIn("is shared by the whole suite", result.stdout)

    def test_a_run_that_cannot_look_at_the_working_copy_afterwards_still_finishes_and_seeds_no_other_working_copy(self):
        # Intent: the approved faster-gate plan, records are a speed-up and never decide whether the gate passes.
        import run_all
        shared = tempfile.TemporaryDirectory()
        self.addCleanup(shared.cleanup)
        environment = {key: value for key, value in os.environ.items() if key not in ("CI", "KSTYLEUI_DEPS_CACHE")}
        environment.update(GIT_ENV, LUA=lua(), JOBS="2", KSTYLEUI_SLOTS="0", XDG_CACHE_HOME=shared.name)
        output, start = io.StringIO(), os.getcwd()
        with mock.patch.dict(os.environ, environment, clear=True):
            os.chdir(self.repo)
            try:
                with mock.patch.object(affected, "seen", side_effect=RuntimeError("git stopped")), \
                        contextlib.redirect_stdout(output):
                    status = run_all.main(["--affected", "HEAD"])
            finally:
                os.chdir(start)
            self.assertEqual(status, 0, output.getvalue())
            self.assertIn("passed 4, failed 0 (affected mode: 4 of 4", output.getvalue())
            saved = affected.load_cache(affected.shared_path())
            self.assertEqual(sorted(saved), ["Tools/regression/test-{0}.lua".format(letter) for letter in "abcd"])
            self.assertEqual([name for name, entry in saved.items() if "seen" in entry], [])
            other = Path(shared.name) / "other"
            self.git("worktree", "add", "-q", str(other))
            self.assertEqual(affected.load_records(other), {}, "a record with no look at its working copy seeds none")
            self.assertEqual(sorted(affected.load_records(self.repo)), sorted(saved), "the run's own working copy keeps them")

    def test_a_failing_test_is_reported_and_not_recorded_as_known(self):
        self.write({"Tools/regression/test-e.lua": 'dofile("Mod/a.lua")\nerror("boom")\n'})
        self.git("add", "-A")
        result = self.affected()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("FAIL test-e", result.stdout)
        self.assertNotIn("Tools/regression/test-e.lua", affected.load_cache(self.cache))
        self.assertIn("passed 4, failed 1 (affected mode: 5 of 5", result.stdout)

    def test_an_unknown_base_runs_everything_and_says_so(self):
        result = self.affected(base="origin/nowhere")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("cannot compare with origin/nowhere", result.stdout)
        self.assertIn("passed 4, failed 0", result.stdout)

    def test_an_affected_run_without_jobs_is_as_wide_as_the_worker_slots_from_the_environment_or_the_gate_config(self):
        # Intent: DC-20261207-18, an --affected gate was held to a third of the CPUs, at most 6, whatever KSTYLEUI_SLOTS
        # said, and an agent whose shell predates an exported count reads it from this machine's gate config.
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        config = Path(folder.name, "gate.env")
        config.write_text("export KSTYLEUI_SLOTS=7\n", encoding="utf-8")
        slots = str(Path(folder.name, "slots"))
        for environment, width in (({"KSTYLEUI_SLOTS": "40"}, 40), ({"KSTYLEUI_SLOTS": "", "KSTYLEUI_GATE_CONFIG": str(config)}, 7)):
            with self.subTest(environment=environment):
                result = self.affected(jobs="", KSTYLEUI_SLOT_DIR=slots, **environment)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertIn("worker slots: {0} for every run on this machine".format(width), result.stdout)
                self.assertRegex(result.stdout, r"in [\d.]+ s, {0} at a time".format(width))


    def fake_strings(self, exit_code):
        self.commit({"Tools/locale/strings.py": 'import sys\nprint("Mod/a.lua uses L[\\"New\\"], which the English base lacks; run python3 Tools/locale/strings.py sync")\nsys.exit(%d)\n' % exit_code}, "locale script")

    def test_an_addon_lua_change_runs_the_locale_check_and_names_the_sync_command_when_it_fails(self):
        self.fake_strings(1)
        self.write({"Mod/a.lua": "return 1 -- edited\n"})
        result = self.affected()
        self.assertNotEqual(result.returncode, 0, result.stdout)
        self.assertIn("FAIL locale: 1 problems in the string tables", result.stdout)
        self.assertIn("Mod/a.lua uses L[\"New\"], which the English base lacks", result.stdout)
        self.assertIn("Fix: python3 Tools/locale/strings.py sync", result.stdout)
        self.assertRegex(result.stdout, r"passed \d+, failed 1 \(affected mode")

    def test_the_locale_check_passes_quietly_when_the_tables_match(self):
        self.fake_strings(0)
        self.write({"Mod/a.lua": "return 1 -- edited\n"})
        result = self.affected()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("locale: the string tables match the code", result.stdout)

    def test_a_change_with_no_addon_lua_or_locale_file_skips_the_locale_check(self):
        self.fake_strings(1)
        self.write({"Tools/regression/test-c.lua": "assert(1 + 1 == 2) -- edited\n", "README.md": "docs\n"})
        result = self.affected()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertNotIn("locale", result.stdout)

    def test_a_locale_table_change_runs_the_locale_check(self):
        self.fake_strings(1)
        self.write({"Tools/locale/deDE.json": "{}\n"})
        self.assertIn("FAIL locale", self.affected().stdout)


if __name__ == "__main__":
    unittest.main()
