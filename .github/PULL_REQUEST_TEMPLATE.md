## Summary
<!-- Describe the container addition, version upgrade, or fix. -->

## Checklist
- [ ] Directory and `.def` filename follow lowercase `snake_case` with embedded version (`<dir>/<dir>_<version>[_<variant>].def`)
- [ ] All 6 required sections are present (`%labels`, `%help`, `%environment`, `%post`, `%runscript`, `%test`)
- [ ] `%labels` includes `Author`, `Version`, `Software`, `Description`, `org.opencontainers.image.vendor`, `org.opencontainers.image.licenses`, and `org.opencontainers.image.source`
- [ ] `%environment` includes host-isolation guards (`PYTHONNOUSERSITE=1`, cleared `PYTHONPATH`/`LD_LIBRARY_PATH`/Perl/R user paths)
- [ ] `%test` enables `set -e` and verifies tool execution and shared-library linkage
- [ ] Container `README.md`, root `README.md` catalog, and `Makefile` are updated
- [ ] `make lint` passes locally
- [ ] Functional toy-data test added/updated in `tests/` (if adding or modifying a container)
