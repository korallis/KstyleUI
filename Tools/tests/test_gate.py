"""Tests for scripts/check-suppressions.sh and scripts/gate.sh: what the suppression check flags, and what the gate runs and prints."""

import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from Tools.tests.subprocess_budget import runner_environment, symlink_or_skip

REPO = Path(__file__).resolve().parents[2]

SUPPRESSIONS = REPO / "scripts" / "check-suppressions.sh"
GATE = REPO / "scripts" / "gate.sh"
IGNORE = "luacheck" + ": ignore 211"
NOQA = "# no" + "qa: F401"
PROSE = "a work" + "around that is described here\n"
PIXEL = "Tools/regression/pixel_allow.tsv"
PIXEL_HEADER = "# scene\tscreen\tfile\tcount\n"
TEXT_BASELINE = ".swiftlint.baseline"
# Each baseline's text before and after a change that adds one entry to it.
BASELINE_GROWTH = {PIXEL: (PIXEL_HEADER + "a\t1080\tA.lua\t4\n", PIXEL_HEADER + "a\t1080\tA.lua\t5\n"),
                   TEXT_BASELINE: ("first entry\n", "first entry\nsecond entry\n")}

# The git the fault rows put first on PATH. It passes every command to git, except: with GIT_REFUSE_READ=<rev>:<path>
# it refuses a command that names <rev>:<path>, or <rev> and <path>, with <rev> as given or as its commit; with
# GIT_FAIL_AFTER=<command>:<arg>, a git <command> given <arg> prints git's real output and then fails.
GIT_FAULTS = r'''#!/usr/bin/env bash
real() { PATH=${PATH#*:} git "$@"; }
refuse() { echo "fatal: cannot read $GIT_REFUSE_READ (test fault)" >&2; exit 128; }
if [ -n "${GIT_REFUSE_READ:-}" ]; then
	rev=${GIT_REFUSE_READ%%:*} path=${GIT_REFUSE_READ#*:}
	commit=$(real rev-parse --verify --quiet "$rev^{commit}") || commit=$rev
	named_rev= named_path=
	for arg; do
		case $arg in
		"$rev:$path" | "$commit:$path") refuse ;;
		"$rev" | "$commit") named_rev=1 ;;
		"$path") named_path=1 ;;
		esac
	done
	[ -n "$named_rev" ] && [ -n "$named_path" ] && refuse
fi
if [ -n "${GIT_FAIL_AFTER:-}" ] && [ "$1" = "${GIT_FAIL_AFTER%%:*}" ]; then
	for arg; do
		if [ "$arg" = "${GIT_FAIL_AFTER#*:}" ]; then
			real "$@"
			echo "fatal: git $1 stopped (test fault)" >&2
			exit 128
		fi
	done
fi
PATH=${PATH#*:} exec git "$@"
'''
# The stand-in a fault row puts first on PATH under a tool's name. When FAULT_TOOL names that tool and one of its
# arguments contains FAULT_MATCH, FAULT=after runs the real tool and then exits 23, FAULT=dead exits 2 with no output and
# FAULT=silent exits 0 with no output. Every other call runs the real tool.
FAULTY_TOOL = r'''#!/usr/bin/env bash
tool=${0##*/}
if [ "${FAULT_TOOL:-}" = "$tool" ]; then
	for arg; do
		case $arg in
		*"$FAULT_MATCH"*)
			case $FAULT in
			after) PATH=${PATH#*:} "$tool" "$@"; exit 23 ;;
			dead) exit 2 ;;
			silent) exit 0 ;;
			esac
			;;
		esac
	done
fi
PATH=${PATH#*:} exec "$tool" "$@"
'''


