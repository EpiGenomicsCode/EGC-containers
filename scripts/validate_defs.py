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


def validate_catalog(def_files: list[str], errors: list[str]) -> int:
    catalog_path = "scripts/containers.json"
    if not os.path.isfile(catalog_path):
        errors.append(f"Missing container catalog: {catalog_path}")
        return 0

    try:
        with open(catalog_path, "r", encoding="utf-8") as fh:
            catalog = json.load(fh)
    except Exception as exc:
        errors.append(f"{catalog_path}: invalid JSON ({exc})")
        return 0

    if not isinstance(catalog, list) or not catalog:
        errors.append(f"{catalog_path}: expected a non-empty JSON list")
        return 0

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

    return len(catalog)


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

    catalog_count = validate_catalog(def_files, errors)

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
