#!/usr/bin/env python3
"""Static validator for EGC-containers Apptainer/Singularity definitions, READMEs, and Slurm templates."""

import glob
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
    r"\b(?:aligner_toolkit|bedtools|bowtie2|deeptools|fithichip|meme|meme_mpi|rnaseq_toolkit|scriptmanager_samtools)\.(?:def|sif)\b"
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


def parse_def_sections(text: str) -> dict[str, list[str]]:
    sections: dict[str, list[str]] = {}
    current: str | None = None
    for line in text.splitlines():
        match = re.match(r"^(%[a-zA-Z0-9_-]+)\s*$", line)
        if match:
            current = match.group(1)
            sections[current] = []
        elif current is not None:
            sections[current].append(line)
    return sections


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
        for line in sections.get("%labels", []):
            stripped = line.strip()
            if stripped and not stripped.startswith("#"):
                label_keys.add(stripped.split()[0])
        for key in REQUIRED_LABELS:
            if key not in label_keys:
                errors.append(f"{path}: %labels missing required key '{key}'")

        for sec in SHELL_SECTIONS:
            if sec not in sections:
                continue
            script = "\n".join(sections[sec]) + "\n"
            total_scriptlets += 1
            for shell in ("/bin/sh", "/bin/bash"):
                proc = subprocess.run([shell, "-n"], input=script, text=True, capture_output=True)
                if proc.returncode != 0:
                    errors.append(f"{path} {sec} failed {shell} -n: {proc.stderr.strip()}")

        test_lines = sections.get("%test", [])
        test_body = "\n".join(test_lines)
        if not re.search(r"^\s*set\s+-e\b", test_body, re.M):
            errors.append(f"{path}: %test must enable 'set -e'")

        for line in test_lines:
            if "|| true" in line and not ("$(" in line or "unset -f which" in line):
                errors.append(f"{path}: unexpected '|| true' in %test: {line.strip()}")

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

    readme_files = sorted(glob.glob("**/README.md", recursive=True))
    slurm_files = sorted(glob.glob("examples/**/*.slurm", recursive=True))

    for fpath in readme_files + slurm_files:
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
        f"{len(readme_files)} README.md files, and {len(slurm_files)} Slurm templates validated."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
