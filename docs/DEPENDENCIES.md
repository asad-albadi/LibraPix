# Dependencies

This file tracks major direct dependencies that shape architecture and maintenance.

## `iced` (0.14.0)

- Purpose: Cross-platform desktop UI framework for Librapix.
- Why chosen: Native Rust GUI, explicit state/message/update/view model, suitable for long-term desktop architecture boundaries.
- Alternatives considered:
  - `egui`: very productive immediate-mode UI, but less aligned with the explicit flow we want for strict architectural separation.
  - `slint`: strong UI tooling, not selected for the current baseline.
- Official docs consulted:
  - [https://docs.rs/crate/iced/latest](https://docs.rs/crate/iced/latest)
  - [https://docs.iced.rs/iced/](https://docs.iced.rs/iced/)
  - [https://docs.rs/iced/latest/iced/time/index.html](https://docs.rs/iced/latest/iced/time/index.html)
  - [https://docs.rs/iced/latest/iced/widget/operation/scrollable/fn.scroll_to.html](https://docs.rs/iced/latest/iced/widget/operation/scrollable/fn.scroll_to.html)
  - [https://docs.rs/iced/latest/iced/widget/scrollable/fn.scroll_to.html](https://docs.rs/iced/latest/iced/widget/scrollable/fn.scroll_to.html)
  - [https://github.com/iced-rs/iced/releases](https://github.com/iced-rs/iced/releases)
- Notes:
  - Latest stable verified at baseline: `0.14.0`.
  - Features enabled: `image` (raster icons), `svg` (vector logo in header), `tokio` (non-blocking timer subscriptions via `iced::time::every`).
  - App-local `advanced` feature exposes the native Widget interface for the private dialog layout adapter. It adds no dependency or renderer: all rendering/input remains delegated to the existing native widgets. Verified against [Iced 0.14 Widget](https://docs.rs/iced/0.14.0/iced/advanced/trait.Widget.html) and the installed official `iced_core` Limits / `iced_widget` Column and Scrollable sources.
  - App-local `canvas` enables native geometry rotation for the single-word Details edge label. Iced's general `Transformation` has no rotation API; the official geometry Frame supports `rotate` plus `fill_text` on both existing WGPU and tiny-skia backends. This necessarily activates Iced's optional Lyon geometry dependencies; there is no new direct crate or custom renderer. Consulted [Frame](https://docs.rs/iced_graphics/0.14.0/iced_graphics/geometry/struct.Frame.html), [Transformation](https://docs.rs/iced/0.14.0/iced/struct.Transformation.html), and installed upstream geometry/text implementations for both backends.
  - Timeline scrubber uses `operation::scroll_to` for absolute offset targeting with `operation::snap_to` fallback during early viewport initialization.
  - Startup/runtime ticks now use Iced's timer API on the tokio backend; the older blocking `std::thread::sleep` subscription loops were removed after they delayed thumbnail result handoff on Windows.
  - Keep presentation logic in `librapix-app` and prevent leakage into domain/storage.
- Risks/tradeoffs:
  - API evolution can require incremental refactors.
  - Advanced Rust knowledge is required for smooth development.

## `dark-light` (2.0.0)

- Purpose: Detect the OS color-scheme preference so `ThemePreference::System` can follow the desktop (Light/Dark) instead of mapping to a fixed theme.
- Why chosen: Small, cross-platform (Windows/macOS/Linux/BSD), single-purpose crate; avoids hand-rolling per-platform appearance queries (DWM registry, `NSApplication`, the freedesktop portal).
- Alternatives considered:
  - Per-platform native calls: more code and maintenance across three OS families for one boolean.
  - No System mode (Dark/Light only): rejected because following the OS is a stated goal.
- Official docs consulted:
  - [https://docs.rs/dark-light/latest/dark_light/](https://docs.rs/dark-light/latest/dark_light/)
  - [https://github.com/rust-dark-light/dark-light](https://github.com/rust-dark-light/dark-light)
- Notes:
  - API: `dark_light::detect() -> Result<dark_light::Mode, Error>` with `Mode::{Dark, Light, Unspecified}`.
  - `Unspecified`/error resolves to Dark (Librapix's historical default).
  - `detect()` is **not** called on the render path. `theme()` reads it at most once per second (throttled via a cached `Cell<bool>` + last-checked `Instant`) so OS theme switches are picked up quickly without a per-frame system call.
- Risks/tradeoffs:
  - On Linux the detector talks to the freedesktop portal; in headless/sandboxed environments it may return `Unspecified` (handled by the dark fallback).

## Rust workspace tooling (Cargo)

- Purpose: Multi-crate repository structure with shared lockfile, shared target dir, and explicit dependency direction.
- Why chosen: Keeps crate boundaries clear and testable as the product grows.
- Official docs consulted:
  - [https://doc.rust-lang.org/cargo/reference/workspaces.html](https://doc.rust-lang.org/cargo/reference/workspaces.html)
- Notes:
  - Workspace uses resolver `3`.
  - Shared package metadata includes MSRV and edition.

## Rust toolchain baseline

- Purpose: Define language/runtime baseline and edition guarantees.
- Why chosen: Rust 2024 edition requires an explicit compatible minimum compiler.
- Official docs consulted:
  - [https://blog.rust-lang.org/2025/02/20/Rust-1.85.0/](https://blog.rust-lang.org/2025/02/20/Rust-1.85.0/)
- Notes:
  - MSRV set to `1.85` for this baseline.

## `serde` (1.0.228)

- Purpose: Typed serialization/deserialization for config models.
- Why chosen: Stable ecosystem standard with derive support and strong compatibility across Rust formats.
- Alternatives considered:
  - Hand-rolled parsing: unnecessary complexity and weaker safety.
- Official docs consulted:
  - [https://serde.rs/](https://serde.rs/)
  - [https://docs.rs/crate/serde/latest](https://docs.rs/crate/serde/latest)
- Notes:
  - Used in `librapix-config` for config schema modeling.
- Risks/tradeoffs:
  - Schema changes must be versioned and documented to avoid deserialization breakage.

## `toml` (1.0.4)

- Purpose: Parse and serialize `config.toml`.
- Why chosen: TOML is human-readable and already familiar in Rust ecosystems.
- Alternatives considered:
  - JSON/YAML: workable, but TOML better matches repo ergonomics and expected manual editing style.
- Official docs consulted:
  - [https://docs.rs/toml/latest/toml/](https://docs.rs/toml/latest/toml/)
- Notes:
  - `to_string_pretty` is used for predictable formatting.
- Risks/tradeoffs:
  - Manual edits can still produce invalid files; validation and clear errors are required.

## `directories` (6.0.0)

- Purpose: Resolve platform-specific config/data/cache directories.
- Why chosen: Minimal cross-platform API with explicit project directory helpers.
- Alternatives considered:
  - Hardcoded platform paths: fragile and not maintainable.
- Official docs consulted:
  - [https://docs.rs/directories/latest/directories/](https://docs.rs/directories/latest/directories/)
- Notes:
  - `ProjectDirs` is used to compute config/data/cache defaults.
  - Startup logging now uses `ProjectDirs::state_dir()` when available and falls back to `data_local_dir()` for the platform-default log directory.
- Risks/tradeoffs:
  - Directory conventions differ by platform; docs must define behavior clearly.

## `rusqlite` (0.38.0, `bundled` feature)

- Purpose: SQLite access layer for Librapix-managed persistence.
- Why chosen: Direct SQLite wrapper, small dependency footprint, good fit for desktop local state.
- Alternatives considered:
  - `sqlx`: richer abstraction, but unnecessary complexity for current local embedded scope.
  - `diesel`: strong ORM/migrations, heavier model and boilerplate than needed now.
- Official docs consulted:
  - [https://docs.rs/rusqlite/latest/rusqlite/](https://docs.rs/rusqlite/latest/rusqlite/)
- Notes:
  - `bundled` feature avoids system SQLite dependency variance across platforms.
  - Used in `librapix-storage` with SQL migrations and `schema_migrations` tracking.
  - Also backs the catalog-first foundation tables `media_catalog` and `derived_artifacts`.
- Risks/tradeoffs:
  - Bundled SQLite increases compile time.
  - Raw SQL requires disciplined migration/version management.

## `globset` (0.4.18)

- Purpose: Centralized glob-based ignore-rule matching for indexing.
- Why chosen: Fast compiled matching for multiple glob rules over many file paths.
- Alternatives considered:
  - `glob`: simpler one-pattern matching, weaker fit for grouped ignore-rule evaluation.
- Official docs consulted:
  - [https://docs.rs/globset/latest/globset/](https://docs.rs/globset/latest/globset/)
- Notes:
  - Used in `librapix-indexer::IgnoreEngine`.
- Risks/tradeoffs:
  - Invalid glob patterns must be surfaced clearly to avoid silent misconfiguration.

## `walkdir` (2.5.0)

- Purpose: Recursive filesystem traversal for indexing scans.
- Why chosen: Efficient cross-platform directory walking with robust iterator controls.
- Alternatives considered:
  - manual `std::fs` recursion: more error-prone and repetitive.
- Official docs consulted:
  - [https://docs.rs/walkdir/latest/walkdir/](https://docs.rs/walkdir/latest/walkdir/)
- Notes:
  - Scans run with symlink following disabled by default.
- Risks/tradeoffs:
  - Deep directory traversal can be expensive; future tuning may be required for very large libraries.

## `imagesize` (0.14.0)

- Purpose: Read image width/height quickly for indexing metadata baseline.
- Why chosen: Header-based dimension probing without full image decoding.
- Alternatives considered:
  - `image`: powerful decoder stack, heavier than needed for baseline dimensions-only extraction.
- Official docs consulted:
  - [https://docs.rs/imagesize/latest/imagesize/](https://docs.rs/imagesize/latest/imagesize/)
- Notes:
  - Used for image-only dimensions; video metadata remains deferred in this phase.
- Risks/tradeoffs:
  - Not a full metadata parser; richer extraction requires future subsystem expansion.

## `strsim` (0.11.1)

- Purpose: Baseline fuzzy similarity scoring for replaceable search strategy.
- Why chosen: Small focused crate with normalized Levenshtein/Jaro metrics suitable for simple, explainable ranking.
- Alternatives considered:
  - hand-rolled fuzzy scoring: unnecessary complexity and higher bug risk.
- Official docs consulted:
  - [https://docs.rs/strsim/latest/strsim/](https://docs.rs/strsim/latest/strsim/)
- Notes:
  - Current baseline uses `normalized_levenshtein`.
- Risks/tradeoffs:
  - In-memory fuzzy scoring can become expensive at larger scales and may require indexed search later.

## `chrono` (0.4.44)

- Purpose: Convert indexed timestamps into timeline projection buckets.
- Why chosen: Stable date/time primitives with straightforward local/UTC conversion for user-facing day grouping.
- Alternatives considered:
  - manual timestamp math: less readable and easier to get wrong for calendar grouping.
- Official docs consulted:
  - [https://docs.rs/chrono/latest/chrono/](https://docs.rs/chrono/latest/chrono/)
- Notes:
  - Timeline grouping uses local timezone day boundaries derived from indexed Unix timestamps.
  - Catalog materialization now also stores local day/month/year keys in `media_catalog` using `chrono`.
- Risks/tradeoffs:
  - Local timezone behavior can vary around DST/offset transitions; projection tests cover boundary scenarios.

## `image` (0.25.9)

- Purpose: Decode source images and render thumbnail cache outputs.
- Why chosen: Mature Rust-native decoding/encoding stack with straightforward thumbnail operations.
- Alternatives considered:
  - custom decoder stack: unnecessary complexity and lower maintainability.
- Official docs consulted:
  - [https://docs.rs/image/latest/image/](https://docs.rs/image/latest/image/)
- Notes:
  - Baseline uses image thumbnails via Lanczos3 resampling; video thumbnails use system `ffmpeg`.
- Risks/tradeoffs:
  - Decoder support breadth can increase compile times and binary size.

## `sha2` (0.10.9)

- Purpose: Deterministic thumbnail cache-key hashing.
- Why chosen: Widely used hashing crate with stable one-shot and incremental APIs.
- Alternatives considered:
  - ad-hoc hashing: weaker portability and higher collision risk.
- Official docs consulted:
  - [https://docs.rs/sha2/latest/sha2/](https://docs.rs/sha2/latest/sha2/)
- Notes:
  - Baseline uses SHA-256 digest of source path and fingerprint fields.
- Risks/tradeoffs:
  - Cryptographic hashing is slightly heavier than non-crypto hashes, but acceptable for baseline cache keying.

## `rfd` (0.15)

- Purpose: Cross-platform native file/folder dialog for library root management.
- Why chosen: Mature Rust-native crate providing system-native open/save/folder dialogs on macOS, Windows, and Linux.
- Alternatives considered:
  - `native-dialog`: similar purpose, less actively maintained and lower download count.
  - `tinyfiledialogs`: C library wrapper, weaker Rust integration and maintainability.
  - manual path typing only: poor UX for a desktop media application.
- Official docs consulted:
  - [https://docs.rs/rfd/latest/rfd/](https://docs.rs/rfd/latest/rfd/)
  - [https://github.com/PolyMeilex/rfd](https://github.com/PolyMeilex/rfd)
- Notes:
  - Synchronous `FileDialog::pick_folder()` is used since the OS dialog is naturally modal.
  - On macOS uses Cocoa dialogs, on Windows uses COM, on Linux uses GTK3 or xdg-desktop-portal.
- Risks/tradeoffs:
  - On Linux, requires either GTK3 or xdg-desktop-portal runtime support.
  - Synchronous API blocks the main thread during dialog interaction, which is acceptable for modal folder selection.

## `notify` (8.2.0)

- Purpose: Cross-platform filesystem change watching for live indexing refresh.
- Why chosen: Mature Rust crate with native backends and explicit recursive directory watch support.
- Alternatives considered:
  - polling-only refresh loops: less responsive and less efficient.
  - custom OS-specific watchers: unnecessary complexity and maintenance cost.
- Official docs consulted:
  - [https://docs.rs/notify/latest/notify/](https://docs.rs/notify/latest/notify/)
  - [https://docs.rs/notify/latest/notify/fn.recommended_watcher.html](https://docs.rs/notify/latest/notify/fn.recommended_watcher.html)
- Notes:
  - `recommended_watcher` is used with `RecursiveMode::Recursive` for active source roots.
  - Events are forwarded through async `iced::futures::channel::mpsc` for integration with Iced subscriptions.
- Risks/tradeoffs:
  - Some network or pseudo filesystems may not emit reliable native events.
  - Event behavior can vary by editor/save strategy and platform backend.

## `opener` (0.7)

- Purpose: Open URLs (e.g. GitHub repository) in the system default browser from the app header.
- Why chosen: Lightweight, cross-platform, respects `$BROWSER` on Unix.
- Alternatives considered:
  - `webbrowser`: similar purpose, slightly different API.
  - `open`: alternative crate with comparable functionality.
- Official docs consulted:
  - [https://docs.rs/opener/latest/opener/](https://docs.rs/opener/latest/opener/)
- Notes:
  - Used for the GitHub link button in the app header.
- Risks/tradeoffs:
  - Requires a configured default browser on the system.

## `ureq` (3.2.0)

- Purpose: Lightweight HTTP client for GitHub latest-release update checks.
- Why chosen: Blocking API is simple and pairs well with Iced background `Task::perform` execution; avoids introducing a full async HTTP stack for a small, infrequent request path.
- Alternatives considered:
  - `reqwest`: feature-rich but heavier than needed for one JSON endpoint check.
  - shelling out to `curl`: adds host-tool dependency and weaker cross-platform behavior guarantees.
- Official docs consulted:
  - [https://docs.rs/ureq/latest/ureq/](https://docs.rs/ureq/latest/ureq/)
  - [https://docs.github.com/en/rest/releases/releases?apiVersion=2022-11-28#get-the-latest-release](https://docs.github.com/en/rest/releases/releases?apiVersion=2022-11-28#get-the-latest-release)
- Notes:
  - Used in `librapix-app` for `GET /repos/{owner}/{repo}/releases/latest`.
  - Request sets `Accept: application/vnd.github+json` and an explicit `User-Agent`.
  - Endpoint semantics exclude draft and prerelease releases by design.
- Risks/tradeoffs:
  - Network failures and API availability issues are expected; UI must remain quiet and non-blocking.

## `semver` (1.0.27)

- Purpose: Parse and compare app version vs latest release tag.
- Why chosen: Correct semantic-version comparison avoids brittle string/tuple comparisons.
- Alternatives considered:
  - hand-rolled version parsing: easy to get edge cases wrong.
- Official docs consulted:
  - [https://docs.rs/semver/latest/semver/](https://docs.rs/semver/latest/semver/)
- Notes:
  - Used by update-check flow after trimming optional `v`/`V` tag prefix.
- Risks/tradeoffs:
  - Non-semver release tags can fail parsing and are treated as a failed check state.

## `serde_json` (1.0.145)

- Purpose: Decode GitHub release API JSON payload into typed update-check structs.
- Why chosen: Standard Rust JSON library with direct compatibility with `serde` derives already used in the workspace.
- Official docs consulted:
  - [https://docs.rs/serde_json/latest/serde_json/](https://docs.rs/serde_json/latest/serde_json/)
- Notes:
  - Used only in `librapix-app` update-check path.

## `ffmpeg` (system dependency, optional)

- Purpose: Extract representative video frames for thumbnail generation and generate video shorts (`Make Short`).
- Why chosen: Universal video processing tool available on all desktop platforms; avoids heavy Rust video decoding dependencies.
- Alternatives considered:
  - `ffmpeg-next` Rust crate: full FFmpeg bindings, but heavy C dependency and complex build requirements.
  - `gstreamer` Rust crate: powerful but heavy and platform-variable.
  - No video thumbnails: poor UX for a media manager.
- Official docs consulted:
  - [https://ffmpeg.org/ffmpeg.html](https://ffmpeg.org/ffmpeg.html)
  - [https://ffmpeg.org/ffprobe.html](https://ffmpeg.org/ffprobe.html)
- Notes:
  - Invoked via `std::process::Command`; no Rust crate dependency.
  - Extracts a single frame at 1 second with `scale` filter for size control.
  - Make Short reads source duration via `ffprobe` and builds script-equivalent filter/encoding arguments for x264+aac output.
  - Failure is graceful: videos without thumbnails show a placeholder.
- Risks/tradeoffs:
  - Requires `ffmpeg` and `ffprobe` installed on the user's system and accessible in PATH.
  - Process invocation has startup overhead per video, acceptable for batch indexing.

## `windows-sys` (0.61.2, Windows target only)

- Purpose: Access native Win32 clipboard APIs for reliable Explorer-compatible file copy (`CF_HDROP`).
- Why chosen: Direct Win32 API access removes PowerShell host/runtime variability and enables explicit ownership/error handling around clipboard and global memory operations.
- Alternatives considered:
  - `powershell -STA` + .NET clipboard API: rejected for runtime indirection and weaker guarantee around actual clipboard payload success.
  - external clipboard crates: deferred to keep dependency surface minimal and behavior explicit.
- Official docs consulted:
  - [https://learn.microsoft.com/en-us/windows/win32/shell/clipboard](https://learn.microsoft.com/en-us/windows/win32/shell/clipboard)
  - [https://learn.microsoft.com/en-us/windows/win32/dataxchg/clipboard-formats](https://learn.microsoft.com/en-us/windows/win32/dataxchg/clipboard-formats)
  - [https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setclipboarddata](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setclipboarddata)
  - [https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_powershell_exe](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_powershell_exe)
  - [https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/set-clipboard](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/set-clipboard)
  - [https://docs.rs/windows-sys/latest/windows_sys/Win32/System/DataExchange/fn.SetClipboardData.html](https://docs.rs/windows-sys/latest/windows_sys/Win32/System/DataExchange/fn.SetClipboardData.html)
- Notes:
  - `Copy File` on Windows now writes a real `CF_HDROP` payload with Win32 `SetClipboardData`.
  - Payload is built as a UTF-16 multi-string file list with `DROPFILES` header.
  - `Copy Path` remains text clipboard via `clip`.
- Risks/tradeoffs:
  - Includes `unsafe` Win32 interop in a narrow, platform-gated path that must remain well-tested and documented.

## `winresource` (0.1.26, Windows build dependency)

- Purpose: Embed Windows executable icon and version metadata at compile time.
- Why chosen: Small focused crate that integrates with Cargo build scripts and standard Windows resource workflows.
- Alternatives considered:
  - Post-build resource editing in CI: extra toolchain complexity and less deterministic local builds.
  - Leaving EXE metadata/icon unset: weak platform polish and less recognizable desktop executable.
- Official docs consulted:
  - [https://docs.rs/winresource/latest/winresource/](https://docs.rs/winresource/latest/winresource/)
- Notes:
  - Used in `crates/librapix-app/build.rs` and gated to Windows builds only.
  - Embeds `assets/logo/index/icon.ico` and `LibraPix` product metadata into `librapix-app.exe`.
- Risks/tradeoffs:
  - Adds a Windows-only build-time dependency surface.

## Desktop distribution tools (build-time only)

- Inno Setup compiles the Windows per-user installer. The recipe targets the
  runner-provided Inno Setup 6/7 command-line compiler instead of adding a Rust
  installer framework. Runner tool versions are logged; the compatible 6-series
  runner tool is retained to match PixelCraft's maintained installer approach.
  No compiler is bundled into the application. MSI/WiX and NSIS were considered;
  Inno matches the requested reference and straightforward per-user upgrades.
- Linux packaging uses native `dpkg-deb`/`dpkg-shlibdeps`, RPM tooling, tar/gzip,
  desktop-file-utils, and AppImage tooling. No Lua/WebP packaging dependency is
  inherited from PixelCraft. System graphics/window libraries are distinct from
  the optional external ffmpeg/ffprobe tools.
- GitHub Actions checkout/upload/download artifact actions use the current
  major lines verified through their official repositories for this workstream.
  Manual runs produce artifacts only; actual releases are uploaded only after
  both platform verification jobs succeed.
- Official references consulted:
  - https://jrsoftware.org/ishelp/topic_setup_appid.htm
  - https://jrsoftware.org/ishelp/topic_setup_privilegesrequired.htm
  - https://jrsoftware.org/ishelp/topic_setup_defaultdirname.htm
  - https://jrsoftware.org/inno-setup/documentation/topic_predefinedvars.htm
  - https://jrsoftware.org/ishelp/topic_encodever.htm
  - https://www.debian.org/doc/debian-policy/ch-controlfields.html
  - https://rpm.org/docs/4.20.x/manual/spec.html
  - https://docs.appimage.org/packaging-guide/from-source/native-binaries.html
  - https://github.com/actions/checkout
  - https://github.com/actions/upload-artifact
  - https://github.com/actions/download-artifact
- Limits: unsigned Windows packages can trigger reputation warnings. Native
  Linux dependencies reflect a build baseline, not every distribution. Neither
  format installs video tools, changes source media, or deletes per-user data.
