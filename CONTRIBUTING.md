# Contributing to `EGC-containers`

Thank you for contributing to `EGC-containers`! To keep every container portable, minimal, reproducible, and compatible with HPC/HTC clusters and OCI registries, please follow the conventions below.

---

## 1. Naming Conventions

### Directories
- Use **all-lowercase `snake_case`** directory names (e.g., `aligner_toolkit/`, `deeptools/`, `rnaseq_toolkit/`, `scriptmanager_samtools/`).
- **Never use uppercase characters or hyphens** in container directory names. Uppercase names break OCI/GHCR image paths and cause case-sensitivity bugs between macOS (case-insensitive APFS) and Linux HPC filesystems.

### Definition Files (`.def`) & Built Image Files (`.sif`)
Every `.def` and built `.sif` filename **must embed its version number** in lowercase `snake_case` so software provenance is immediately visible in job scripts, logs, and shared HPC directories without requiring users to run `apptainer inspect`:

- **Single-algorithm / primary-algorithm containers** use the upstream software version:
  - `<dir>/<dir>_<upstream_version>.def` → `<dir>_<upstream_version>.sif`
    - Examples: `bedtools/bedtools_2.31.1.def` → `bedtools_2.31.1.sif`, `bowtie2/bowtie2_2.5.4.def` → `bowtie2_2.5.4.sif`, `deeptools/deeptools_3.5.6.def` → `deeptools_3.5.6.sif`, `fithichip/fithichip_11.0.def` → `fithichip_11.0.sif`.
  - When a directory provides multiple build variants, append a lowercase variant suffix after the version:
    - `<dir>/<dir>_<upstream_version>_<variant>.def` → `<dir>_<upstream_version>_<variant>.sif`
    - Example: `meme/meme_5.5.8.def` and `meme/meme_5.5.8_mpi.def`.
- **Multi-tool workflow bundles** use the toolkit's semantic version (matching `%labels Version`):
  - `<dir>/<dir>_<toolkit_version>.def` → `<dir>_<toolkit_version>.sif`
    - Examples: `aligner_toolkit/aligner_toolkit_1.1.def` → `aligner_toolkit_1.1.sif`, `rnaseq_toolkit/rnaseq_toolkit_1.0.def` → `rnaseq_toolkit_1.0.sif`, `scriptmanager_samtools/scriptmanager_samtools_1.3.def` → `scriptmanager_samtools_1.3.sif`.
  - Bump `<toolkit_version>` (and `%labels Version`) whenever constituent tools are added or upgraded so existing `.sif` images on shared cluster storage are never silently overwritten.
- Never commit `.sif` files to git (`*.sif` is ignored in `.gitignore`).

---

## 2. Definition File (`.def`) Standards

Every `.def` file **must** include all six sections: `%labels`, `%help`, `%environment`, `%post`, `%runscript`, and `%test`.

### Base Images & Package Channels
- **Conda / Bioconda containers (default):** Use a pinned `mambaorg/micromamba:<version>-debian12-slim` image (currently `mambaorg/micromamba:2.3.0-debian12-slim`) for the smallest `.sif` footprint and an empty `/opt/conda` `base` environment that solves any Python version cleanly.
  - Configure only `conda-forge` and `bioconda` with `channel_priority: strict` (via `/opt/conda/.condarc`).
  - **Never** add Anaconda's `defaults` channel or download installers from `repo.anaconda.com` (institutional HPC networks may block `defaults` due to Anaconda Terms of Service).
- **Custom compiled C/C++/MPI containers:** Use a pinned Debian or Ubuntu base image (never `:latest`) and prefer **multi-stage builds** (`Stage: builder` → `Stage: runtime` via `%files from builder`) so compilers and `*-dev` headers are excluded from the final `.sif`.

### `%labels`
Include at minimum:
```singularity
%labels
    Author Your Name
    Version 1.0.0
    Software tool1=1.2.3, tool2=4.5.6
    Description "Concise summary of container purpose and build method"
    org.opencontainers.image.vendor "EpiGenomicsCode"
    org.opencontainers.image.licenses "MIT"
    org.opencontainers.image.source "https://github.com/EpiGenomicsCode/EGC-containers"
```