def git(cwd, *args):
    subprocess.run(
        ["git", "-c", "user.name=t", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false", *args],
        cwd=cwd, check=True, capture_output=True,
    )


class GitRepoCase(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.dir = Path(self.tmp.name)
        git(self.dir, "init", "-q", "-b", "base")
        (self.dir / "a.lua").write_text("".join("local a%d = %d\n" % (i, i) for i in range(10)), encoding="utf-8")
        git(self.dir, "add", "-A")
        git(self.dir, "commit", "-q", "-m", "base")
        git(self.dir, "checkout", "-q", "-b", "change")


class SuppressionsTest(GitRepoCase):
    def check(self, name, text):
        (self.dir / name).write_text(text, encoding="utf-8")
        git(self.dir, "add", "-A")
        git(self.dir, "commit", "-q", "-m", "change")
        return subprocess.run(["bash", str(SUPPRESSIONS), "base"], cwd=self.dir, capture_output=True, text=True)

    def test_a_clean_change_passes(self):
        self.assertEqual(self.check("a.lua", "local a = 1\nlocal b = 2\n").returncode, 0)

    def test_a_luacheck_ignore_without_a_ticket_fails(self):
        result = self.check("a.lua", "local a = 1\nlocal unused = 2 -- " + IGNORE + "\n")
        self.assertEqual(result.returncode, 1)
        self.assertIn("a.lua:2", result.stdout)

    def test_a_luacheck_ignore_with_a_ticket_passes(self):
        self.assertEqual(self.check("a.lua", "local a = 1\nlocal unused = 2 -- " + IGNORE + " LEE-1234\n").returncode, 0)

    def test_a_python_suppression_without_a_ticket_fails(self):
        self.assertEqual(self.check("b.py", "import os  " + NOQA + "\n").returncode, 1)

    def test_a_renamed_file_that_gains_a_suppression_fails(self):
        git(self.dir, "mv", "a.lua", "renamed.lua")
        with open(self.dir / "renamed.lua", "a", encoding="utf-8") as handle:
            handle.write("local unused = 2 -- " + IGNORE + "\n")
        git(self.dir, "add", "-A")
        git(self.dir, "commit", "-q", "-m", "rename")
        result = subprocess.run(["bash", str(SUPPRESSIONS), "base"], cwd=self.dir, capture_output=True, text=True)
        self.assertEqual(result.returncode, 1)
        self.assertIn("renamed.lua", result.stdout)

    def test_a_suppression_fails_whatever_diff_tool_the_user_configured(self):
        # Interrogate on e8a96e8ea: with diff.external or a textconv driver set, git diff printed that tool's output, the
        # scan saw no added lines, and a new suppression passed.
        attributes = self.dir / ".git" / "test-attributes"
        attributes.write_text("*.lua diff=hidden\n", encoding="utf-8")
        self.check("a.lua", "local a = 1\nlocal unused = 2 -- " + IGNORE + "\n")
        for settings in ({"diff.external": "true"}, {"core.attributesFile": str(attributes), "diff.hidden.textconv": "true"}):
            environment = dict(os.environ, GIT_CONFIG_COUNT=str(len(settings)))
            for index, (key, value) in enumerate(settings.items()):
                environment.update({"GIT_CONFIG_KEY_{0}".format(index): key, "GIT_CONFIG_VALUE_{0}".format(index): value})
            with self.subTest(settings=settings):
                result = subprocess.run(["bash", str(SUPPRESSIONS), "base"], cwd=self.dir, env=environment, capture_output=True, text=True)
                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                self.assertIn("a.lua:2", result.stdout)

    def test_markdown_is_skipped(self):
        self.assertEqual(self.check("notes.md", PROSE).returncode, 0)


class CountBaselinesTest(GitRepoCase):
    def count_change(self, rows, trailer=""):
        path = self.dir / "pixel.tsv"
        path.write_text("# scene\tscreen\tfile\tcount\na\t1080\tA.lua\t4\nb\t1440\tB.lua\t2\n",
                        encoding="utf-8", newline="\n")
        git(self.dir, "add", "pixel.tsv")
        git(self.dir, "commit", "-qm", "baseline")
        git(self.dir, "branch", "-f", "base", "HEAD")
        path.write_text("# scene\tscreen\tfile\tcount\n" + rows, encoding="utf-8", newline="\n")
        git(self.dir, "add", "pixel.tsv")
        git(self.dir, "commit", "-qm", "counts" + ("\n\n" + trailer if trailer else ""))
        return subprocess.run(["bash", str(SUPPRESSIONS), "base"], cwd=self.dir,
                              env=dict(os.environ, SUPPRESSION_BASELINES="pixel.tsv"), capture_output=True, text=True)

    def test_lower_counts_pass_without_a_trailer(self):
        result = self.count_change("a\t1080\tA.lua\t3\nb\t1440\tB.lua\t2\n")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_removed_rows_pass_without_a_trailer(self):
        result = self.count_change("b\t1440\tB.lua\t2\n")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_higher_counts_require_a_trailer(self):
        result = self.count_change("a\t1080\tA.lua\t5\nb\t1440\tB.lua\t1\n")
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertIn("Baseline-Growth:", result.stdout)

    def test_higher_counts_pass_with_a_ticket_trailer(self):
        result = self.count_change("a\t1080\tA.lua\t5\nb\t1440\tB.lua\t2\n", "Baseline-Growth: LEE-1234")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("allowed by Baseline-Growth: LEE-1234", result.stdout)

    def test_new_keys_require_a_trailer_even_when_another_count_falls(self):
        result = self.count_change("a\t1080\tA.lua\t3\nb\t1440\tB.lua\t2\na\t1440\tA.lua\t0\n")
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertIn("Baseline-Growth:", result.stdout)


class GateTest(unittest.TestCase):
    def test_gate_passes_the_pixel_baseline_to_the_suppression_check(self):
        text = GATE.read_text(encoding="utf-8")
        self.assertRegex(text, r'(?m)^\s*step "check-suppressions against \$base" env '
                              r'SUPPRESSION_BASELINES=Tools/regression/pixel_allow\.tsv '
                              r'bash scripts/check-suppressions\.sh "\$base"$')

    def test_gate_runs_every_check_the_repository_names(self):
        text = GATE.read_text(encoding="utf-8")
        for needle in (
            "Tools/dev/crlf.py --check",
            "pre-commit run --all-files",
            "Tools/locale/strings.py check",
            "scripts/check-suppressions.sh",
            "Tools/regression/run-all.sh",
        ):
            self.assertIn(needle, text)
        self.assertRegex(text, r'(?m)^\s*step "python suite" .*"\$\{py\[@\]\}" Tools/tests/run_suite\.py "\$base"$')
        self.assertIn("env -u SKIP pre-commit run --all-files", text)
        self.assertNotIn('step "luacheck"', text)
        self.assertNotIn('step "check_toc"', text)
        hooks = (REPO / ".pre-commit-config.yaml").read_text(encoding="utf-8")
        self.assertIn("entry: bash Tools/hooks/luacheck.sh", hooks)
        self.assertIn("entry: python Tools/hooks/check_toc.py", hooks)
        self.assertIn("source Tools/regression/run-all.sh", text)
        picker = (REPO / "Tools/regression/run-all.sh").read_text(encoding="utf-8")
        self.assertIn(".local/share/wow-dev/venv/bin/python", picker)

    def test_gate_rejects_an_unknown_group(self):
        result = subprocess.run(["bash", str(GATE), "nonsense"], cwd=REPO, capture_output=True, text=True)
        self.assertEqual(result.returncode, 2)

    def run_gate(self, *args, failing="", versions=("Luacheck: 1.2.0", "pre-commit 4.7.0"), version_exits=(0, 0), dirty=False, during="",
                 **pr):
        """Run gate.sh in a committed repository of stand-ins that log each command; return (exit code, output lines, logged commands).

        versions holds the text each tool's --version prints and version_exits the code it then exits with.
        during is a shell command the suppression check's stand-in runs mid-gate."""
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            for folder in ("scripts", "Tools/regression", "Tools/hooks", "bin"):
                (root / folder).mkdir(parents=True)
            (root / "scripts/gate.sh").write_bytes(GATE.read_bytes())
            log = 'echo "$(basename "$0") $*" >> gate.log\n[ "${GATE_FAIL:-}" != "$(basename "$0")" ]\n'

            def version(banner, code):
                return ("[ \"$1\" = --version ] && { [ -z \"${LUA_INIT:-}\" ] || echo \"$LUA_INIT\"; printf '%s\\n' '" + banner
                        + "'; exit " + str(code) + "; }\n")
            suite = 'case "$*" in *run_suite.py*) echo "py-stub $* wording=${PR_TITLE-unset},${PR_BODY-unset},${PR_LABELS-unset}${KSTYLEUI_RELEASE:+ release}" >> gate.log; exit 0 ;; esac\n'
            stubs = {"bin/luacheck": version(versions[0], version_exits[0]), "bin/pre-commit": version(versions[1], version_exits[1]) + log,
                     "bin/py-stub": suite + log,
                     "scripts/check-suppressions.sh": '[ -z "${GATE_DURING:-}" ] || bash -c "$GATE_DURING"\n' + log, "Tools/hooks/check-pr.sh": 'echo "$(basename "$0") $* title=$PR_TITLE" >> gate.log\n'}
            for name, body in stubs.items():
                (root / name).write_text("#!/usr/bin/env bash\n" + body, encoding="utf-8", newline="\n")
                os.chmod(root / name, 0o755)
            (root / "Tools/regression/run-all.sh").write_text(
                'pick_python() { py=(py-stub); }\n'
                'if [ "${BASH_SOURCE[0]}" = "$0" ]; then\n'
                '\techo "run-all.sh [$*] KSTYLEUI_FULL=${KSTYLEUI_FULL:-unset} KSTYLEUI_RELEASE=${KSTYLEUI_RELEASE:-unset} LUA=${LUA-unset}" >> gate.log\n'
                'fi\n', encoding="utf-8", newline="\n")
            (root / ".gitignore").write_text("gate.log\n", encoding="utf-8", newline="\n")
            git(root, "init", "-q")
            git(root, "add", "-A")
            git(root, "commit", "-q", "-m", "stand-ins")
            if dirty:
                (root / "scripts/check-suppressions.sh").write_text("#!/usr/bin/env bash\n" + stubs["scripts/check-suppressions.sh"] + "# edited\n",
                                                                    encoding="utf-8", newline="\n")
            commit = subprocess.run(["git", "rev-parse", "HEAD"], cwd=root, check=True, capture_output=True, text=True).stdout.strip()
            env = {key: value for key, value in runner_environment().items()
                   if key not in ("GATE_BASE", "PR_TITLE", "PR_BODY", "PR_BODY_FILE", "PR_LABELS")}
            env.update(PATH=str(root / "bin") + os.pathsep + env["PATH"], LUA="luajit", GATE_FAIL=failing, GATE_DURING=during, **pr)
            result = subprocess.run(["bash", "scripts/gate.sh", *args], cwd=root, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                    text=True)
            logged = root / "gate.log"
            commands = logged.read_text(encoding="utf-8").splitlines() if logged.exists() else []
            return (result.returncode, [line.replace(commit, "<commit>") for line in result.stdout.splitlines()],
                    [command.replace(commit, "<commit>") for command in commands])

    def run_release_gate(self, failing=""):
        return self.run_gate("release", "--shard", "1/8", failing=failing)

    def test_release_group_runs_lint_every_lua_file_and_the_python_suite(self):
        # The owner's ruling: a pull request runs the tests its change can reach; a release runs every test first.
        code, lines, commands = self.run_release_gate()
        self.assertEqual(commands, [
            "py-stub Tools/dev/crlf.py --check",
            "pre-commit run --all-files --show-diff-on-failure",
            "py-stub Tools/locale/strings.py check",
            "check-suppressions.sh origin/staging",
            "run-all.sh [] KSTYLEUI_FULL=1 KSTYLEUI_RELEASE=1 LUA=unset",
            "py-stub Tools/tests/run_suite.py origin/staging wording=unset,unset,unset release",
        ])
        self.assertEqual((code, lines[-1]), (0, "gate passed (release) at <commit>"))

    def test_release_group_fails_when_one_check_fails(self):
        code, lines, commands = self.run_release_gate(failing="pre-commit")
        self.assertEqual(code, 1)
        self.assertFalse([line for line in lines if line.startswith("gate passed")])
        self.assertEqual(len(commands), 6, "the later checks still run")

    def test_a_pass_with_uncommitted_changes_names_no_commit(self):
        # The owner's ruling, checks run locally: the "local gate" mark quotes the last line, so only a run of the committed tree may name the commit.
        code, lines, _ = self.run_gate("lint", dirty=True)
        self.assertEqual(code, 0)
        self.assertTrue(lines[-1].startswith("gate passed (lint) with uncommitted changes"), lines[-1])
        self.assertNotIn("<commit>", lines[-1])
        # Interrogate on e8a96e8ea: with status.showUntrackedFiles=no, a file the run could read but no commit holds was
        # hidden, and the pass named the commit.
        code, lines, _ = self.run_gate("lint", during="touch untracked.py", GIT_CONFIG_COUNT="1",
                                       GIT_CONFIG_KEY_0="status.showUntrackedFiles", GIT_CONFIG_VALUE_0="no")
        self.assertEqual(code, 0, lines)
        self.assertTrue(lines[-1].startswith("gate passed (lint) with uncommitted changes"), lines[-1])

    def test_the_default_gate_lints_only_the_changed_files_and_runs_no_tests(self):
        # The captain's ruling: before each push, only the fast checks, with luacheck limited to changed files.
        code, lines, commands = self.run_gate(GATE_BASE="HEAD")
        self.assertEqual(commands, [
            "py-stub Tools/dev/crlf.py --check",
            "pre-commit run --from-ref <commit> --to-ref HEAD --show-diff-on-failure",
            "py-stub Tools/locale/strings.py check",
            "check-suppressions.sh HEAD",
        ])
        self.assertEqual((code, lines[-1]), (0, "gate passed (fast) at <commit>"))

    def test_a_pass_names_no_commit_when_the_working_copy_moved_during_the_run(self):
        # KSTY-58: a run that ended on a new commit had printed "gate passed (all) at <new commit>" for a tree it never tested.
        code, lines, _ = self.run_gate("lint", during="git -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false "
                                                     "commit -q --allow-empty -m moved")
        self.assertEqual(code, 0)
        self.assertRegex(lines[-1], r"^gate passed \(lint\) on a working copy that moved from <commit> to [0-9a-f]{40} during the run: "
                                    r"run again on the new commit$")

    def test_a_pass_names_no_commit_when_the_changes_were_committed_during_the_run(self):
        # KSTY-58: uncommitted changes at the start mean the tested tree is not the commit the run ends on.
        code, lines, _ = self.run_gate("lint", dirty=True, during="git add -A && git -c user.name=t -c user.email=t@example.com "
                                                                  "-c commit.gpgsign=false commit -q -m done")
        self.assertEqual(code, 0)
        self.assertTrue(lines[-1].startswith("gate passed (lint) with uncommitted changes"), lines[-1])

    def test_lint_fails_unless_luacheck_and_pre_commit_are_the_pinned_versions(self):
        # The owner's ruling, checks run locally: the gate checks the two lint tool versions, as no workflow does.
        for versions, step in ((("Luacheck: 1.1.2", "pre-commit 4.7.0"), "luacheck is 1.2.0"),
                               (("Luacheck: 1.2.0", "pre-commit 4.7.10"), "pre-commit is 4.7.0")):
            with self.subTest(step=step):
                code, lines, _ = self.run_gate("lint", versions=versions)
                self.assertEqual(code, 1)
                self.assertFalse([line for line in lines if line.startswith("gate passed")])
        self.assertEqual(self.run_gate("lint")[0], 0)

    def test_a_version_check_fails_when_the_tool_fails_after_printing_the_pinned_banner(self):
        # Intent: DC-20261207-18, Codex r6: the version check dropped the tool's exit code, so a pre-commit --version that
        # printed the pinned banner and exited 23 still gave "gate passed".
        for group in ("fast", "lint", "all", "release"):
            with self.subTest(group=group, control=True):
                code, lines, _ = self.run_gate(group, GATE_BASE="HEAD")
                self.assertEqual(code, 0, lines)
            for version_exits, tool, step, banner in (((23, 0), "luacheck", "luacheck is 1.2.0", "Luacheck: 1.2.0"),
                                                      ((0, 23), "pre-commit", "pre-commit is 4.7.0", "pre-commit 4.7.0")):
                with self.subTest(group=group, step=step):
                    code, lines, _ = self.run_gate(group, version_exits=version_exits, GATE_BASE="HEAD")
                    self.assertEqual(code, 1, lines)
                    self.assertIn("'{0} --version' exited 23: {1}".format(tool, banner), lines)
                    self.assertIn("== gate: {0} FAILED".format(step), lines)
                    self.assertFalse([line for line in lines if line.startswith("gate passed")])

    def test_a_version_check_reads_the_version_from_the_first_line_of_the_banner(self):
        # Intent: DC-20261207-18, Codex r6 interrogate: a banner whose first line named pre-commit 4.8.0 passed because a
        # later line held the pinned one, and a carriage return inside the version was deleted before the match.
        for versions, failed in (
                (("Luacheck: 1.2.0\nLua: LuaJIT 2.1\nArgparse: 0.7.2", "pre-commit 4.7.0"), None),
                (("Luacheck: 1.2.0\r", "pre-commit 4.7.0\r"), None),
                (("Luacheck: 1.2.0", "pre-commit 4.8.0\npre-commit 4.7.0"), "pre-commit is 4.7.0"),
                (("Luacheck: 1.1.2\nLuacheck: 1.2.0", "pre-commit 4.7.0"), "luacheck is 1.2.0"),
                (("Luacheck: 1.2.0", "pre-commit 4.7\r.0"), "pre-commit is 4.7.0")):
            with self.subTest(versions=versions):
                code, lines, _ = self.run_gate("lint", versions=versions)
                if failed is None:
                    self.assertEqual(code, 0, lines)
                    continue
                self.assertEqual(code, 1, lines)
                self.assertIn("== gate: {0} FAILED".format(failed), lines)
                self.assertFalse([line for line in lines if line.startswith("gate passed")])
        # Interrogate on e8a96e8ea: luacheck is a Lua script, so startup code in LUA_INIT printed before its banner.
        code, lines, _ = self.run_gate("lint", LUA_INIT="example startup")
        self.assertEqual(code, 0, lines)

    def test_the_wording_check_runs_only_when_the_title_is_given(self):
        # The owner's ruling, checks run locally: the gate checks the pull request's wording when PR_TITLE is set.
        _, _, commands = self.run_gate("lint", PR_TITLE="fix(core): keep the bar")
        self.assertIn("check-pr.sh origin/staging title=fix(core): keep the bar", commands)
        _, _, commands = self.run_gate("lint")
        self.assertFalse([command for command in commands if command.startswith("check-pr.sh")])

    def test_the_python_suite_does_not_inherit_the_pull_request_wording(self):
        # The suite's own check-pr.sh tests set their own wording; the gate's must not leak into them.
        _, _, commands = self.run_gate("python", PR_TITLE="Not a title", PR_BODY="body", PR_LABELS="release")
        self.assertEqual(commands, ["py-stub Tools/tests/run_suite.py origin/staging wording=unset,unset,unset"])

    def fixture_gate(self, args, runners, change=None, message="change", **settings):
        """Run the real gate.sh and run-all.sh with args in a fresh repository. runners maps a path to the text of the Lua
        runner, the Python suite and what they load; luacheck, pre-commit and the lint scripts are stand-ins that pass.
        origin/staging is the first commit; change maps a path to its new text, committed on top with message.
        The host's CI, runner and Lua settings are left out of the environment, and settings are added to it."""
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "bin").mkdir()
            stand_ins = {
                "bin/luacheck": '#!/usr/bin/env bash\n[ "$1" = --version ] && echo "Luacheck: 1.2.0"\nexit 0\n',
                "bin/pre-commit": '#!/usr/bin/env bash\n[ "$1" = --version ] && echo "pre-commit 4.7.0"\nexit 0\n',
                "scripts/check-suppressions.sh": "exit 0\n",
                "Tools/hooks/check-pr.sh": "exit 0\n",
                "Tools/dev/crlf.py": "",
                "Tools/locale/strings.py": "",
                "scripts/gate.sh": GATE.read_text(encoding="utf-8"),
                "Tools/regression/run-all.sh": (REPO / "Tools/regression/run-all.sh").read_text(encoding="utf-8"),
            }
            for name, body in {**stand_ins, **runners}.items():
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                (root / name).write_text(body, encoding="utf-8", newline="\n")
                os.chmod(root / name, 0o755)
            git(root, "init", "-q")
            git(root, "add", "-A")
            git(root, "commit", "-q", "-m", "fixture")
            git(root, "update-ref", "refs/remotes/origin/staging", "HEAD")
            if change:
                for name, body in change.items():
                    (root / name).parent.mkdir(parents=True, exist_ok=True)
                    (root / name).write_text(body, encoding="utf-8", newline="\n")
                git(root, "add", "-A")
                git(root, "commit", "-q", "-m", message)
            env = {key: value for key, value in runner_environment().items()
                   if key not in ("GATE_BASE", "PR_TITLE", "PR_BODY", "PR_BODY_FILE", "PR_LABELS", "LUA")}
            env.update(PATH=str(root / "bin") + os.pathsep + env["PATH"], KSTYLEUI_SLOT_DIR=str(root / "slots"))
            env.update(settings)
            result = subprocess.run(["bash", "scripts/gate.sh", *args], cwd=root, env=env, capture_output=True, text=True)
            return result.returncode, result.stdout + result.stderr

    def failing_step_gate(self, group, lua_exit=0, python_exit=0):
        """Run the gate over stand-in runners: the Lua runner and the Python suite exit as given."""
        return self.fixture_gate([group], {
            "Tools/regression/run_all.py": 'import sys\nprint("lua runner stand-in")\nsys.exit({0})\n'.format(lua_exit),
            "Tools/tests/run_suite.py": 'import sys\nprint("python suite stand-in")\nsys.exit({0})\n'.format(python_exit)})

    def test_the_gate_exits_non_zero_when_the_lua_or_python_suite_fails(self):
        # Intent: a gate that prints a failed suite must not exit 0, or a caller reading only the exit code calls it a pass.
        code, out = self.failing_step_gate("all")
        self.assertEqual(code, 0, out)
        self.assertIn("gate passed (all)", out)
        code, out = self.failing_step_gate("all", lua_exit=1)
        self.assertEqual(code, 1, out)
        self.assertIn("gate FAILED", out)
        code, out = self.failing_step_gate("all", python_exit=1)
        self.assertEqual(code, 1, out)
        self.assertIn("gate FAILED: python suite", out)

    def test_a_script_stops_when_it_cannot_name_its_own_folder(self):
        # Intent: DC-20261207-18, premise pass after Codex r7: gate.sh, run-all.sh and check-suppressions.sh used dirname's
        # answer after dirname failed, so the gate passed on a step whose first command had failed.
        runners = {"bin/dirname": FAULTY_TOOL, "scripts/check-suppressions.sh": SUPPRESSIONS.read_text(encoding="utf-8"),
                   "Tools/hooks/mask_gallery_images.py": (REPO / "Tools/hooks/mask_gallery_images.py").read_text(encoding="utf-8"),
                   "Tools/regression/run_all.py": "print('lua runner stand-in')\n",
                   "Tools/tests/run_suite.py": "print('python suite stand-in')\n"}
        code, out = self.fixture_gate(["all"], runners)
        self.assertEqual(code, 0, out)
        self.assertIn("gate passed (all)", out)
        for script, step, lua_runs in (("scripts/gate.sh", None, False),
                                       ("scripts/check-suppressions.sh", "check-suppressions against origin/staging", True),
                                       ("Tools/regression/run-all.sh", "run-all.sh --affected origin/staging", False)):
            with self.subTest(script=script):
                code, out = self.fixture_gate(["all"], runners, FAULT_TOOL="dirname", FAULT_MATCH=script, FAULT="after")
                if step is None:
                    self.assertEqual(code, 2, out)
                    self.assertNotIn("== gate:", out, "it stops before any step")
                else:
                    self.assert_the_step_failed(code, out, step)
                self.assertEqual("lua runner stand-in" in out, lua_runs, out)

    def test_the_gate_fails_when_git_cannot_read_the_working_copy_as_it_starts_or_ends(self):
        # Intent: DC-20261207-18, Codex r4: the gate ignored git's exit codes, so a corrupt index read as a clean working
        # copy and a refused rev-parse as an empty commit, and the gate passed on a tree it could not name. The git
        # stand-in refuses rev-parse while the file REFUSE_REV_PARSE names exists, and passes everything else to git.
        git_stand_in = ('#!/usr/bin/env bash\n'
                        'if [ "$1" = rev-parse ] && [ -e "${REFUSE_REV_PARSE:-}" ]; then echo "fatal: refused" >&2; exit 128; fi\n'
                        'PATH=${PATH#*:} exec git "$@"\n')
        with tempfile.TemporaryDirectory() as folder:
            corrupt, refused, later = Path(folder, "index"), Path(folder, "refused"), Path(folder, "refused-later")
            corrupt.write_bytes(b"not an index\n")
            refused.touch()
            for case, settings, mid_run, failed in (
                    ("control", {}, "", None),
                    ("corrupt index", {"GIT_INDEX_FILE": str(corrupt)}, "", "before any test"),
                    ("rev-parse refused", {"REFUSE_REV_PARSE": str(refused)}, "", "before any test"),
                    ("index corrupted during the run", {}, 'Path(".git/index").write_bytes(b"not an index\\n")', "after the tests"),
                    ("rev-parse refused during the run", {"REFUSE_REV_PARSE": str(later)},
                     'Path(os.environ["REFUSE_REV_PARSE"]).touch()', "after the tests")):
                with self.subTest(case=case):
                    code, out = self.fixture_gate(["lua"], {
                        "bin/git": git_stand_in,
                        "Tools/regression/run_all.py": "import os\nfrom pathlib import Path\nprint('lua runner stand-in')\n"
                                                       + mid_run + "\n"}, **settings)
                    if failed is None:
                        self.assertEqual(code, 0, out)
                        self.assertIn("gate passed (lua) at ", out)
                        continue
                    self.assertEqual(code, 1, out)
                    self.assertIn("gate FAILED: git cannot read the working copy {0}, so the gate cannot say what it checked"
                                  .format(failed), out)
                    self.assertNotIn("gate passed", out)
                    self.assertEqual("lua runner stand-in" in out, failed == "after the tests", "it fails before any test")

    def test_the_gate_fails_before_any_test_when_a_gate_config_it_was_given_cannot_be_read(self):
        # Intent: DC-20261207-18, Codex r3: a named gate config that could not be opened was reported, yet the gate still
        # passed at this machine's default counts, so a caller reading only the exit code took it for a pass.
        runners = {name: (REPO / name).read_text(encoding="utf-8") for name in (
            "Tools/regression/run_all.py", "Tools/regression/runner_platform.py", "Tools/regression/affected.py",
            "Tools/tests/run_suite.py")}
        runners.update({"Tools/regression/test-x.lua": "print('test-x ran')\n",
                        "Tools/tests/test_x.py": "import unittest\n\n\nclass T(unittest.TestCase):\n    def test_a(self):\n        pass\n"})
        with tempfile.TemporaryDirectory() as folder:
            config = Path(folder, "gate.env")
            config.write_text("KSTYLEUI_SLOTS=1\nKSTYLEUI_PY_JOBS=1\n", encoding="utf-8", newline="\n")
            for args in (["lua", "test-x.lua"], ["python"]):
                with self.subTest(args=args, control=True):
                    code, out = self.fixture_gate(args, runners, KSTYLEUI_GATE_CONFIG=str(config), LUA=sys.executable)
                    self.assertEqual(code, 0, out)
                    self.assertIn("1 at a time", out, "a config it can read sets the width")
                with self.subTest(args=args):
                    code, out = self.fixture_gate(args, runners, KSTYLEUI_GATE_CONFIG=folder, LUA=sys.executable)
                    self.assertEqual(code, 1, out)
                    self.assertIn("FAIL gate config {0}: cannot read it (".format(folder), out)
                    self.assertIn("gate FAILED", out)
                    self.assertNotIn(" at a time", out, "it stops before it sizes or starts a run")

    def assert_the_step_failed(self, code, out, step):
        self.assertEqual(code, 1, out)
        self.assertIn("== gate: {0} FAILED".format(step), out)
        self.assertNotIn("gate passed", out)

    def suppression_gate(self, trailer, baseline=PIXEL, **faults):
        """Run the fast gate, with the real suppression check, over a change that adds one entry to baseline: a
        pixel_allow.tsv count from 4 to 5, or a line in a text baseline."""
        before, after = BASELINE_GROWTH[baseline]
        runners = {"bin/git": GIT_FAULTS, "bin/awk": FAULTY_TOOL, "bin/sort": FAULTY_TOOL,
                   "scripts/check-suppressions.sh": SUPPRESSIONS.read_text(encoding="utf-8"),
                   "Tools/hooks/mask_gallery_images.py": (REPO / "Tools/hooks/mask_gallery_images.py").read_text(encoding="utf-8"),
                   baseline: before}
        return self.fixture_gate(["fast"], runners, change={baseline: after},
                                 message="counts" + ("\n\n" + trailer if trailer else ""), **faults)

    def test_the_gate_fails_when_the_suppression_check_cannot_read_a_baseline_or_its_trailers(self):
        # Intent: DC-20261207-18, Codex r6 interrogate: the suppression check took a git error for "this baseline is absent"
        # and skipped it, built an empty base from one, and kept the trailer git printed before it failed, so the gate
        # passed on a baseline it never compared. The r7 premise pass: a count that printed nothing, and a text baseline
        # whose sort failed, read as no new entries.
        step = "check-suppressions against origin/staging"
        for baseline in BASELINE_GROWTH:
            with self.subTest(baseline=baseline, control=True):
                code, out = self.suppression_gate("", baseline)
                self.assert_the_step_failed(code, out, step)
                self.assertIn(baseline + ": 1 new suppression(s). A baseline may only shrink.", out)
                code, out = self.suppression_gate("Baseline-Growth: LEE-1234", baseline)
                self.assertEqual(code, 0, out)
                self.assertIn(baseline + ": 1 new suppression(s), allowed by Baseline-Growth: LEE-1234.", out)
        for trailer, baseline, fault, message in (
                ("", PIXEL, dict(GIT_REFUSE_READ="HEAD:" + PIXEL), "check-suppressions: git cannot read {0} at HEAD".format(PIXEL)),
                ("Baseline-Growth: LEE-1234", PIXEL, dict(GIT_REFUSE_READ="origin/staging:" + PIXEL),
                 "check-suppressions: git cannot read {0} at ".format(PIXEL)),
                ("Baseline-Growth: LEE-1234", PIXEL, dict(GIT_FAIL_AFTER="log:" + PIXEL),
                 "check-suppressions: git cannot read the commits that change " + PIXEL),
                ("", PIXEL, dict(FAULT_TOOL="awk", FAULT_MATCH="before[key]", FAULT="silent"),
                 "check-suppressions: cannot count the entries in " + PIXEL),
                ("", TEXT_BASELINE, dict(FAULT_TOOL="sort", FAULT_MATCH="/", FAULT="dead"),
                 "check-suppressions: cannot count the entries in " + TEXT_BASELINE)):
            with self.subTest(baseline=baseline, fault=fault):
                code, out = self.suppression_gate(trailer, baseline, **fault)
                self.assert_the_step_failed(code, out, step)
                self.assertIn(message, out)
                self.assertNotIn("allowed by", out)

    def wording_gate(self, other_lua, body="", labels="", **faults):
        """Run the lint gate, with the real check-pr.sh, over a change that sets the shipped Core/Other.lua to other_lua."""
        runners = {"bin/git": GIT_FAULTS, "bin/tr": FAULTY_TOOL, "bin/awk": FAULTY_TOOL,
                   "Tools/hooks/check-pr.sh": (REPO / "Tools/hooks/check-pr.sh").read_text(encoding="utf-8"),
                   "Core/Init.lua": "local _, ns = ...\nns.CODE_BUILD = 1\n", "Core/Other.lua": "local x = 1\n"}
        return self.fixture_gate(["lint"], runners, change={"Core/Other.lua": other_lua}, PR_TITLE="fix(core): keep the bar",
                                 PR_BODY=body, PR_LABELS=labels, **faults)

    def test_the_gate_fails_when_the_wording_check_cannot_read_its_inputs(self):
        # Intent: DC-20261207-18, Codex r6 interrogate and r7: check-pr.sh lost the changed-path list it had written, read a
        # failed git show as a file without release markers, and compared two empty strings after lowercasing failed,
        # so each change below passed the gate although the same change fails it when every read works.
        step = "check-pr against origin/staging"
        changelog = "## Changelog\nFixed: a thing players see.\n"
        for name, rows, rule, fault, message in (
                ("changed-path list", dict(other_lua="local x = 2\n"), "Add a line under '## Changelog'",
                 dict(GIT_FAIL_AFTER="diff:--name-status"), "check-pr: cannot read the list of files changed against 'origin/staging'"),
                ("blob at HEAD", dict(other_lua="local x = 1\nns.CODE_BUILD = 1\n", body=changelog),
                 "Only a PR labelled 'release' may change a version or CODE_BUILD.",
                 dict(GIT_REFUSE_READ="HEAD:Core/Other.lua"), "check-pr: cannot read Core/Other.lua at HEAD"),
                ("label names", dict(other_lua="local x = 2\n", labels="docs"), "Add a line under '## Changelog'",
                 dict(FAULT_TOOL="tr", FAULT_MATCH="[:upper:]", FAULT="dead"), "check-pr: cannot read the labels in PR_LABELS")):
            with self.subTest(name=name, control=True):
                code, out = self.wording_gate(**rows)
                self.assert_the_step_failed(code, out, step)
                self.assertIn(rule, out)
            with self.subTest(name=name):
                code, out = self.wording_gate(**rows, **fault)
                self.assert_the_step_failed(code, out, step)
                self.assertIn(message, out)
                self.assertNotIn("check-pr: ok", out)
        code, out = self.wording_gate("local x = 2\n", body=changelog, labels="Docs, Bug")
        self.assertEqual(code, 0, out)
        self.assertIn("check-pr: ok (1 shipped files changed)", out)
        # Intent: Codex r7 and r8: the changelog parser's answer was used after the parser failed, and its exit status alone
        # read as a changelog when it printed nothing, so a body it could not read passed.
        for fault in ("after", "dead", "silent"):
            with self.subTest(name="changelog parser", fault=fault):
                code, out = self.wording_gate("local x = 2\n", body=changelog, FAULT_TOOL="awk", FAULT_MATCH="hangelog", FAULT=fault)
                self.assert_the_step_failed(code, out, step)
                self.assertIn("check-pr: cannot read the changelog in the PR body", out)
                self.assertNotIn("check-pr: ok", out)

    def test_the_gate_uses_only_a_python_that_names_its_own_path(self):
        # Intent: DC-20261207-18, Codex r6 interrogate: a Python that passed "import sys" and then failed to print its path
        # was exported as KSTYLEUI_PYTHON with no path, and the gate passed on it instead of falling back or stopping.
        suite = {"Tools/tests/run_suite.py": "import os\nprint('suite ran with KSTYLEUI_PYTHON=' + os.environ['KSTYLEUI_PYTHON'])\n"}
        with tempfile.TemporaryDirectory() as folder:
            tools, home = Path(folder, "tools"), Path(folder, "home")
            tools.mkdir()
            home.mkdir()
            for name in ("bash", "git", "dirname", "env"):
                symlink_or_skip(self, tools / name, shutil.which(name))
            pythons = {"answers": '#!/usr/bin/env bash\nexec "{0}" "$@"\n'.format(sys.executable),
                       "fails": '#!/usr/bin/env bash\ncase "$*" in *"print(sys.executable)"*) exit 23 ;; esac\nexec "{0}" "$@"\n'
                       .format(sys.executable)}
            for name, text in pythons.items():
                (Path(folder) / name).write_text(text, encoding="utf-8", newline="\n")
                os.chmod(Path(folder) / name, 0o755)
            settings = dict(PATH=str(tools), HOME=str(home))
            code, out = self.fixture_gate(["python"], suite, KSTYLEUI_PYTHON=str(Path(folder, "answers")), **settings)
            self.assertEqual(code, 0, out)
            self.assertIn("suite ran with KSTYLEUI_PYTHON=" + sys.executable + "\n", out)
            with self.subTest(fallback=None):
                code, out = self.fixture_gate(["python"], suite, KSTYLEUI_PYTHON=str(Path(folder, "fails")), **settings)
                self.assertEqual(code, 2, out)
                self.assertIn("No Python found; install Python 3 or set KSTYLEUI_PYTHON.", out)
                self.assertNotIn("suite ran", out)
                self.assertNotIn("gate passed", out)
            with self.subTest(fallback="python3"):
                symlink_or_skip(self, tools / "python3", Path(folder, "answers"))
                code, out = self.fixture_gate(["python"], suite, KSTYLEUI_PYTHON=str(Path(folder, "fails")), **settings)
                self.assertEqual(code, 0, out)
                self.assertIn("failed the import check; falling back", out)
                self.assertIn("suite ran with KSTYLEUI_PYTHON=" + sys.executable + "\n", out)

    def test_a_lua_run_stops_when_it_cannot_tell_which_lua_it_has(self):
        # Intent: DC-20261207-18, Codex r6 interrogate and r7: a failed "lua5.1 -v" probe, an empty or unknown answer, and an
        # empty LUA each read as "not PUC Lua 5.1.5", which made the run unbudgeted and skipped the CPU allowance check, so a
        # change that grew the allowance list passed the gate. The lua5.1 stand-in answers the probe as LUA_PROBE says, the
        # way real PUC Lua 5.1.5 and LuaJIT answer, and runs test files with Python, which reads print() alike. run_all.py
        # finds it with shutil.which, which on Windows looks only for names with a PATHEXT suffix, so there it is a .bat.
        replies = {"puc": ("Lua 5.1\ntrue\n", "Lua 5.1.5  Copyright (C) 1994-2012 Lua.org, PUC-Rio\n"),
                   "luajit": ("LuaJIT 2.1.1795119671 -- Copyright (C) 2005-2026 Mike Pall.\nLua 5.1\nfalse\n", ""),
                   "garbage": ("not a version\n", ""), "empty": ("", "")}
        stand_in = ("import os, subprocess, sys\n"
                    "if sys.argv[1:2] == ['-v']:\n"
                    "    if os.environ.get('LUA_INIT'):\n"
                    "        print(os.environ['LUA_INIT'])\n"
                    "    if os.environ['LUA_PROBE'] == 'fails':\n"
                    "        sys.exit(23)\n"
                    "    out, err = {0!r}[os.environ['LUA_PROBE']]\n"
                    "    sys.stdout.write(out)\n"
                    "    sys.stderr.write(err)\n"
                    "    sys.exit(0)\n"
                    "sys.exit(subprocess.call([sys.executable, *sys.argv[1:]]))\n").format(replies)
        if os.name == "nt":
            launcher = {"bin/lua5.1.bat": '@"{0}" "%~dp0lua_stand_in.py" %*\n'.format(sys.executable)}
        else:
            launcher = {"bin/lua5.1": "#!/bin/sh\nexec '{0}' \"$(dirname \"$0\")/lua_stand_in.py\" \"$@\"\n".format(sys.executable)}
        runners = {name: (REPO / name).read_text(encoding="utf-8") for name in (
            "Tools/regression/run_all.py", "Tools/regression/runner_platform.py", "Tools/regression/affected.py")}
        runners.update({"bin/lua_stand_in.py": stand_in, **launcher, "Tools/regression/test-x.lua": "print('test-x ran')\n",
                        "Tools/regression/cpu_allowances.tsv": ""})
        grown = {"Tools/regression/cpu_allowances.tsv": "test-x.lua 30 LEE-5827\n"}
        step = "run-all.sh test-x.lua"
        # Intent: Codex r8: startup code in LUA_INIT, which PUC Lua 5.1.5 runs before -e and prints from, made the probe
        # reject the real interpreter.
        for settings in ({"LUA_PROBE": "puc"}, {"LUA_PROBE": "puc", "LUA": ""}, {"LUA_PROBE": "puc", "LUA_INIT": "startup output"}):
            with self.subTest(**settings):
                code, out = self.fixture_gate(["lua", "test-x.lua"], runners, change=grown, **settings)
                self.assert_the_step_failed(code, out, step)
                self.assertIn("FAIL cpu_allowances.tsv may only shrink", out)
        code, out = self.fixture_gate(["lua", "test-x.lua"], runners, change=grown, LUA_PROBE="luajit")
        self.assertEqual(code, 0, out)
        self.assertIn("not budgeted: CPU requires default PUC Lua 5.1.5", out)
        self.assertIn("passed 1, failed 0", out)
        unknown = "it answered as neither PUC Lua 5.1.5 nor LuaJIT when asked its version"
        for probe, reason in (("fails", "it exited 23 when asked its version"), ("empty", unknown), ("garbage", unknown)):
            with self.subTest(probe=probe):
                code, out = self.fixture_gate(["lua", "test-x.lua"], runners, change=grown, LUA_PROBE=probe)
                self.assert_the_step_failed(code, out, step)
                self.assertRegex(out, r"FAIL cannot tell which Lua \S+lua5\.1 is: " + re.escape(reason))
                self.assertNotIn("passed 1", out)


if __name__ == "__main__":
    unittest.main()
