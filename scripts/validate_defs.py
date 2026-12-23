#!/usr/bin/env python3
"""Static validator for EGC-containers Apptainer/Singularity definitions, catalog, READMEs, and Slurm templates."""

import glob
import json
import os
import re
import subprocess
import sys

REQUIRED_SECTIONS = ["%labels", "%help", "%environment", "%post", "%runscript", "%test"]
REQUIRED_LABELS = [
    "Author",
    "Version",
    "Software",
    "Description",
    "org.opencontainers.image.vendor",
    "org.opencontainers.image.licenses",
    "org.opencontainers.image.source",
]
SHELL_SECTIONS = ["%environment", "%post", "%runscript", "%test"]
LOWER_SNAKE_RE = re.compile(r"^[a-z0-9]+(?:_[a-z0-9]+)*$")

UNVERSIONED_RE = re.compile(
    r"\b(?:aligner_toolkit|bedtools|bowtie2|deeptools|diff_omics_r|fithichip|meme|meme_mpi|peak_calling_toolkit|qc_trim_toolkit|rnaseq_toolkit|scriptmanager_samtools|ucsc_kent_toolkit)\.(?:def|sif)\b"
)

STALE_PATTERNS = [
    (r"deepTools/", "legacy uppercase directory path deepTools/"),
    (r"deepTools_3\.5\.6\.sif", "mixed-case deepTools_3.5.6.sif"),
    (r"meme-suite_5\.5\.8(?:_MPI)?\.(?:def|sif)", "legacy meme-suite_5.5.8 filename"),
    (r"rna-seq_toolkit", "legacy hyphenated rna-seq_toolkit name"),
    (r"bedtools-genomecov", "non-existent bedtools-genomecov"),
    (r"-p 2 --oversubscribe", "unquoted -p 2 --oversubscribe"),
    (r"^(?:singularity|apptainer) exec (?:bowtie2|bowtie2-build|bedtools|deepTools)\s*$", "missing .sif in exec command"),
]

SECTION_HEADER_RE = re.compile(r"^(%[a-zA-Z0-9_-]+)(?:\s+.*)?$")
STAGE_HEADER_RE = re.compile(r"^(?:Bootstrap|From|Stage):\s+", re.I)


def parse_def_sections(text: str) -> dict[str, list[list[str]]]:
    """Parse single- or multi-stage Apptainer .def sections into {section: [block1_lines, ...]}."""
    sections: dict[str, list[list[str]]] = {}
    current: list[str] | None = None
    for line in text.splitlines():
        if STAGE_HEADER_RE.match(line):
            # A new Bootstrap:/From:/Stage: header terminates any active scriptlet
            current = None
            continue
        match = SECTION_HEADER_RE.match(line)
        if match:
            sec_name = match.group(1)
            block: list[str] = []
            sections.setdefault(sec_name, []).append(block)
            current = block
        elif current is not None:
            current.append(line)
    return sections


def validate_catalog(def_files: list[str], errors: list[str]) -> list[dict]:
    catalog_path = "scripts/containers.json"
    if not os.path.isfile(catalog_path):
        errors.append(f"Missing container catalog: {catalog_path}")
        return []

    try:
        with open(catalog_path, "r", encoding="utf-8") as fh:
            catalog = json.load(fh)
    except Exception as exc:
        errors.append(f"{catalog_path}: invalid JSON ({exc})")
        return []

    if not isinstance(catalog, list) or not catalog:
        errors.append(f"{catalog_path}: expected a non-empty JSON list")
        return []

    required_keys = {"target", "dir", "def_file", "sif", "oras_repo", "oras_tag", "test_script"}
    seen_targets: set[str] = set()
    seen_oras: set[str] = set()
    catalog_defs: set[str] = set()

    for idx, entry in enumerate(catalog):
        if not isinstance(entry, dict):
            errors.append(f"{catalog_path}[{idx}]: entry must be a JSON object")
            continue
        missing = required_keys - set(entry.keys())
        if missing:
            errors.append(f"{catalog_path}[{idx}]: missing keys {sorted(missing)}")
            continue

        target = entry["target"]
        if target in seen_targets:
            errors.append(f"{catalog_path}: duplicate target '{target}'")
        seen_targets.add(target)

        oras_id = f"{entry['oras_repo']}:{entry['oras_tag']}"
        if oras_id in seen_oras:
            errors.append(f"{catalog_path}: duplicate GHCR ORAS image '{oras_id}'")
        seen_oras.add(oras_id)

        def_file = entry["def_file"]
        catalog_defs.add(def_file)
        if not os.path.isfile(def_file):
            errors.append(f"{catalog_path}: def_file not found: {def_file}")

        expected_sif = os.path.basename(def_file)[:-4] + ".sif"
        if entry["sif"] != expected_sif:
            errors.append(f"{catalog_path}: target '{target}' sif '{entry['sif']}' != '{expected_sif}'")

        test_script = entry["test_script"]
        if not os.path.isfile(test_script):
            errors.append(f"{catalog_path}: test_script not found: {test_script}")
        elif not os.access(test_script, os.X_OK):
            errors.append(f"{catalog_path}: test_script is not executable: {test_script}")

    repo_defs = set(def_files)
    for extra in sorted(repo_defs - catalog_defs):
        errors.append(f"{catalog_path}: missing catalog entry for {extra}")
    for missing_def in sorted(catalog_defs - repo_defs):
        errors.append(f"{catalog_path}: references non-existent .def file {missing_def}")

    return catalog


