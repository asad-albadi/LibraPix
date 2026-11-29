# Desktop installer implementation plan

1. Windows packaging: Inno Setup definition, version-aware PowerShell build,
   self-contained disposable verification script and packaging contract tests.
2. Linux packaging: shared staging/desktop metadata, AppImage/DEB/RPM/tarball
   builders, payload/dependency/startup checks, safe temporary-directory cleanup.
3. Release orchestration: Windows/Linux jobs, upload-artifact outputs, explicit
   artifact-only manual runs, validated release tags and gated publication.
4. Docs: ADR, dependency/tool references, README install matrix, troubleshooting,
   changelog and packaging developer guide. Preserve runtime/source-media code.
5. Verify serial Rust checks and script contracts locally, push branch and run
   artifact-only workflow; inspect all package outputs/job results. Fix failures
   before claiming supported artifacts. Independently review changes.