### `%environment` (Host Isolation Boilerplate)
Apptainer/Singularity bind-mounts `$HOME` and inherits host environment variables by default. Because modern Conda binaries embed ELF `DT_RUNPATH` (which host `LD_LIBRARY_PATH` overrides), every recipe **must** include host-isolation guards:

```singularity
%environment
    export MAMBA_ROOT_PREFIX=/opt/conda
    export PATH=/opt/conda/bin:$PATH
    export LC_ALL=C.UTF-8
    export LANG=C.UTF-8
    export PYTHONNOUSERSITE=1
    unset PYTHONPATH
    unset LD_LIBRARY_PATH
    unset PERL5LIB
    unset PERL_LOCAL_LIB_ROOT
```

- **If R is installed**, also isolate R user startup files and personal libraries (note that empty strings `""` do **not** disable them in R — use `/dev/null` and `/nonexistent`):
  ```singularity
  export R_PROFILE_USER="/dev/null"
  export R_ENVIRON_USER="/dev/null"
  export R_LIBS_USER="/nonexistent"
  ```
- **Locale exception:** Use `LC_ALL=C` / `LANG=C` if tools inside the image rely on strict ASCII byte-order `sort`/`join` (e.g., `fithichip`).

### `%post` Hygiene
- Start `%post` with `set -e` so build errors abort immediately.
- Pin explicit software versions for every top-level tool.
- Clean caches before exiting (`micromamba clean --all --yes && rm -rf /opt/conda/pkgs` and/or `apt-get clean && rm -rf /var/lib/apt/lists/*`).
- Run `chmod -R a+rX /opt/conda` (or your install prefix) at the end of `%post` so images built under a restrictive root `umask` remain executable by non-root HPC users.
- Avoid writing to legacy `/environment` in `%post`; declare runtime variables in `%environment` (or `$APPTAINER_ENVIRONMENT` only if dynamically computed during build).
- Keep `%post`, `%environment`, `%runscript`, and `%test` strictly **POSIX `/bin/sh` compatible** (Apptainer runs scriptlets via `/bin/sh`, which is `dash` on Debian/Ubuntu — avoid bashisms like `[[ ... ]]`, `set -o pipefail`, or `echo '\n'`; prefer `printf`).

### `%runscript`
- **Single-tool containers:** `exec <tool> "$@"`
- **Multi-tool containers:** Print an informational tool list **only** when `$# -eq 0`, then `exit 0`; otherwise `exec "$@"` silently so `apptainer run <sif> <cmd> | ...` never corrupts `stdout` streams.
- **Interactive shell fallback (if used):** Invoke `exec /bin/bash --norc --noprofile` (never `bash -l`, which sources host `~/.bash_profile`).

### `%test`
- Always start with `set -e` and explicitly export the container's `PATH` and isolation variables (so `%test` passes reliably during both `apptainer build` and `apptainer test`).
- Never leave bare `|| true` on test assertions or pipe `--version` through `| head -1` (which masks failures in POSIX `/bin/sh`).
- Verify shared library resolution via `ldd` (`! ldd "$(command -v <tool>)" | grep -q "not found"`).
- For bioinformatics tools that intentionally exit `1` on version queries (`bwa`, `picard MarkDuplicates --version`, `HiC-Pro --version`), capture output and assert expected version strings:
  ```sh
  bwa_out="$(bwa 2>&1 || true)"
  printf '%s\n' "$bwa_out" | grep -q "Version:"
  ```

---

## 3. Adding or Updating a Container (PR Checklist)

1. Follow the lowercase `snake_case` directory and `<dir>/<dir>_<version>[_<variant>].def` naming convention.
2. Add or update `<dir>/README.md` with pinned tool versions, install paths, build command, test command, and realistic run examples.
3. Add or update the corresponding entry in [`scripts/containers.json`](scripts/containers.json), the `workflow_dispatch` target list in [`.github/workflows/ci.yml`](.github/workflows/ci.yml), the root [`README.md`](README.md) Container Catalog, and [`Makefile`](Makefile), and ensure `%post` writes the resolved package manifest to `/opt/egc-manifest.txt`.
4. Run the static linter locally before opening a PR:
   ```bash
   make lint
   ```
5. Add or update a functional toy-data test script in [`tests/`](tests/) (keeping fixtures under `tests/data/` small, `<100 KB`).
6. Confirm GitHub Actions CI passes on your pull request (CI incrementally builds and tests only the newly added or updated container package rather than rebuilding untouched containers).
