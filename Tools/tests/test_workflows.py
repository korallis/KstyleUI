"""Tests for .github: pinned actions, dropped credentials, minimal permissions, the checks workflow and the release."""

import json
import os
import re
import subprocess
import tempfile
import textwrap
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
WORKFLOWS = REPO / ".github" / "workflows"

USES = re.compile(r"^\s*(?:- )?uses: (\S+)(.*)$", re.M)
STEP_OR_JOB = re.compile(r"^(\s+- |  \S)")


def workflows():
    return sorted(WORKFLOWS.glob("*.yml"))


def steps_after(text, start):
    """Return the step text from offset start up to the next step or job."""
    lines = text[start:].splitlines()
    block = [lines[0]]
    for line in lines[1:]:
        if STEP_OR_JOB.match(line):
            break
        block.append(line)
    return "\n".join(block)


def step_guard_runs(expression, cancelled, checkout, commit, check_zip="success"):
    """Evaluate supported step guards using the supplied outcomes."""
    inner = expression.strip()
    if not (inner.startswith("${{") and inner.endswith("}}")):
        raise ValueError("not a ${{ }} expression: " + expression)
    python = inner[3:-2].replace("!cancelled()", "(not cancelled)").replace("&&", " and ")
    python = python.replace("steps.checkout.outcome", "checkout").replace("steps.commit.outcome", "commit")
    python = python.replace("steps.check_zip.outcome", "check_zip")
    return eval(python, {"__builtins__": {}},
                {"cancelled": cancelled, "checkout": checkout, "commit": commit, "check_zip": check_zip})


def jobs_of(text):
    """Return {job id: job text} for a workflow's jobs."""
    parts = re.split(r"(?m)^  ([\w-]+):$", text.split("\njobs:\n", 1)[1])
    return dict(zip(parts[1::2], parts[2::2]))


