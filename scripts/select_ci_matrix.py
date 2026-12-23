#!/usr/bin/env python3
"""Incremental per-package CI matrix selector for EGC-containers.

Selects only the individual container package(s) from scripts/containers.json
that were added or updated in a push or pull request, avoiding full-catalog
rebuilds when unrelated files (CI workflow, READMEs, Makefile, examples, or
other container recipes) are modified.
"""

import argparse
import json
import os
import subprocess
import sys

CATALOG_PATH = "scripts/containers.json"
CATALOG_BUILD_KEYS = ("def_file", "sif", "oras_repo", "oras_tag", "test_script")


def run_git(args: list[str]) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["git", *args], text=True, capture_output=True)


def load_catalog(head_sha: str) -> list[dict]:
    if head_sha == "HEAD":
        with open(CATALOG_PATH, "r", encoding="utf-8") as fh:
            return json.load(fh)
    proc = run_git(["show", f"{head_sha}:{CATALOG_PATH}"])
    if proc.returncode != 0:
        raise SystemExit(
            f"ERROR: Could not read {head_sha}:{CATALOG_PATH}: {proc.stderr.strip()}"
        )
    return json.loads(proc.stdout)


def read_repo_file(path: str, head_sha: str) -> str:
    if head_sha == "HEAD":
        if not os.path.isfile(path):
            return ""
        with open(path, "r", encoding="utf-8") as fh:
            return fh.read()
    proc = run_git(["show", f"{head_sha}:{path}"])
    return proc.stdout if proc.returncode == 0 else ""


def resolve_base_sha(
    event: str, pr_base_sha: str, push_before_sha: str, head_sha: str
) -> str:
    if event == "pull_request" and pr_base_sha:
        mb = run_git(["merge-base", pr_base_sha, head_sha])
        if mb.returncode == 0 and mb.stdout.strip():
            return mb.stdout.strip()
    elif event == "push" and push_before_sha and set(push_before_sha) != {"0"}:
        anc = run_git(["merge-base", "--is-ancestor", push_before_sha, head_sha])
        if anc.returncode == 0:
            return push_before_sha

    parent = run_git(["rev-parse", "--verify", f"{head_sha}~1"])
    if parent.returncode == 0 and parent.stdout.strip():
        return parent.stdout.strip()
    return ""


def get_changed_files(base_sha: str, head_sha: str) -> list[str]:
    if base_sha:
        proc = run_git(["diff", "--name-only", f"{base_sha}..{head_sha}"])
    else:
        proc = run_git(
            ["diff-tree", "--no-commit-id", "--name-only", "-r", "--root", head_sha]
        )
    if proc.returncode != 0:
        raise SystemExit(f"ERROR: git diff failed: {proc.stderr.strip()}")
    return [line.strip() for line in proc.stdout.splitlines() if line.strip()]


def find_changed_catalog_targets(
    catalog: list[dict], base_sha: str, changed_set: set[str]
) -> set[str]:
    if CATALOG_PATH not in changed_set:
        return set()
    if not base_sha:
        return {entry["target"] for entry in catalog}

    old_proc = run_git(["show", f"{base_sha}:{CATALOG_PATH}"])
    if old_proc.returncode != 0:
        # Catalog did not exist in base_sha: all current entries are newly added.
        return {entry["target"] for entry in catalog}

    try:
        old_catalog = json.loads(old_proc.stdout)
    except Exception as exc:
        raise SystemExit(
            f"ERROR: Failed to parse {base_sha}:{CATALOG_PATH}: {exc}"
        )

    old_by_target = {
        entry["target"]: entry
        for entry in old_catalog
        if isinstance(entry, dict) and "target" in entry
    }
    changed_targets: set[str] = set()
    for item in catalog:
        target = item["target"]
        old_item = old_by_target.get(target)
        if old_item is None or any(
            item.get(k) != old_item.get(k) for k in CATALOG_BUILD_KEYS
        ):
            changed_targets.add(target)
    return changed_targets


