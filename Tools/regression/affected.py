"""Pick the regression tests a change can affect, from a record of what each test file really loads.

run_all.py --affected BASE uses this. trace.lua records every file a test opens and every folder and tracked-file
pattern it lists through fs.lua; this module turns those lines into a per-test record, keeps the records in the
working copy's own git folder, and chooses the tests whose record meets a file that changed against BASE.
`affected.py merge --out FILE CACHE... --traced TRACED...` joins the checks workflow's shard records into the ones that
hold at this commit.
Tools/regression/README.md describes the mode and its limits.
"""

import argparse
import fnmatch
import hashlib
import json
import os
import posixpath
import re
import subprocess
import sys
import tempfile
from pathlib import Path

VERSION = 4
SHARED_FRACTION = 0.5
SHARED_MINIMUM = 10
GUARDS = (
    "test-comments",
    "test-features",
    "test-fontstrings",
    "test-grades",
    "test-lua-source",
    "test-modules-load",
    "test-scaffold",
    "test-secrets",
    "test-shell-guard",
    "test-suite-load",
    "test-taint-scan",
    "test-tokens",
    "test-type-calls",
)
MODULE_LIST = re.compile(r"^(KstyleUI_\w+)/[^/]+\.(toc|xml)$")
SHARED_PATHS = (
    "Tools/regression/run-all.sh",
    "Tools/regression/run_all.py",
    "Tools/regression/affected.py",
    "Tools/regression/trace.lua",
    "Tools/regression/fs.lua",
    "Tools/regression/stubs/*",
    "Tools/regression/load_files.lua",
    "Tools/regression/toc_files.lua",
    ".luacheckrc",
)

def shared_path():
    base = os.environ.get("XDG_CACHE_HOME") or os.path.join(os.path.expanduser("~"), ".cache")
    return Path(base) / "kstyleui" / "regression-deps.json"


def cache_path(cwd=None):
    """Return KSTYLEUI_DEPS_CACHE, or a file in this working copy's own git folder, so another working copy on
    another branch never replaces these records."""
    explicit = os.environ.get("KSTYLEUI_DEPS_CACHE")
    if explicit:
        return Path(explicit)
    try:
        return Path(git("rev-parse", "--absolute-git-dir", cwd=cwd).strip()) / "kstyleui-regression-deps.json"
    except (OSError, RuntimeError):
        return shared_path()


def seen(record, root=".", memo=None, base=None, changes=None):
    """Return one hash of what a record's test read, as it is under root now: the bytes of each file, whether
    each listed folder exists and the names its glob matches with which of them are folders (fs.list's dirs
    option tells them apart), and the paths git tracks for each pattern. A folder that is there and cannot be
    read raises OSError: only a folder that is not there counts as missing.

    With base, a commit, and changes, changed_files' {path: status} against it, a file in changes counts as base
    holds it instead: no file when it was added. Listings, tracked names and a module's TOC or XML (MODULE_LIST)
    still count as they are now: select's module rule leaves out a test that read a changed TOC or XML but loads
    none of that module's Lua files, which is safe only while the module lists nothing outside its folder, and no
    check holds its XML to that."""
    memo = {} if memo is None else memo
    changes = {path: status for path, status in (changes or {}).items() if not MODULE_LIST.match(path)} if base else {}

    def answer(kind, value):
        if (kind, value) not in memo:
            if kind == "f" and value in changes:
                found = "" if changes[value] == "A" else blob_fingerprint(base, value, root)
            elif kind == "f":
                found = fingerprint(os.path.join(root, value))
            elif kind == "n":
                folder, _, glob = value.rpartition("/")
                try:
                    found = repr(("listed", sorted((entry.name, entry.is_dir()) for entry in os.scandir(os.path.join(root, folder))
                                                   if fnmatch.fnmatchcase(entry.name, glob))))
                except (FileNotFoundError, NotADirectoryError):
                    found = repr(("missing",))
            else:
                found = git("ls-files", "-z", "--", value, cwd=root)
            memo[kind, value] = found
        return memo[kind, value]

    digest = hashlib.sha1()
    for kind, key in (("f", "files"), ("n", "listings"), ("t", "names")):
        for value in sorted(record.get(key, [])):
            digest.update("{0} {1}\0{2}\n".format(kind, value, answer(kind, value)).encode("utf-8"))
    return digest.hexdigest()