def validate_ci_workflow(catalog: list[dict], errors: list[str]) -> None:
    selector_path = "scripts/select_ci_matrix.py"
    if not os.path.isfile(selector_path):
        errors.append(f"Missing CI matrix selector: {selector_path}")
    else:
        if not os.access(selector_path, os.X_OK):
            errors.append(f"{selector_path}: script must be executable")
        with open(selector_path, "r", encoding="utf-8") as fh:
            selector_text = fh.read()
        if "__ALL__" in selector_text:
            errors.append(f"{selector_path}: contains disallowed global '__ALL__' fallback")

    ci_path = ".github/workflows/ci.yml"
    if not os.path.isfile(ci_path):
        errors.append(f"Missing CI workflow: {ci_path}")
        return

    with open(ci_path, "r", encoding="utf-8") as fh:
        ci_text = fh.read()

    if selector_path not in ci_text:
        errors.append(f"{ci_path}: must invoke '{selector_path}' for incremental matrix selection")
    if "__ALL__" in ci_text:
        errors.append(f"{ci_path}: contains disallowed global '__ALL__' trigger")
    if re.search(r'^\s*default:\s*["\']?all["\']?\s*$', ci_text, re.M):
        errors.append(f"{ci_path}: workflow_dispatch target default must not be 'all'")

    lines = ci_text.splitlines()
    options: list[str] = []
    in_options = False
    options_indent = -1
    for line in lines:
        if not in_options:
            match = re.match(r"^(\s*)options:\s*$", line)
            if match:
                in_options = True
                options_indent = len(match.group(1))
            continue

        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        indent = len(line) - len(line.lstrip(" "))
        if indent <= options_indent:
            break
        item_match = re.match(r"^\s*-\s+([A-Za-z0-9_.-]+)\s*$", line)
        if item_match:
            options.append(item_match.group(1))

    if not options:
        errors.append(f"{ci_path}: could not parse workflow_dispatch target options")
        return

    expected_targets = {entry["target"] for entry in catalog if isinstance(entry, dict) and "target" in entry}
    expected_options = expected_targets | {"all"}
    if len(options) != len(set(options)):
        errors.append(f"{ci_path}: duplicate entries in workflow_dispatch target options")
    missing_opts = sorted(expected_options - set(options))
    extra_opts = sorted(set(options) - expected_options)
    if missing_opts:
        errors.append(f"{ci_path}: workflow_dispatch options missing target(s): {missing_opts}")
    if extra_opts:
        errors.append(f"{ci_path}: workflow_dispatch options has unknown target(s): {extra_opts}")
    if options[-1] != "all":
        errors.append(f"{ci_path}: 'all' must be the last entry in workflow_dispatch options")