class WorkflowsTest(unittest.TestCase):
    def test_every_action_is_pinned_by_full_sha_with_its_version(self):
        uses = [(path.name, m) for path in workflows() for m in USES.finditer(path.read_text(encoding="utf-8"))]
        self.assertGreaterEqual(len(uses), 5)
        for name, match in uses:
            self.assertRegex(match.group(1), r"^[\w.-]+/[\w./-]+@[0-9a-f]{40}$", name)
            self.assertRegex(match.group(2), r"^ # v\d", name)

    def test_every_checkout_drops_credentials(self):
        for path in workflows():
            text = path.read_text(encoding="utf-8")
            for match in USES.finditer(text):
                if match.group(1).startswith("actions/checkout@"):
                    self.assertIn("persist-credentials: false", steps_after(text, match.start()), path.name)

    def test_every_workflow_sets_minimal_permissions(self):
        for path in workflows():
            text = path.read_text(encoding="utf-8")
            self.assertRegex(text, r"(?m)^permissions:", path.name)
            self.assertNotRegex(text, r"(?m)^permissions:\s*\n\s+[\w-]+: write$", path.name)
            writes = re.findall(r"(?m)^\s+([\w-]+): write$", text)
            if path.name == "release.yml":
                # Only the upload job may write, and only the repository contents, for the GitHub release.
                self.assertEqual(writes, ["contents"], path.name)
            else:
                self.assertEqual(writes, [], path.name)

    def test_release_runs_only_for_version_tags_on_main(self):
        text = (WORKFLOWS / "release.yml").read_text(encoding="utf-8")
        on = text.split("\non:\n", 1)[1].split("\npermissions:", 1)[0]
        self.assertNotIn("pull_request", on)
        self.assertRegex(on, r"tags:\s*\n\s+- \"v\*\"")
        self.assertIn("merge-base --is-ancestor", text)
        self.assertIn("bash Tools/hooks/check-package.sh", text)

    def test_release_reads_secrets_only_in_the_upload_steps(self):
        text = (WORKFLOWS / "release.yml").read_text(encoding="utf-8")
        secret_lines = [line.strip() for line in text.splitlines() if "secrets." in line]
        self.assertEqual(
            sorted(secret_lines),
            sorted([
                "CF_API_KEY: ${{ secrets.CF_API_KEY }}",
                "WAGO_API_TOKEN: ${{ secrets.WAGO_API_TOKEN }}",
                "GITHUB_OAUTH: ${{ secrets.GITHUB_TOKEN }}",
                "GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}",
                "GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}",
                "DISCORD_RELEASE_WEBHOOK: ${{ secrets.DISCORD_RELEASE_WEBHOOK }}",
                "DISCORD_RELEASE_WEBHOOK: ${{ secrets.DISCORD_RELEASE_WEBHOOK }}",
            ]),
        )
        self.assertEqual(list(jobs_of(text)), ["check", "release", "discord-repost"])

    def test_release_runs_no_test_suite_and_uploads_only_after_check(self):
        # The owner's ruling: Actions makes the release; lint and the suites run locally on the commit before the tag.
        text = (WORKFLOWS / "release.yml").read_text(encoding="utf-8")
        for needle in ("gate.sh", "run-all", "unittest discover", "run_suite", "proof"):
            self.assertNotIn(needle, text)
        self.assertEqual(re.findall(r"(?m)^    needs: (.+)$", jobs_of(text)["release"]), ["check"])

    def test_release_upload_requires_successful_dependencies(self):
        jobs = jobs_of((WORKFLOWS / "release.yml").read_text(encoding="utf-8"))
        self.assertEqual(re.findall(r"(?m)^    if: (.+)$", jobs["release"]), ["github.event_name == 'push'"])

    def test_manual_release_dispatch_can_only_post_to_discord(self):
        text = (WORKFLOWS / "release.yml").read_text(encoding="utf-8")
        self.assertIn("workflow_dispatch:", text)
        for name, job in jobs_of(text).items():
            guard = re.search(r"(?m)^    if: (.+)$", job).group(1)
            expression = guard.replace("github.event_name", "'workflow_dispatch'")
            expression = expression.replace("github.event.pull_request.head.repo.full_name", "'fork'")
            expression = expression.replace("github.repository", "'repo'").replace("&&", "and").replace("||", "or")
            if not eval(expression, {"__builtins__": {}}):
                continue
            self.assertIn("github.event_name == 'workflow_dispatch'", job, name)
            self.assertIn("contents: read", job, name)
            self.assertNotIn("contents: write", job, name)
            self.assertNotIn("packager@", job, name)
            self.assertNotIn("release upload", job, name)
            self.assertNotIn("iconset.py", job, name)
            self.assertNotRegex(job, r"CF_API_KEY|WAGO_API_TOKEN|GITHUB_OAUTH", name)
        self.assertRegex(text, r"\n      roadmap:\n        description: .+\n        type: boolean\n")

    def test_manual_dispatch_runs_discord_post_in_the_chosen_mode(self):
        job = jobs_of((WORKFLOWS / "release.yml").read_text(encoding="utf-8"))["discord-repost"]
        script = textwrap.dedent(job.split("run: |\n", 1)[1])
        stubs = 'git() { echo "git $*"; [ "$TAG" = v1 ]; }\npython3() { echo "python3 $*"; }\n'
        post, tag = "python3 Tools/release/discord_post.py ", "git show-ref --verify refs/tags/"
        for roadmap, ref, ids, expected in (("true", "", "", post + "--roadmap"), ("true", "", "1", post + "--roadmap --edit 1"),
                                            ("false", "v1", "", tag + "v1\n" + post + "v1"),
                                            ("false", "v1", "1,2", tag + "v1\n" + post + "--edit v1 1,2"), ("false", "v2", "", tag + "v2")):
            env = dict(os.environ, ROADMAP=roadmap, TAG=ref, MESSAGE_IDS=ids)
            run = subprocess.run([os.environ.get("TEST_BASH", "bash"), "-e", "-c", stubs + script],
                                 env=env, capture_output=True, text=True)
            self.assertEqual((run.stdout.strip(), run.returncode == 0), (expected, ref != "v2"), (roadmap, ref, ids, run.stderr))

    def test_release_check_cannot_ignore_errors(self):
        text = (WORKFLOWS / "release.yml").read_text(encoding="utf-8")
        jobs = jobs_of(text)
        self.assertNotIn("continue-on-error:", jobs["check"])
        steps = jobs["release"].split("\n      - ")[1:]
        for step in steps[:-1]:
            self.assertNotIn("continue-on-error:", step)
        self.assertIn("name: Post the changelog to Discord", steps[-1])
        self.assertIn("continue-on-error: true", steps[-1])
        self.assertIn("DISCORD_RELEASE_WEBHOOK: ${{ secrets.DISCORD_RELEASE_WEBHOOK }}", steps[-1])
        self.assertIn('run: python3 Tools/release/discord_post.py "$GITHUB_REF_NAME"', steps[-1])

    def test_release_check_validates_the_tag_changelog(self):
        job = jobs_of((WORKFLOWS / "release.yml").read_text(encoding="utf-8"))["check"]
        step = next(step for step in job.split("\n      - ") if "Tools.tests.test_release_changelog" in step)
        self.assertEqual(re.findall(r"(?m)^        run: (.+)$", step),
                         ["python3 -m unittest Tools.tests.test_release_changelog"])
        self.assertNotIn("if:", step)
        self.assertNotIn("continue-on-error:", step)

    def test_release_builds_the_icon_pack_in_both_jobs_and_uploads_it_beside_the_addon_zip(self):
        text = (WORKFLOWS / "release.yml").read_text(encoding="utf-8")
        check, release = text.split("\n  release:\n", 1)
        # The check job builds and inspects the pack without uploading; the release job builds it again and
        # uploads KstyleUI-Icons-<version>.zip to the GitHub release the packager made.
        self.assertIn("Tools/icons/iconset.py pack", check)
        self.assertIn('"$KSTYLEUI_PILLOW_PYTHON" Tools/icons/iconset.py pack', check, "pack needs Pillow to read the PNGs")
        self.assertIn("Tools/icons/iconset.py verify", check)
        self.assertIn('python3 Tools/icons/iconset.py pack', release, "the upload job's only Python has Pillow")
        self.assertRegex(release, r"KstyleUI-Icons-\$\{GITHUB_REF_NAME#v\}\.zip")
        self.assertIn("gh release upload", release)
        self.assertNotIn("gh release upload", check)
        self.assertRegex(release, r"zip -r .*Interface", "the zip holds the Interface/Icons tree")
        packager = release.index("uses: BigWigsMods/packager@")
        for step in ("actions/setup-python@", "pip install Pillow", "Tools/icons/iconset.py pack"):
            self.assertLess(release.index(step), packager, f"{step} can fail: run it before the packager publishes")
        self.assertLess(packager, release.index("gh release upload"))

    def test_release_page_shows_only_its_version_after_the_upload(self):
        release = jobs_of((WORKFLOWS / "release.yml").read_text(encoding="utf-8"))["release"]
        notes = release.index('python3 Tools/release/discord_post.py --notes "$GITHUB_REF_NAME"')
        self.assertLess(release.index("uses: BigWigsMods/packager@"), notes)
        self.assertLess(notes, release.index('gh release edit "$GITHUB_REF_NAME" --notes-file'))

    def test_actions_runs_the_checks_the_nightly_suite_and_the_release(self):
        # The captain's ruling: on each pull request, the GitHub Actions workflow; nightly or before a release, the full suite.
        self.assertEqual([path.name for path in workflows()], ["checks.yml", "nightly.yml", "pr-rules.yml", "release.yml"])
        self.assertFalse((REPO / ".github" / "actionlint.yaml").exists(), "no workflow uses a self-hosted runner label")

    def test_every_job_runs_on_a_hosted_runner(self):
        for path in workflows():
            jobs = jobs_of(path.read_text(encoding="utf-8"))
            self.assertTrue(jobs, path.name)
            for job, body in jobs.items():
                hosted = "windows-latest" if (path.name, job) == ("checks.yml", "windows") else "ubuntu-latest"
                self.assertEqual(re.search(r"(?m)^    runs-on: (.+)$", body).group(1), hosted, f"{path.name}: {job}")

    def test_release_jobs_run_for_a_tag_push_or_a_manual_repost(self):
        for job, body in jobs_of((WORKFLOWS / "release.yml").read_text(encoding="utf-8")).items():
            guard = re.search(r"(?m)^    if: (.*)$", body)
            self.assertIsNotNone(guard, f"release.yml: {job} has no event guard")
            expected = "github.event_name == 'workflow_dispatch'" if job == "discord-repost" else "github.event_name == 'push'"
            self.assertEqual(guard.group(1), expected, f"release.yml: {job}")

    def events(self, name):
        on = (WORKFLOWS / name).read_text(encoding="utf-8").split("\non:\n", 1)[1].split("\n\n", 1)[0]
        return on, re.findall(r"(?m)^  ([\w-]+):", on)

    def test_which_workflows_run_for_a_pull_request_and_on_a_schedule(self):
        self.assertTrue(set(self.events("release.yml")[1]) <= {"push", "workflow_dispatch"})
        self.assertEqual(self.events("pr-rules.yml")[1], ["pull_request"])
        on, events = self.events("nightly.yml")
        self.assertEqual(events, ["schedule", "workflow_dispatch", "pull_request"])
        self.assertIn("  pull_request:\n    types: [labeled]", on)
        on, events = self.events("checks.yml")
        self.assertEqual(events, ["pull_request", "push", "workflow_dispatch"])
        self.assertIn("    branches: [staging, main]\n", on)
        self.assertNotIn("branches", on.split("\n  push:", 1)[0], "every pull request runs, whatever its base")

    def test_no_workflow_skips_fork_pull_requests_or_reads_a_secret_outside_the_release(self):
        for name in ("checks.yml", "nightly.yml", "pr-rules.yml"):
            text = (WORKFLOWS / name).read_text(encoding="utf-8")
            self.assertNotIn("head.repo", text, name)
            self.assertNotRegex(text, r"secrets\.|: write", name)

    def test_pull_request_checks_pick_by_what_changed(self):
        # The captain's ruling (d:d-qp9lxr): run only the checks a change can affect; a docs-only change runs no Lua tests.
        text = (WORKFLOWS / "checks.yml").read_text(encoding="utf-8")
        jobs = jobs_of(text)
        self.assertEqual(list(jobs), ["scope", "lua", "lua-deps", "lint-python-package", "windows", "checks"])
        self.assertIn("    needs: [scope]\n    if: needs.scope.outputs.lua == 'true'\n", jobs["lua"])
        self.assertIn('      KSTYLEUI_DEPS_VERIFY: "1"\n', jobs["lua"])
        self.assertIn('run: bash Tools/regression/run-all.sh --shard "$SHARD/$SHARD_TOTAL" --affected "$BASE"\n', jobs["lua"])
        self.assertIn('run: GATE_BASE="$BASE" bash scripts/gate.sh fast\n', jobs["lint-python-package"])
        self.assertIn("""run: '"$KSTYLEUI_PYTHON" Tools/tests/run_suite.py "$BASE" --skip test_render_deterministic.py'\n""",
                      jobs["lint-python-package"])
        self.assertIn("run: bash Tools/hooks/check-package.sh\n", jobs["lint-python-package"])

    def test_a_push_is_compared_from_where_it_started(self):
        # Review finding: a code commit followed by a docs commit in one push must still be checked.
        text = (WORKFLOWS / "checks.yml").read_text(encoding="utf-8")
        self.assertIn("  BASE: ${{ github.event_name == 'push' && github.event.before != "
                      "'0000000000000000000000000000000000000000' && github.event.before || 'HEAD^1' }}\n", text)
        for job in ("scope", "lua"):
            self.assertIn("fetch-depth: ${{ github.event_name == 'push' && '0' || '2' }}", jobs_of(text)[job], job)
        self.assertIn("fetch-depth: 0\n", jobs_of(text)["lint-python-package"])
        script = textwrap.dedent(jobs_of(text)["scope"].split("        run: |\n", 1)[1])
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.com", GIT_COMMITTER_NAME="t",
                       GIT_COMMITTER_EMAIL="t@example.com", GIT_CONFIG_GLOBAL=os.devnull)
            (root / "Tools" / "hooks").mkdir(parents=True)
            (root / "Tools" / "hooks" / "needs-lua.sh").write_bytes((REPO / "Tools" / "hooks" / "needs-lua.sh").read_bytes())
            subprocess.run(["git", "init", "-q"], cwd=root, env=env, check=True)
            for path, message in (("README.md", "former tip"), ("Core/A.lua", "code"), ("docs/A.md", "docs")):
                (root / path).parent.mkdir(parents=True, exist_ok=True)
                (root / path).write_text(message + "\n", encoding="utf-8")
                subprocess.run(["git", "add", "-A"], cwd=root, env=env, check=True)
                subprocess.run(["git", "commit", "-q", "-m", message], cwd=root, env=env, check=True)
            for base, lua in (("HEAD~2", "lua=true"), ("HEAD^1", "lua=false")):
                with self.subTest(base=base):
                    out = root / ("out-" + base.replace("~", "-").replace("^", "-"))
                    done = subprocess.run(["bash", "-e", "-c", script], cwd=root, capture_output=True, text=True,
                                          env=dict(env, BASE=base, GITHUB_OUTPUT=str(out)))
                    self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
                    self.assertEqual(out.read_text(encoding="utf-8").split()[0], lua)

    def scope(self, needs, changed):
        """Run the scope job's script in a repository whose last commit changes the file changed."""
        job = jobs_of((WORKFLOWS / "checks.yml").read_text(encoding="utf-8"))["scope"]
        script = textwrap.dedent(job.split("        run: |\n", 1)[1])
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            env = dict(os.environ, BASE="HEAD^1", GITHUB_OUTPUT=str(root / "out"), GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.com",
                       GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@example.com", GIT_CONFIG_GLOBAL=os.devnull)
            for step in (["init", "-q"], ["commit", "-q", "--allow-empty", "-m", "base"]):
                subprocess.run(["git", *step], cwd=root, env=env, check=True)
            (root / changed).parent.mkdir(parents=True, exist_ok=True)
            (root / changed).write_text("change\n", encoding="utf-8")
            subprocess.run(["git", "add", "-A"], cwd=root, env=env, check=True)
            subprocess.run(["git", "commit", "-q", "-m", "change"], cwd=root, env=env, check=True)
            (root / "Tools" / "hooks").mkdir(parents=True, exist_ok=True)
            (root / "Tools" / "hooks" / "needs-lua.sh").write_text(f"exit {needs}\n", encoding="utf-8")
            done = subprocess.run(["bash", "-e", "-c", script], cwd=root, env=env, capture_output=True, text=True)
            out = (root / "out").read_text(encoding="utf-8").split() if (root / "out").exists() else []
            return done.returncode, out

    def test_a_run_for_anything_but_a_pull_request_saves_the_records_that_hold_at_its_commit(self):
        # Task intent: pull requests start from records of their base commit, not a day old, and no failing or stale record is saved.
        jobs = jobs_of((WORKFLOWS / "checks.yml").read_text(encoding="utf-8"))
        upload = jobs["lua"][jobs["lua"].index("      - name: Keep this slice's records for the lua-deps job\n"):]
        self.assertIn("        if: github.event_name != 'pull_request'\n", upload)
        self.assertIn("          path: |\n            /home/runner/lua-deps.json\n            /home/runner/lua-deps-traced.json\n", upload)
        self.assertIn("          overwrite: true\n", steps_after(upload, 0), "a rerun slice must replace its own upload")
        self.assertIn("          if-no-files-found: error\n", steps_after(upload, 0), "an upload with no file keeps the earlier one")
        mark = jobs["lua"].index("      - name: Mark a slice that could not say which tests it ran\n")
        self.assertLess(jobs["lua"].index("        run: bash Tools/regression/run-all.sh "), mark)
        self.assertLess(mark, jobs["lua"].index("      - name: Keep this slice's records for the lua-deps job\n"))
        self.assertIn("        if: github.event_name != 'pull_request'\n", steps_after(jobs["lua"], mark))
        mark_script = textwrap.dedent(steps_after(jobs["lua"], mark).split("        run: |\n", 1)[1])
        uploaded = re.findall(r"(?m)^            /home/runner/(\S+)$", steps_after(upload, 0))
        self.assertIn("      KSTYLEUI_DEPS_CACHE: /home/runner/lua-deps.json\n", jobs["lua"])
        self.assertIn("      KSTYLEUI_DEPS_TRACED: /home/runner/lua-deps-traced.json\n", jobs["lua"])
        job = jobs["lua-deps"]
        self.assertIn("\n    needs: [lua]\n", job)
        self.assertEqual(re.findall(r"(?m)^ +(?:- )?if: (.*)$", job),
                         ["github.event_name != 'pull_request'", "steps.merge.outputs.saved == 'true'"],
                         "with no status function an if keeps success(), so a failed slice saves nothing")
        self.assertIn("          path: /home/runner/lua-deps.json\n"
                      "          key: lua-deps-${{ github.sha }}-${{ github.run_id }}-${{ github.run_attempt }}\n",
                      job, "the save uses the path the lua job restores, under its commit and a key a rerun cannot collide with")
        self.assertIn("      - if: steps.merge.outputs.saved == 'true'\n        uses: actions/cache/save@", job)
        step = job[job.index("      - name: Keep the records that hold at this commit\n"):]
        script = textwrap.dedent(step.split("        run: |\n", 1)[1].split("\n      - ", 1)[0])
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.com", GIT_COMMITTER_NAME="t",
                       GIT_COMMITTER_EMAIL="t@example.com", GIT_CONFIG_GLOBAL=os.devnull)
            (root / "Tools" / "regression").mkdir(parents=True)
            (root / "Tools" / "regression" / "affected.py").write_bytes((REPO / "Tools" / "regression" / "affected.py").read_bytes())
            (root / "x.lua").write_text("1\n", encoding="utf-8")
            (root / "y.lua").write_text("1\n", encoding="utf-8")
            for name in ("test-1.lua", "test-2.lua", "test-3.lua", "test-4.lua"):
                (root / "Tools" / "regression" / name).write_text("-- " + name + "\n", encoding="utf-8")
            subprocess.run(["git", "init", "-q"], cwd=root, env=env, check=True)
            subprocess.run(["git", "add", "-A"], cwd=root, env=env, check=True)
            subprocess.run(["git", "commit", "-q", "-m", "base"], cwd=root, env=env, check=True)
            holds, both, sha2, sha3, sha4 = subprocess.run(
                ["python3", "-c", "import sys; sys.path.insert(0, 'Tools/regression'); import affected; "
                 "print(affected.seen({'files': ['x.lua']}), affected.seen({'files': ['x.lua', 'y.lua']}), "
                 "*(affected.fingerprint('Tools/regression/test-' + n + '.lua') for n in '234'))"],
                cwd=root, capture_output=True, text=True, check=True).stdout.split()

            def record(seen, made_from, note, files=("x.lua",)):
                return {"files": list(files), "idle": [], "listings": [], "names": [], "sha": made_from, "seen": seen, "note": note}
            test = "Tools/regression/test-{0}.lua".format
            fresh = {test(3): record(both, sha3, "traced", ("x.lua", "y.lua"))}
            # No slice ran test-1, test-2 or test-4, so their restored copies stand only where they hold: test-1's was made
            # from an older test file and test-2's read hash is another commit's. Slice 2 ran test-3, whose restored copy in
            # slice 1 holds but never listed y.lua.
            restored = {test(1): record(holds, "an older test-1.lua", "restored"), test(2): record("made on another commit", sha2, "stale"),
                        test(3): record(holds, sha3, "restored"), test(4): record(holds, sha4, "restored")}
            slices = {"lua-deps-1": {"lua-deps.json": {"version": 4, "tests": restored},
                                     "lua-deps-traced.json": {"version": 4, "shard": [1, 2], "ran": [], "tests": {}}},
                      "lua-deps-2": {"lua-deps.json": {"version": 4, "tests": dict(restored, **fresh)},
                                     "lua-deps-traced.json": {"version": 4, "shard": [2, 2], "ran": [test(3)], "tests": fresh}}}
            shards, partial = root / "shards", root / "partial"
            for name, files in slices.items():
                for folder in (shards, partial):
                    (folder / name).mkdir(parents=True)
                    for file, data in files.items():
                        (folder / name / file).write_text(json.dumps(data), encoding="utf-8")
            (partial / "lua-deps-1" / "lua-deps-traced.json").unlink()
            for folder, saved in ((shards, {"test-3.lua": "traced", "test-4.lua": "restored"}), (partial, None), (root / "none", None)):
                with self.subTest(folder=folder.name):
                    out, records = root / ("out-" + folder.name), root / ("records-" + folder.name + ".json")
                    done = subprocess.run(["bash", "-e", "-c", script], cwd=root, capture_output=True, text=True,
                                          env=dict(env, SHARDS=str(folder), RECORDS=str(records), GITHUB_OUTPUT=str(out)))
                    if saved is None:
                        self.assertNotEqual(done.returncode, 0, "a slice with no file of the tests it ran fails the save")
                        self.assertFalse(out.exists() or records.exists(), "and nothing is saved")
                        continue
                    self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
                    self.assertEqual(out.read_text(encoding="utf-8"), "saved=true\n")
                    tests = json.loads(records.read_text(encoding="utf-8"))["tests"]
                    self.assertEqual({Path(test).name: record["note"] for test, record in tests.items()}, saved,
                                     "the copy made from an older test file and the record made on another commit are dropped, "
                                     "a test a slice ran keeps the record it traced over a restored copy that also holds, "
                                     "and a test no slice ran keeps its restored copy that holds")
            # Review finding: a rerun slice whose upload finds no file leaves the earlier attempt's artifact, which still
            # says which tests that attempt ran. Slice 1 is rerun over shards' artifacts and this time ran and traced
            # test-4; slice 2 is not rerun, and only its artifact carries test-3's trace.
            rerun = {test(4): record(holds, sha4, "traced in the rerun")}
            rerun_files = {"lua-deps.json": {"version": 4, "tests": dict(restored, **rerun)},
                           "lua-deps-traced.json": {"version": 4, "shard": [1, 2], "ran": [test(4)], "tests": rerun}}
            for left, saves in ((("lua-deps.json", "lua-deps-traced.json"), True), (("lua-deps.json",), False), ((), False)):
                with self.subTest(rerun=" ".join(left) or "neither file"):
                    home, folder = Path(tempfile.mkdtemp(dir=root)), Path(tempfile.mkdtemp(dir=root))
                    for name in slices:
                        (folder / name).mkdir()
                        for file in slices[name]:
                            (folder / name / file).write_bytes((shards / name / file).read_bytes())
                    for file in left:
                        (home / file).write_text(json.dumps(rerun_files[file]), encoding="utf-8")
                    done = subprocess.run(["bash", "-e", "-c", mark_script], cwd=root, capture_output=True, text=True,
                                          env=dict(env, KSTYLEUI_DEPS_TRACED=str(home / "lua-deps-traced.json")))
                    self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
                    self.assertEqual("::warning::" in done.stdout, not saves, "a slice with no traced file says so")
                    found = [file for file in uploaded if (home / file).is_file()]
                    # actions/upload-artifact deletes the earlier artifact of the same name only once it has found a file.
                    for file in os.listdir(folder / "lua-deps-1") if found else ():
                        os.remove(folder / "lua-deps-1" / file)
                    for file in found:
                        (folder / "lua-deps-1" / file).write_bytes((home / file).read_bytes())
                    out, records = folder / "out", folder / "records.json"
                    done = subprocess.run(["bash", "-e", "-c", script], cwd=root, capture_output=True, text=True,
                                          env=dict(env, SHARDS=str(folder), RECORDS=str(records), GITHUB_OUTPUT=str(out)))
                    self.assertEqual(done.returncode == 0, saves, done.stdout + done.stderr)
                    self.assertEqual(out.exists(), saves, "a rerun slice with no traced file marks nothing saved")
                    self.assertEqual(records.exists(), saves, "and writes no records")
                    if saves:
                        self.assertEqual(out.read_text(encoding="utf-8"), "saved=true\n")
                        tests = json.loads(records.read_text(encoding="utf-8"))["tests"]
                        self.assertEqual({Path(test).name: record["note"] for test, record in tests.items()},
                                         {"test-3.lua": "traced", "test-4.lua": "traced in the rerun"},
                                         "the save reads the rerun slice's new upload and the slice that was not rerun")

    def test_a_pull_request_restores_the_records_saved_for_its_merge_base_first(self):
        # Review finding: the newest records may belong to a commit after the base, which leaves out every test it reaches.
        job = jobs_of((WORKFLOWS / "checks.yml").read_text(encoding="utf-8"))["lua"]
        self.assertIn("          key: lua-deps-${{ steps.base.outputs.commit }}-\n          restore-keys: |\n"
                      "            lua-deps-${{ steps.base.outputs.commit }}-\n            lua-deps-\n", job)
        step = job[job.index("      - name: Find the commit this change starts from\n"):]
        self.assertLess(step.index("        id: base\n"), step.index("      - uses: actions/cache/restore@"))
        script = step.split("        run: ", 1)[1].split("\n", 1)[0]
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.com", GIT_COMMITTER_NAME="t",
                       GIT_COMMITTER_EMAIL="t@example.com", GIT_CONFIG_GLOBAL=os.devnull)
            subprocess.run(["git", "init", "-q"], cwd=root, env=env, check=True)
            for message in ("base", "change"):
                subprocess.run(["git", "commit", "-q", "--allow-empty", "-m", message], cwd=root, env=env, check=True)
            base = subprocess.run(["git", "rev-parse", "HEAD^1"], cwd=root, capture_output=True, text=True, check=True).stdout.strip()
            for given, commit in (("HEAD^1", base), ("no-such-commit", "")):
                with self.subTest(base=given):
                    out = root / ("out-" + given.replace("^", "-"))
                    done = subprocess.run(["bash", "-e", "-o", "pipefail", "-c", script], cwd=root, capture_output=True, text=True,
                                          env=dict(env, BASE=given, GITHUB_OUTPUT=str(out)))
                    self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
                    self.assertEqual(out.read_text(encoding="utf-8"), "commit=" + commit + "\n",
                                     "an unknown base restores only the newest records")

    def test_the_lua_jobs_skip_only_when_nothing_reaches_a_lua_test(self):
        # Review finding: a scope that cannot be worked out must fail, never skip the tests.
        self.assertEqual(self.scope(0, "Core/A.lua"), (0, ["lua=true", "windows=false"]))
        self.assertEqual(self.scope(1, "docs/A.md"), (0, ["lua=false", "windows=false"]))
        self.assertEqual(self.scope(2, "docs/A.md"), (2, []))

    def test_windows_runs_the_two_gate_commands_when_the_gate_or_the_lua_runner_changes(self):
        # AGENTS.md: a change to scripts/gate.sh, run-all.sh or run_all.py includes their native Windows exit codes.
        for changed in ("scripts/gate.sh", "Tools/regression/run-all.sh", "Tools/regression/run_all.py"):
            with self.subTest(changed=changed):
                self.assertEqual(self.scope(0, changed), (0, ["lua=true", "windows=true"]))
        job = jobs_of((WORKFLOWS / "checks.yml").read_text(encoding="utf-8"))["windows"]
        self.assertIn("    needs: [scope]\n    if: needs.scope.outputs.windows == 'true'\n", job)
        self.assertIn("lint) set -- lint ;;", job)
        self.assertIn('*) set -- lua --affected "$BASE" --shard "${PART#lua }" ;;', job)
        self.assertIn('GATE_BASE="$BASE" bash scripts/gate.sh "$@" || code=$?', job)
        self.assertIn('echo "native Windows exit code of bash scripts/gate.sh $* (GATE_BASE=$BASE): $code"', job)

    def test_the_python_tests_have_the_image_libraries_they_need(self):
        # Review finding: without Pillow and NumPy the image, crest and Medallions tests skip and read as a pass.
        for name in ("checks.yml", "nightly.yml"):
            text = (WORKFLOWS / name).read_text(encoding="utf-8")
            self.assertIn("pip install pre-commit==4.7.0 Pillow==13.0.0 numpy==2.5.5", text, name)
            self.assertIn("-precommit470-pillow1300-numpy255-luacheck120-", text, name)
            self.assertIn("print(PIL.__version__, numpy.__version__)' | grep -x '13\\.0\\.0 2\\.5\\.5'", text, name)

    def test_the_nightly_run_checks_everything(self):
        text = (WORKFLOWS / "nightly.yml").read_text(encoding="utf-8")
        jobs = jobs_of(text)
        self.assertNotIn("--skip", text)
        self.assertIn("run: bash scripts/gate.sh lint\n", jobs["lint-python-package"])
        self.assertIn('      KSTYLEUI_RELEASE: "1"\n', jobs["lint-python-package"])
        self.assertIn("run: bash scripts/gate.sh python\n", jobs["lint-python-package"])
        self.assertIn('--shard "$SHARD/$SHARD_TOTAL" --affected 4b825dc642cb6eb9a060e54bf8d69288fbee4904\n', jobs["lua"])
        upload = jobs["lua"][jobs["lua"].index("      - uses: actions/upload-artifact@"):]
        self.assertIn("          overwrite: true\n", steps_after(upload, 0), "a rerun slice must replace its own upload")
        self.assertIn("key: lua-deps-${{ github.sha }}-${{ github.run_id }}\n", jobs["lua-deps"])

    def test_a_pull_request_runs_the_full_suite_only_when_it_gets_the_full_suite_label(self):
        # The captain's choice on this change's review: see the full nightly run pass before merging.
        jobs = jobs_of((WORKFLOWS / "nightly.yml").read_text(encoding="utf-8"))
        guard = "    if: github.event_name != 'pull_request' || github.event.label.name == 'full suite'\n"
        for job in ("lua", "lint-python-package"):
            self.assertTrue(jobs[job].startswith("\n" + guard), job)
        self.assertIn("    if: github.ref == 'refs/heads/staging' && inputs.commit == ''\n", jobs["lua-deps"],
                      "only a run of staging's own commit saves the record")

    def test_a_run_started_with_a_commit_tests_exactly_that_commit(self):
        # The release rule: before a tag, nightly passes on main's exact newest commit, which may not carry nightly.yml.
        jobs = jobs_of((WORKFLOWS / "nightly.yml").read_text(encoding="utf-8"))
        scripts = []
        for job in ("lua", "lint-python-package"):
            body = jobs[job]
            self.assertIn("          ref: ${{ inputs.commit }}\n", body, job)
            step = body[body.index("      - name: Check the commit under test\n"):]
            self.assertTrue(step.split("        run: |\n", 1)[0].endswith(
                "        if: inputs.commit != ''\n        env:\n          COMMIT: ${{ inputs.commit }}\n"), job)
            lines = step.split("        run: |\n", 1)[1].splitlines()
            block = []
            for line in lines:
                if line and not line.startswith("          "):
                    break
                block.append(line)
            scripts.append(textwrap.dedent("\n".join(block)))
            # Review finding: a later step that runs after a failure must still never run without a checkout or on a
            # refused commit. A step with no if: gets GitHub's implicit success(), which already stops it.
            for later in re.split(r"(?m)^      - ", step)[2:]:
                guard = re.search(r"(?m)^        if: (.*)$", later)
                if not guard:
                    continue
                for cancelled, checkout, commit, runs in (
                        (False, "success", "skipped", True),
                        (False, "success", "success", True),
                        (False, "success", "failure", False),
                        (False, "failure", "skipped", False),
                        (True, "success", "success", False)):
                    with self.subTest(job=job, step=later.splitlines()[0], checkout=checkout, commit=commit, cancelled=cancelled):
                        check_zip = "success" if runs else "skipped"
                        self.assertEqual(step_guard_runs(guard.group(1), cancelled, checkout, commit, check_zip), runs)
        package_steps = re.split(r"(?m)^      - ", jobs["lint-python-package"])
        uploads = [step for step in package_steps if step.startswith("name: Upload the checked zip\n")]
        self.assertEqual(len(uploads), 1)
        upload_guard = re.search(r"(?m)^        if: (.*)$", uploads[0])
        self.assertIsNotNone(upload_guard)
        for outcome, expected in (("success", True), ("failure", False), ("skipped", False)):
            with self.subTest(zip_check=outcome):
                self.assertEqual(step_guard_runs(upload_guard.group(1), False, "success", "success", outcome), expected)
        self.assertEqual(scripts[0], scripts[1], "both jobs check the commit the same way")
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@example.com", GIT_COMMITTER_NAME="t",
                       GIT_COMMITTER_EMAIL="t@example.com", GIT_CONFIG_GLOBAL=os.devnull)
            subprocess.run(["git", "init", "-q", "-b", "main"], cwd=root, env=env, check=True)
            for message in ("older", "newest"):
                subprocess.run(["git", "commit", "-q", "--allow-empty", "-m", message], cwd=root, env=env, check=True)
            head, older = (subprocess.run(["git", "rev-parse", ref], cwd=root, env=env, capture_output=True, text=True,
                                          check=True).stdout.strip() for ref in ("HEAD", "HEAD^"))
            cases = (
                (head, 0, "testing " + head),
                (head[:9], 1, "commit must be a full 40-character commit id, not '{0}'".format(head[:9])),
                ("main", 1, "commit must be a full 40-character commit id, not 'main'"),
                (head.upper(), 1, "commit must be a full 40-character commit id, not '{0}'".format(head.upper())),
                (older, 1, "checked out {0}, not {1}".format(head, older)),
            )
            for commit, code, said in cases:
                with self.subTest(commit=commit):
                    done = subprocess.run(["bash", "-e", "-c", scripts[0]], cwd=root, env=dict(env, COMMIT=commit),
                                          capture_output=True, text=True)
                    self.assertEqual(done.returncode, code, done.stdout + done.stderr)
                    self.assertEqual(done.stdout.strip(), said)

    def test_the_checks_job_passes_only_when_every_job_the_change_needs_passed(self):
        # The checks job is the one status a merge waits on: a failed, cancelled or wrongly skipped job must turn it red.
        job = jobs_of((WORKFLOWS / "checks.yml").read_text(encoding="utf-8"))["checks"]
        self.assertIn("    if: ${{ always() }}\n    needs: [scope, lua, lint-python-package, windows]\n", job)
        script = textwrap.dedent(job.split("        run: |\n", 1)[1])
        cases = (
            (("success", "success", "success", "skipped", "true", "false"), 0),
            (("success", "success", "skipped", "skipped", "false", "false"), 0),
            (("success", "success", "success", "success", "true", "true"), 0),
            (("success", "success", "skipped", "skipped", "true", "false"), 1),
            (("success", "success", "success", "skipped", "true", "true"), 1),
            (("success", "failure", "success", "skipped", "true", "false"), 1),
            (("success", "success", "cancelled", "skipped", "true", "false"), 1),
            (("success", "success", "success", "failure", "true", "true"), 1),
            (("failure", "success", "skipped", "skipped", "", ""), 1),
        )
        for values, code in cases:
            with self.subTest(values=values):
                env = dict(os.environ, **dict(zip(("SCOPE", "LINT", "LUA", "WINDOWS", "WANT_LUA", "WANT_WINDOWS"), values)))
                done = subprocess.run(["bash", "-e", "-c", script], env=env, capture_output=True, text=True)
                self.assertEqual(done.returncode, code, done.stdout + done.stderr)

    def test_the_runner_tools_are_checked_by_version(self):
        release = jobs_of((WORKFLOWS / "release.yml").read_text(encoding="utf-8"))
        self.assertIn("lua5.1 -v 2>&1 | grep '^Lua 5\\.1\\.5 '", release["check"])
        for job in ("check", "release"):
            self.assertIn("| grep '^Pillow 13\\.0\\.0$'", release[job], job)

    def test_every_ubuntu_package_install_writes_back_an_emptied_apt_source_first(self):
        # DC-20261210-8: on some AWS runners ubuntu.sources is empty, so a bare apt-get install finds no package.
        for path in workflows():
            text = path.read_text(encoding="utf-8")
            self.assertNotIn("apt-get", text, f"{path.name}: install Ubuntu packages through Tools/hooks/apt-install.sh")
        installs = {name: re.findall(r"(?m)^ +bash (\S*)Tools/hooks/apt-install\.sh .*\blua5\.1\b",
                                     (WORKFLOWS / name).read_text(encoding="utf-8"))
                    for name in ("checks.yml", "nightly.yml", "release.yml")}
        self.assertEqual(installs, {"checks.yml": ["", ""], "nightly.yml": [".workflow-commit/", ".workflow-commit/"],
                                    "release.yml": [""]})

    def test_nightly_sets_up_the_runner_from_its_own_commit(self):
        # The release rule: before a tag, nightly tests main's exact newest commit, which may predate Tools/hooks/apt-install.sh.
        for name, job in jobs_of((WORKFLOWS / "nightly.yml").read_text(encoding="utf-8")).items():
            if "apt-install.sh" not in job:
                continue
            with self.subTest(job=name):
                checkout = job.index("      - name: Take apt-install.sh from this workflow's commit")
                step = steps_after(job, checkout)
                self.assertIn("        uses: actions/checkout@", step)
                self.assertNotIn("ref:", step, "the folder holds the commit that started the workflow")
                self.assertIn("          path: .workflow-commit\n          sparse-checkout: Tools/hooks/apt-install.sh\n", step)
                install = steps_after(job, job.index("      - name: Install", checkout))
                self.assertIn("bash .workflow-commit/Tools/hooks/apt-install.sh ", install)
                self.assertIn("\n          rm -rf .workflow-commit\n", install, "nothing after the install reads the folder")

    def test_pr_rules_never_cancels_a_run_on_the_same_commit(self):
        # DC-20261210-8: a cancelled duplicate run on one commit blocked pull requests whose checks passed.
        self.assertNotIn("concurrency", (WORKFLOWS / "pr-rules.yml").read_text(encoding="utf-8"))

    def test_every_job_has_a_bounded_timeout(self):
        for path in workflows():
            for name, job in jobs_of(path.read_text(encoding="utf-8")).items():
                timeout = int(re.search(r"timeout-minutes: (\d+)", job).group(1))
                self.assertTrue(0 < timeout <= 60, f"{path.name}: {name}")

    def test_pr_text_reaches_scripts_only_through_env(self):
        text_fields = re.compile(r"github\.(event\.pull_request\.(body|title|labels|head)|head_ref|base_ref)")
        for path in workflows():
            for line in path.read_text(encoding="utf-8").splitlines():
                if "${{" in line and text_fields.search(line):
                    self.assertRegex(line, r"^\s*([A-Z_]+|run-name|if): \"?\$\{\{", f"{path.name}: {line.strip()}")


if __name__ == "__main__":
    unittest.main()