class Records(dict):
    """{test path: record}. When load_records weighed saved records, checked counts them and stale names the
    tests whose record it left out because something the record read has changed since it was made."""

    checked = None
    stale = frozenset()


def holds(record, root, memo, base=None, changes=None):
    """True when what a record's test read is unchanged under root (see seen); a folder it cannot read holds nothing."""
    try:
        return record.get("seen") == seen(record, root, memo, base, changes)
    except (OSError, RuntimeError):
        return False


def load_records(cwd=None, base=None, changes=None):
    """Return this working copy's records. A working copy with none yet starts from the shared copy's records
    whose files, listings and tracked names are what this working copy holds: a record made on a tree where one
    of them differed may name the wrong files, so its test has no record and runs. KSTYLEUI_DEPS_VERIFY=1 holds the
    records in KSTYLEUI_DEPS_CACHE to the same rule: the checks workflow restores them from a run on another
    commit, where a shared helper may have loaded other files.

    With base and changes from changed_files, those records are weighed as base holds the changed files, so a
    change's own edits keep the records of the tests they reach. select runs every test whose record names a
    changed file other than a module's TOC or XML, and seen weighs those as they are here, so a record that read
    one is left out and its test runs: a test select leaves out read only files that are the same here as at base."""
    records = load_cache(cache_path(cwd))
    verify = os.environ.get("KSTYLEUI_DEPS_VERIFY") == "1"
    if not verify and (records or os.environ.get("KSTYLEUI_DEPS_CACHE")):
        return Records(records)
    memo, source, kept = {}, records if verify else load_cache(shared_path()), Records()
    for test, record in source.items():
        if holds(record, cwd or ".", memo, base, changes):
            kept[test] = record
    kept.checked, kept.stale = len(source), frozenset(source) - frozenset(kept)
    return kept


def save_records(records, cwd=None):
    """Merge records into this working copy's file and into the shared copy the next new working copy starts from.
    The seed is weighed against this working copy as it is, not a base: the file it starts is trusted unweighed."""
    own = cache_path(cwd)
    save_cache(own, records, None if own.exists() else load_records(cwd))
    if not os.environ.get("KSTYLEUI_DEPS_CACHE") and own != shared_path():
        save_cache(shared_path(), records)


def save_traced(ran, records, shard=None):
    """Write to KSTYLEUI_DEPS_TRACED, when set, which slice of how many this run was (shard, default (1, 1)), every
    test it ran, and the records it traced: merge's evidence of which tests a slice ran. A test that passed with no
    readable trace is in ran with no record, so its restored copy is not taken for it."""
    path = os.environ.get("KSTYLEUI_DEPS_TRACED")
    if path:
        index, count = shard or (1, 1)
        write_json(path, {"version": VERSION, "shard": [index, count], "ran": sorted(ran), "tests": records})


class MissingSlices(Exception):
    """merge's traced files do not show which tests every slice ran."""


def load_traced(paths):
    """Return (ran, traced) from save_traced's files at paths: every test the slices ran and each slice's records.
    Raises MissingSlices unless the files are slices 1 to N of one N, each once: a slice with no readable file
    could have run any test, so no restored record could be known to belong to a test that did not run."""
    slices = {}
    for path in paths:
        try:
            data = json.loads(Path(path).read_text(encoding="utf-8"))
            index, count = data["shard"]
            ran, tests = set(data["ran"]), data["tests"]
            if data["version"] != VERSION or not isinstance(tests, dict) or not 1 <= index <= count:
                raise ValueError("an older or damaged file")
        except (OSError, ValueError, KeyError, TypeError) as error:
            raise MissingSlices("{0} does not say which tests its slice ran ({1})".format(path, error))
        if (index, count) in slices:
            raise MissingSlices("two files say they are slice {0}/{1}".format(index, count))
        slices[(index, count)] = (ran | set(tests), tests)
    counts = {count for _, count in slices}
    if len(counts) != 1 or len(slices) != min(counts):
        raise MissingSlices("the traced files are slices {0}, not every slice of one run".format(
            ", ".join("{0}/{1}".format(*shard) for shard in sorted(slices)) or "none"))
    return set().union(*(ran for ran, _ in slices.values())), [tests for _, tests in slices.values()]