def select_dispatch_targets(catalog: list[dict], dispatch_target: str) -> list[dict]:
    raw = dispatch_target.strip()
    if not raw:
        raise SystemExit(
            "ERROR: DISPATCH_TARGET is empty; specify one or more target names or 'all'."
        )
    if raw == "all":
        return list(catalog)

    requested = [t.strip() for t in raw.split(",") if t.strip()]
    known = {entry["target"] for entry in catalog}
    unknown = [t for t in requested if t not in known]
    if unknown:
        raise SystemExit(
            f"ERROR: Unknown dispatch target(s): {unknown}. Valid targets: {sorted(known)}"
        )
    requested_set = set(requested)
    return [entry for entry in catalog if entry["target"] in requested_set]


def select_incremental_targets(
    catalog: list[dict],
    event: str,
    changed: list[str],
    base_sha: str,
    head_sha: str,
) -> list[dict]:
    changed_set = set(changed)
    changed_catalog_targets = find_changed_catalog_targets(
        catalog, base_sha, changed_set
    )
    changed_data_basenames = (
        [os.path.basename(p) for p in changed if p.startswith("tests/data/")]
        if event == "pull_request"
        else []
    )

    selected: list[dict] = []
    for item in catalog:
        target = item["target"]
        prefix = item["dir"] + "/"

        if (
            target in changed_catalog_targets
            or item["def_file"] in changed_set
            or item["test_script"] in changed_set
            or any(
                p.startswith(prefix)
                and not p.endswith(".def")
                and not p.endswith("/README.md")
                for p in changed_set
            )
        ):
            selected.append(item)
            continue

        if changed_data_basenames:
            script_text = read_repo_file(item["test_script"], head_sha)
            if any(name in script_text for name in changed_data_basenames):
                selected.append(item)

    return selected


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Compute incremental per-package CI matrix from scripts/containers.json."
    )
    parser.add_argument(
        "--event",
        default=os.environ.get("EVENT_NAME", "push"),
        help="GitHub Actions event name (push, pull_request, workflow_dispatch)",
    )
    parser.add_argument(
        "--dispatch-target",
        default=os.environ.get("DISPATCH_TARGET", ""),
        help="Target(s) for workflow_dispatch ('all' or comma-separated target names)",
    )
    parser.add_argument(
        "--pr-base-sha",
        default=os.environ.get("PR_BASE_SHA", ""),
        help="Base commit SHA for pull_request events",
    )
    parser.add_argument(
        "--push-before-sha",
        default=os.environ.get("PUSH_BEFORE_SHA", ""),
        help="Before commit SHA for push events",
    )
    parser.add_argument(
        "--head-sha",
        default="HEAD",
        help="Head commit ref (defaults to HEAD)",
    )
    args = parser.parse_args()

    catalog = load_catalog(args.head_sha)

    if args.event == "workflow_dispatch":
        selected = select_dispatch_targets(catalog, args.dispatch_target)
        print(f"Event: workflow_dispatch (target='{args.dispatch_target}')")
    else:
        base_sha = resolve_base_sha(
            args.event, args.pr_base_sha, args.push_before_sha, args.head_sha
        )
        changed = get_changed_files(base_sha, args.head_sha)
        diff_label = f"{base_sha[:7]}..{args.head_sha}" if base_sha else args.head_sha
        print(f"Event: {args.event} ({diff_label}, {len(changed)} changed file(s))")
        selected = select_incremental_targets(
            catalog, args.event, changed, base_sha, args.head_sha
        )

    matrix_json = json.dumps({"include": selected}, separators=(",", ":"))
    has_targets = "true" if selected else "false"
    print(f"Selected {len(selected)} target(s): {[c['target'] for c in selected]}")

    github_output = os.environ.get("GITHUB_OUTPUT")
    if github_output:
        with open(github_output, "a", encoding="utf-8") as out:
            out.write(f"matrix={matrix_json}\n")
            out.write(f"has_targets={has_targets}\n")

    return 0


if __name__ == "__main__":
    sys.exit(main())