def main() -> int:
    def_files = sorted(glob.glob("**/*.def", recursive=True))
    if not def_files:
        print("ERROR: No .def files found.", file=sys.stderr)
        return 1

    errors: list[str] = []
    total_scriptlets = 0

    for path in def_files:
        parts = path.split(os.sep)
        if len(parts) != 2:
            errors.append(f"{path}: expected <container_dir>/<name>_<version>.def layout")
            continue

        container_dir, filename = parts
        stem = filename[:-4]

        if not LOWER_SNAKE_RE.match(container_dir):
            errors.append(f"{path}: directory '{container_dir}' must be lowercase snake_case")

        versioned_re = re.compile(rf"^{re.escape(container_dir)}_[0-9]+(?:\.[0-9a-z]+)+(?:_[a-z0-9]+)*$")
        if not versioned_re.match(stem):
            errors.append(
                f"{path}: filename must follow '<dir>_<version>[_<variant>].def' "
                f"(e.g., '{container_dir}_1.0.def')"
            )

        with open(path, "r", encoding="utf-8") as fh:
            text = fh.read()

        sections = parse_def_sections(text)

        for sec in REQUIRED_SECTIONS:
            if sec not in sections:
                errors.append(f"{path}: missing required section {sec}")

        label_keys = set()
        for block in sections.get("%labels", []):
            for line in block:
                stripped = line.strip()
                if stripped and not stripped.startswith("#"):
                    label_keys.add(stripped.split()[0])
        for key in REQUIRED_LABELS:
            if key not in label_keys:
                errors.append(f"{path}: %labels missing required key '{key}'")

        for sec in SHELL_SECTIONS:
            for block_idx, block in enumerate(sections.get(sec, []), 1):
                script = "\n".join(block) + "\n"
                total_scriptlets += 1
                for shell in ("/bin/sh", "/bin/bash"):
                    proc = subprocess.run([shell, "-n"], input=script, text=True, capture_output=True)
                    if proc.returncode != 0:
                        errors.append(f"{path} {sec}[{block_idx}] failed {shell} -n: {proc.stderr.strip()}")

        test_blocks = sections.get("%test", [])
        test_lines = test_blocks[-1] if test_blocks else []
        test_body = "\n".join(test_lines)
        if not re.search(r"^\s*set\s+-e\b", test_body, re.M):
            errors.append(f"{path}: %test must enable 'set -e'")

        for line in test_lines:
            if "|| true" in line and not ("$(" in line or "unset -f which" in line):
                errors.append(f"{path}: unexpected '|| true' in %test: {line.strip()}")

        if "/opt/egc-manifest.txt" not in text:
            errors.append(f"{path}: missing embedded package manifest (/opt/egc-manifest.txt)")

        if "continuumio/miniconda3" in text or "repo.anaconda.com" in text:
            errors.append(f"{path}: legacy Anaconda/Miniconda base or installer is disallowed; use micromamba")

        if "fimo -version" in text:
            errors.append(f"{path}: uses invalid single-dash 'fimo -version' (use '--version')")
        if "bitnami/minideb:latest" in text:
            errors.append(f"{path}: uses floating 'bitnami/minideb:latest'")
        if path.startswith("scriptmanager_samtools/") and "libncurses5-dev" in text:
            errors.append(f"{path}: uses removed Debian 13 package 'libncurses5-dev'")

        for match in UNVERSIONED_RE.finditer(text):
            errors.append(f"{path}: unversioned container filename '{match.group(0)}'")
        for pat, label in STALE_PATTERNS:
            if re.search(pat, text, re.M):
                errors.append(f"{path}: matched stale pattern ({label})")

    catalog = validate_catalog(def_files, errors)
    validate_ci_workflow(catalog, errors)
    catalog_count = len(catalog)

    readme_files = sorted(glob.glob("**/README.md", recursive=True))
    example_files = sorted(
        f
        for f in glob.glob("examples/**/*", recursive=True)
        if os.path.isfile(f) and not f.endswith("README.md")
    )

    for fpath in readme_files + example_files:
        with open(fpath, "r", encoding="utf-8") as fh:
            ftext = fh.read()
        for match in UNVERSIONED_RE.finditer(ftext):
            errors.append(f"{fpath}: unversioned container filename '{match.group(0)}'")
        for pat, label in STALE_PATTERNS:
            if re.search(pat, ftext, re.M):
                errors.append(f"{fpath}: matched stale pattern ({label})")

    if errors:
        print("VALIDATION FAILED:", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1

    print(
        f"OK: {len(def_files)} .def files ({total_scriptlets} scriptlets passed /bin/sh -n and /bin/bash -n), "
        f"{catalog_count} catalog entries, {len(readme_files)} README.md files, "
        f"and {len(example_files)} example templates validated."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