def merge(paths, out, root=".", traced=None):
    """Write to out, for each test, the first record that holds under root and was made from the test file as root
    holds it, and return (kept, dropped): {test: record} and the tests left with none. With traced (load_traced's
    files), a test a slice ran takes its record only from the records that slice traced, and any other test the
    first such record in the cache files at paths. Nothing is written when nothing holds or traced misses a slice.
    A record's seen rarely covers its own test file, so without the sha check a restored copy made from an older
    version of the test would be kept, and a deleted test would keep a record. seen covers only what its own record
    names, so a restored copy can hold while missing a file a new trace read: for a test that ran, only its trace counts."""
    ran, fresh = load_traced(traced) if traced is not None else (set(), [])
    memo, kept, tried = {}, {}, set()
    for group, skip in ((fresh, set()), ([load_cache(path) for path in paths], ran)):
        for tests in group:
            for test, record in tests.items():
                key = (test, record.get("seen"), record.get("sha"))
                if test in kept or test in skip or key in tried:
                    continue
                tried.add(key)
                if record.get("sha") and record["sha"] == fingerprint(os.path.join(root, test)) and holds(record, root, memo):
                    kept[test] = record
    if kept:
        write_cache(out, kept)
    return kept, ({key[0] for key in tried} | ran) - set(kept)


def load_cache(path):
    """Return {test path: record}; an unreadable or older cache is empty."""
    try:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    if not isinstance(data, dict) or data.get("version") != VERSION or not isinstance(data.get("tests"), dict):
        return {}
    return data["tests"]


def save_cache(path, records, start=None):
    """Merge records into the cache file, or into start when the file holds none. The write is atomic, so two
    runs at once never corrupt it."""
    tests = load_cache(path) or dict(start or {})
    tests.update(records)
    write_cache(path, tests)


def write_cache(path, tests):
    write_json(path, {"version": VERSION, "tests": tests})


def write_json(path, data):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    handle, temp = tempfile.mkstemp(dir=path.parent, prefix=path.name, suffix=".tmp")
    with os.fdopen(handle, "w", encoding="utf-8", newline="\n") as out:
        json.dump(data, out, indent=1, sort_keys=True)
        out.write("\n")
    os.replace(temp, path)


def normalize(path, root):
    """Return a path relative to the repository root, or None for a path outside it."""
    path = path.strip()
    if not path:
        return None
    if os.path.isabs(path):
        try:
            path = os.path.relpath(path, root)
        except ValueError:
            # Windows: relpath refuses a path on another drive, such as Lua installed on C: beside a project on D:.
            return None
    path = posixpath.normpath(path.replace(os.sep, "/"))
    if path == "." or path == ".." or path.startswith("../") or path.startswith(".git/"):
        return None
    return path


def fingerprint(path):
    """Return a hash of the test file's bytes, or "" when it cannot be read."""
    try:
        return hashlib.sha1(Path(path).read_bytes()).hexdigest()
    except OSError:
        return ""


def blob_fingerprint(commit, path, cwd=None):
    """Return fingerprint's answer for path as commit holds it, or "" when it holds no file there. The repository
    turns off line-ending conversion (.gitattributes), so a blob's bytes are the bytes a checkout writes."""
    result = subprocess.run(("git", "cat-file", "blob", commit + ":" + path), cwd=cwd, capture_output=True)
    return hashlib.sha1(result.stdout).hexdigest() if result.returncode == 0 else ""


def record_from_trace(text, root):
    """Turn trace.lua's lines into a record: {files, idle, listings, names}; run_all.py adds the test's fingerprint.

    listings holds "<folder>/<glob>" for each folder fs.list read ("<glob>" alone for the repository root), and
    names the patterns fs.tracked passed to git ls-files. idle holds the language files load_files.lua ran only
    where the game language is unset, where each returns on its first line; a change to one does not select the test.
    """
    files, idle, listings, names = set(), set(), set(), set()
    for line in text.splitlines():
        kind, _, value = line.partition(" ")
        if kind == "f":
            path = normalize(value, root)
            if path:
                files.add(path)
        elif kind == "s":
            path = normalize(value, root)
            if path:
                idle.add(path)
        elif kind == "n":
            folder, _, glob = value.rstrip("/").rpartition("/")
            if not any(c in glob for c in "*?["):
                folder, glob = value.rstrip("/"), "*"
            folder = "" if posixpath.normpath(folder or ".") == "." else normalize(folder, root)
            if folder is not None:
                listings.add(posixpath.join(folder, glob))
        elif kind == "t":
            names.add(posixpath.normpath(value))
    return {"files": sorted(files), "idle": sorted(idle - files), "listings": sorted(listings), "names": sorted(names)}


def prefixes(path):
    parts = path.split("/")
    return ["/".join(parts[: i + 1]) for i in range(len(parts))]


def pattern_hits(pattern, path):
    """True when a folder or glob covers the path or one of its folders."""
    pattern = pattern.rstrip("/")
    return any(fnmatch.fnmatchcase(prefix, pattern) for prefix in prefixes(path))


def git(*args, cwd=None):
    result = subprocess.run(("git",) + args, cwd=cwd, capture_output=True, text=True)
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or "git " + " ".join(args) + " failed")
    return result.stdout


def changed_files(base, cwd=None):
    """Return (merge_base, {path: status}) for the working tree against the merge base with base.

    A status is "A", "M" or "D". Staged, unstaged and untracked files count; a rename is a delete and an add.
    """
    merge_base = git("merge-base", base, "HEAD", cwd=cwd).strip()
    changes = {}
    fields = git("diff", "--name-status", "--no-renames", "-z", merge_base, cwd=cwd).split("\0")
    for i in range(0, len(fields) - 1, 2):
        changes[fields[i + 1]] = fields[i][0]
    for path in git("ls-files", "--others", "--exclude-standard", "-z", cwd=cwd).split("\0"):
        if path:
            changes[path] = "A"
    return merge_base, changes


def files_in(folder):
    try:
        return git("ls-files", "--cached", "--others", "--exclude-standard", "-z", "--", folder).split("\0")[:-1]
    except RuntimeError:
        return []


def changed_folders(changes):
    """Return the folders that appeared, every file in them being added, or that are gone from disk."""
    folders, kept = set(), set()
    for path, status in sorted(changes.items()):
        if status not in ("A", "D"):
            continue
        parents = prefixes(path)[:-1]
        for i, folder in enumerate(parents):
            if folder in kept:
                continue
            if folder in folders or (not os.path.isdir(folder) if status == "D" else all(changes.get(p) == "A" for p in files_in(folder))):
                folders.update(parents[i:])
                break
            kept.add(folder)
    return folders


def listing_hit(listing, path, folders):
    """True when adding or deleting path adds or removes a name in a "<folder>/<glob>" listing: the path itself, or
    its folder in the listing when that folder is one of changed_folders."""
    folder, _, glob = listing.rpartition("/")
    if folder and not path.startswith(folder + "/"):
        return False
    entry, _, deeper = path[len(folder) + 1 if folder else 0:].partition("/")
    return fnmatch.fnmatchcase(entry, glob) and (not deeper or posixpath.join(folder, entry) in folders)


def hit(test, record, changes, folders):
    """Return the reason a record meets a change, or None."""
    own = test.replace(os.sep, "/")
    if own in changes:
        return own + " itself changed"
    for path in record["files"]:
        if path in changes:
            return path + " changed"
    for path in record.get("idle", []):
        if changes.get(path) in ("A", "D"):
            return path + (" was added" if changes[path] == "A" else " was deleted")
    for path, status in sorted(changes.items()):
        if status in ("A", "D") and (
            any(pattern_hits(pattern, path) for pattern in record["names"])
            or any(listing_hit(listing, path, folders) for listing in record["listings"])
        ):
            return path + (" was added" if status == "A" else " was deleted")
    return None


def everything(tests, why):
    return {test: "run everything" for test in tests}, [why]


def select(tests, changes, cache, guards=GUARDS):
    """Return (chosen, notes): {test: reason} for the tests to run and a list of lines that explain the choice.

    Every test runs when a shared file changed, when a changed file is loaded by half the tests or more,
    and when nothing is known about it. The source guards always run. A module's TOC or XML only lists
    that module's files, so it selects the tests that load the module's Lua files, not every test that
    walks the TOCs. When cache is load_records' weighed Records, the first note says how many it kept.
    """
    chosen, notes = choose(tests, changes, cache, guards)
    checked = getattr(cache, "checked", None)
    if checked == 0:
        notes.insert(0, "no saved records of what the tests load to start from")
    elif checked is not None:
        notes.insert(0, "kept {0} of {1} saved records; the other {2} read something that has changed since they were made".format(
            checked - len(cache.stale), checked, len(cache.stale)))
    return chosen, notes


def choose(tests, changes, cache, guards):
    stale = getattr(cache, "stale", frozenset())
    for path in sorted(changes):
        if any(fnmatch.fnmatchcase(path, pattern) for pattern in SHARED_PATHS):
            return everything(tests, path + " is shared by the whole suite, so every test file runs")
    if any(fnmatch.fnmatchcase(path, "Tools/regression/*_env.lua") for path in changes):
        for test in tests:
            if test not in cache or cache[test].get("sha") != fingerprint(test):
                return everything(tests, "missing or stale dependency record for " + test + "; every test file runs")
    known = [test for test in tests if test in cache]
    lists, generic = {}, {}
    for path, status in changes.items():
        match = MODULE_LIST.match(path)
        if match and any(cache[test]["files"] and any(p.startswith(match.group(1) + "/") for p in cache[test]["files"]) for test in known):
            lists[path] = match.group(1)
        else:
            generic[path] = status
    for path in sorted(generic):
        loaders = [test for test in known if path in cache[test]["files"]]
        if len(loaders) >= max(SHARED_MINIMUM, SHARED_FRACTION * len(tests)):
            return everything(tests, "{0} is loaded by {1} of {2} test files, so every test file runs".format(path, len(loaders), len(tests)))
    chosen, notes, folders = {}, [], changed_folders(generic)
    for test in tests:
        record = cache.get(test)
        stem = Path(test).stem
        if record is None:
            chosen[test] = ("its saved record is out of date: something it read has changed since" if test in stale
                            else "no record of what it loads yet")
            continue
        if record.get("sha") != fingerprint(test):
            chosen[test] = "the record was made from another version of this test file"
            continue
        reason = hit(test, record, generic, folders)
        for path, folder in sorted(lists.items()):
            if reason is None and any(p.startswith(folder + "/") and p.endswith(".lua") for p in record["files"]):
                reason = "{0} changed and lists the files {1} loads".format(path, folder)
        if reason is None and stem in guards:
            reason = "source guard, always runs"
        if reason:
            chosen[test] = reason
    loaded = set()
    for test in known:
        loaded.update(cache[test]["files"] + cache[test].get("idle", []))
    patterns = [pattern for test in known for pattern in cache[test]["names"] + cache[test]["listings"]]
    unread = sorted(path for path in generic if path not in loaded and not any(pattern_hits(pattern, path) for pattern in patterns))
    if unread:
        shown = ", ".join(unread[:8]) + (" and {0} more".format(len(unread) - 8) if len(unread) > 8 else "")
        notes.append("no test file loads " + shown)
    return chosen, notes


def main(argv=None):
    parser = argparse.ArgumentParser(description="Work with the records of what each Lua test loads.")
    commands = parser.add_subparsers(dest="command", required=True)
    joined = commands.add_parser("merge", help="write the records in CACHE files that hold in this working copy to OUT")
    joined.add_argument("--out", required=True, help="the cache file to write; left alone when no record holds")
    joined.add_argument("caches", nargs="*", metavar="CACHE")
    joined.add_argument("--traced", nargs="+", required=True, metavar="TRACED",
                        help="every slice's file of the tests it ran and the records it traced (KSTYLEUI_DEPS_TRACED)")
    args = parser.parse_args(argv)
    try:
        kept, dropped = merge(args.caches, args.out, traced=args.traced)
    except MissingSlices as error:
        print("records: {0}; wrote nothing".format(error))
        return 1
    fresh = load_traced(args.traced)[0] & set(kept)
    wrote = "wrote {0}, sha256 {1}".format(args.out, hashlib.sha256(Path(args.out).read_bytes()).hexdigest()) if kept else "wrote nothing"
    print("records: kept {0} that hold at this commit, {1} of them traced in this run, from {2} files and dropped {3}; {4}".format(
        len(kept), len(fresh), sum(1 for path in args.caches + args.traced if Path(path).is_file()), len(dropped), wrote))
    return 0


if __name__ == "__main__":
    sys.exit(main())
