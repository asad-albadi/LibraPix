# Changelog

All notable changes to this project are documented in this file.

## [Unreleased]

## [0.7.1] - 2026-11-29

### Docs
- Reworked the README into a product-first presentation with centered INDEX branding, badges, quick links, a screenshot hero, feature cards, release-download guidance, and expandable developer details.

### Added
- Added a Windows per-user Setup installer alongside the standalone executable, plus Linux AppImage, DEB, RPM and tarball build/verification scripts, platform checksums and artifact-only manual Actions builds. Release publication is gated on both platform jobs; existing published assets are not replaced.
- Documented packaging ownership, user-data preservation, external video tools, platform scope, and validation boundaries in ADR 0026 and the packaging guide.

### Fixed
- Validate Inno Setup's engine version in its preprocessor rather than relying on missing executable version metadata.
- Kept case-insensitive tag ordering compatible with current stable Clippy and made installer safety-contract assertions robust to PowerShell's colored, wrapped CI output.

## [0.7.0] - 2026-11-11

### Added
- Centralized app-local UI tokens, styles, reusable components, presentation patterns, and focused product views, documented in ADR 0025.
- Independently collapsible panes with persisted preferences: a global-actions Libraries rail and centered, rotated Details edge.
- INDEX brand assets with theme-aware logo/wordmark, Windows/macOS/Linux icon derivatives, and an updated native 1920 x 1080 README screenshot.
- Localized hover explanations for icon-only remove actions and regression tests for layout, input, rendering, and theme contrast.

### Changed
- Refined media-first neutral surfaces, dialogs, Settings, About, navigation, and the timeline year rail while retaining deterministic tag/rule colors.
- Content-sized dialogs reserve stable header/footer actions and keep overflowing content scrollable.
- Make Short uses one stage line with a generation-active indeterminate animation; detailed failures remain scrollable. Existing generation and cancellation behavior is preserved.
- Product composition is separated from state, message handling, persistence, and background orchestration; source media remains read-only and media rendering stays viewport-bounded.

### Fixed
- Preserved Settings button press state through dialog relayout near responsive breakpoints by isolating measurement from the persistent live widget tree.
- Restored complete long library/filter labels and non-overlapping clickable regions.
- Improved inline error and Smooth-warning contrast in both themes.
- Preserved media scroll state when shell notices appear or are dismissed.
- Standardized header/About brand proportions, alignment, and clear space without stretching artwork.

### Docs
- Updated UI architecture, pane persistence/message flow, branding guidance, dependency notes, troubleshooting, and the code knowledge base.
- Recorded confirmed migration issues and their fixes; native Linux, Rust 1.85 toolchain, and exhaustive platform visual validation are not claimed.

## Development history through 0.6.0

The following entries are retained from the previous release's cumulative
unreleased log. They describe earlier work, not new 0.7.0 functionality.

### Docs
- Added ADR `0023` (themeable design system: semantic palette + Light/Dark/System) and ADR `0024` (unified Library surface) documenting the visual-overhaul branch decisions.
- Updated `docs/architecture/ui.md` for the semantic `Palette`/`palette(theme)` token layer, Light/Dark/System theming, soft elevation, glass dialogs, the centralized `render_dialog_frame`, styled scrollbars, and the in-app theme toggle.
- Updated `docs/architecture/projections.md` to describe the single canonical timeline projection that feeds both the flat grid and the grouped timeline.
- Documented the `dark-light` dependency in `docs/DEPENDENCIES.md` and the Windows copy-path UI-freeze fix in `docs/TROUBLESHOOTING.md`.
- Rewrote the root `README.md` to reflect the current workspace architecture, implemented feature set, runtime/storage flow, platform packaging status, and practical usage/development guidance.
- Added `docs/architecture/issue-12-runtime-optimization-summary.md` as the final consolidated explanation for the runtime-optimization work on `feat/catalog-first-architecture`.
- Reconciled `message-flow`, `media-ui`, `thumbnails`, `catalog-first-architecture`, and `TROUBLESHOOTING` so they describe the final startup, projection, rendering, thumbnail, and thumb-drag model consistently.
- Removed superseded issue-12 audit/checklist docs that only preserved intermediate investigation steps instead of the final architecture story.
- Added `docs/AGENT_KNOWLEDGE_BASE.md` as a single comprehensive, code-verified project knowledge base for future engineering agents, and linked it from `docs/README.md`.
- Added the catalog-first architecture plan and ADR for the long-lived branch foundation.
- Updated media-UI documentation to clarify that runtime activity status is shown in the sidebar footer rather than duplicated in the header.
- Added ADR `0022` for the `librapix-video-tools` subsystem and documented Make Short architecture boundaries/config/dependency updates.

### Added
- Real Light theme and OS-following System theme alongside the existing Dark theme, selected via a semantic `Palette` resolved by `palette(theme)` (replaces the 16 hardcoded dark-only color constants). System appearance is detected via the `dark-light` crate and cached/throttled off the render path.
- In-app theme toggle (System / Light / Dark) in Settings → Appearance, persisted to config (`config.theme`).
- Theme-aware UI icons (white on dark, black on light) and theme-aware text-style helpers; icon-size tokens (`ICON_XS`..`ICON_XL`) and a second Light chip palette.
- Soft elevation tokens (`elevation_low/med/high`) applied to cards (resting + raised-on-hover + selected), the segmented control, scrubber panel, and dialogs.
- Translucent "glass" dialog surface (gradient + edge highlight + drop shadow) shared by all modals through a centralized `render_dialog_frame`.
- Selection checkmark badge on the selected gallery tile and a top scrim over thumbnails so overlaid badges stay legible.
- Thin, rounded, translucent overlay scrollbars across the gallery, sidebar, details pane, dialogs, and diagnostics list.
- OS window/taskbar icon set from the brand logo.
- Migration `0009_catalog_first_foundation.sql` with:
  - `media_catalog` for normalized browse/search/timeline facts
  - `derived_artifacts` for named thumbnail variant readiness
- Debug runtime automation via `LIBRAPIX_AUTOMATION_SCRIPT` for deterministic Windows validation of route switches, filter changes, and first-open detail interactions against the real executable and large-library state.
- Storage APIs for catalog materialization and derived-artifact lookup.
- GitHub release update-check flow in `librapix-app` using GitHub latest-release endpoint (`/releases/latest`) with explicit state model: `Unknown`, `Checking`, `UpToDate`, `UpdateAvailable { version, url }`, `Failed`.
- Header update-status chip with click behavior:
  - opens latest release page when a newer release is available
  - otherwise triggers manual re-check (rate-limited to once every 5 minutes)
- Periodic in-session update re-check scheduling (24-hour interval) for long-running app sessions.
- Startup update check scheduled after first render and run non-blocking alongside existing background tasks.
- Reusable managed-chip UI system for tags and ignore rules with centralized styling in `ui.rs`.
- Deterministic string-to-palette chip coloring for stable, tasteful dark-theme tag/rule visualization.
- Edit flows for chip-managed tags and ignore rules (Library dialog, Details pane, Settings).
- Storage APIs for chip workflows: media-tag listing and ignore-rule deletion by id.
- Settings dialog: indexing, ignore rules, min file size, and diagnostics moved from sidebar into a structured Settings panel (opened via header Settings button).
- Library display names: user-defined display name per library/root, shown in sidebar and filter chips; fallback to directory name when unset.
- Library filter: filter media by library/root in the filter dialog; uses display names when available.
- Timeline date header count chips: image and video counts beside each date/group header in Timeline view.
- Toggle for manual folder path field: path input hidden by default; "Show path field" / "Hide path field" toggles visibility.
- Header About action and in-app About dialog with project/creator context.
- Unified Add/Edit Library dialog for browse-first path selection, display-name editing, root-level tag management, and batch add flow.
- Explicit `Edit` action per library row in the sidebar.
- Dedicated Library Statistics dialog per root/library with persisted summary/indexing metrics.
- Sidebar `Stats` action per library row to open the Library Statistics dialog quickly.
- New crate `librapix-video-tools` with script-parity video-short generation logic:
  - validation (ffmpeg/ffprobe/input/speed/clean exclusivity/output writability)
  - ffprobe duration probing
  - crop/effect/fade/speed audio/video filter construction
  - ffmpeg argument construction and process execution
- Video-only `Make Short` details action with a dedicated dialog for script options:
  - output path
  - effects (`clean`, `enhanced`, `cinematic`, `night`, `scenic`, `smooth`)
  - crop position (`center`, `left`, `right`)
  - fade toggle
  - speed, CRF, preset (`fast`, `medium`, `slow`)
- Dialog hover-help/tooltips per selectable option and a red smooth-effect warning indicator.
- Background staged generation flow for Make Short (`Preparing`, `Probing`, `Building filters`, `Generating`, `Finalizing`) with non-blocking UI.
- Dialog result states for Make Short success/failure, including open-file/open-folder follow-up actions.
- Config setting `video_tools.default_shorts_output_dir` and Settings UI controls for default shorts output directory.
- Targeted tests for video-tools validation/path/filter/audio/args logic and app-side helpers for video-only button visibility and smooth warning state.

### Removed
- Removed `packaging/windows/` scripts and packaging README from the repository.

### Changed
- Gallery and Timeline are now one **Library** surface: a single sidebar entry plus a segmented Grid | Timeline toggle in the content header (reusing the existing `OpenGallery`/`OpenTimeline` messages). Projection now runs a single canonical `project_timeline` pass; the flat grid is the same date-bucketed feed with headers stripped (the duplicate `project_gallery` pass was removed). Layout caches, virtualization, drag width-freeze, and the startup snapshot fast-path are preserved.
- All visual presentation is now theme-driven through `palette(theme)`; the `System` theme follows the OS instead of mapping to a fixed dark theme.
- All modal dialogs render through one shared glass frame and size to their own content up to per-dialog caps (consistent look/feel; short dialogs hug content, tall ones scroll).
- Window title corrected to brand casing `LibraPix`; header/about logo kept as the consistent brand-blue SVG across themes (UI icons still swap per theme).
- Sidebar footer status presentation was corrected to match native sidebar section styling: removed the boxed/card container, renamed the sidebar footer heading to `STATUS`, kept the update chip at the top of the section, and tightened spacing for a flatter, cleaner integration with Browse/Library sections.
- Sidebar footer status UI is now a unified system-status panel: the update-status chip moved from the header into the bottom-left sidebar footer above runtime activity/progress, spacing/typography were tightened for clearer hierarchy, metrics were compacted into a single secondary line, and long error text is now compact with hover-to-view-full details.
- Startup now uses a bounded gallery snapshot (`projection_snapshots.version = 2`), an explicit ready-enough boundary, current-surface-first startup projection, and a non-blocking unchanged-launch gallery continuation instead of treating startup like a full-library preload.
- Large gallery, timeline, and search surfaces now render through viewport-bounded windows; Timeline also virtualizes rows inside intersecting date groups and logs real group/row visibility through the runtime diagnostics.
- Post-startup route, filter, search, and filesystem refreshes now rebuild only the active surface immediately, while first-open details reuse existing detail/browse artifacts instead of synchronously generating `detail-800`.
- Startup and runtime thumbnail policy now performs projection-time exact/fallback reuse, records named ready/failed variants, keeps thumbnail batches outside the startup-ready boundary, and cancels queued work when later projection or reconcile requests take priority.
- Background thumbnail runtime now separates image and video policy, defers visible videos into slower catch-up, throttles video batches to one item, applies runtime backoff/session disable on repeated failures, and logs rich ffmpeg failure context.
- Periodic coordinator ticks now use `iced::time::every` on the Iced tokio backend, and thumbnail logs now record worker-complete -> dispatch-to-UI -> message-received -> apply timing so handoff delays remain measurable.
- Scrollbar-thumb drag now uses an explicit preview/settle lifecycle with layout-cache reuse, latest-only pending targets, frozen drag-time width and effective `max_y`, adaptive settle behavior, and one exact final viewport apply.
- Background browse/search/timeline preparation now reads normalized catalog rows instead of rebuilding those surfaces directly from source-fact joins, while Timeline projections consume persisted day/month/year keys with timestamp fallback compatibility.
- The header no longer duplicates runtime activity text; that status now lives only in the left sidebar footer activity panel.
- About dialog now shows the current app version from package metadata.
- Header now includes an update-status chip (`Checking...`, `Up to date`, `New release`) with subtle fallback behavior on failed checks.
- Startup restore flow now batches background indexing/projection restore with update-check scheduling while keeping UI responsive.
- Edit Library tags now render as structured colored chips with inline add/edit/remove controls.
- Details tag UX now renders inherited and manual tags as colored chips with clear separation and chip-level remove/edit affordances.
- Settings ignore rules now render as structured colored chips with explicit add/edit/remove and enable/disable actions.
- Sidebar simplified: browse nav, library roots, and auto-tags only; operational controls moved to Settings.
- Media-pane stat label changed from "Shown" to "Total".
- Header branding refined: removed "- Media Library" subtitle; "Libra" and "Pix" spacing tightened for unified product word.
- Migration `0007_source_root_display_name.sql` adds optional `display_name` column to `source_roots`.
- Migration `0008_source_root_statistics.sql` adds persisted per-root statistics maintained during indexing.
- Settings dialog and Details pane now reserve scrollbar gutter spacing to prevent overlap with controls/content.
- Header logo now uses SVG (`assets/logo/blue/logo-blue.svg`) instead of PNG for crisp scaling at any size.
- UI icons resized from 512×512 to 32×32 (Lanczos) to eliminate antialiasing artifacts when displayed at 16–20px.
- Windows GUI builds for `librapix-app` now use the `windows` subsystem in the binary entrypoint, preventing an extra console window from opening at startup.
- Windows video thumbnail extraction now launches `ffmpeg.exe` with `CREATE_NO_WINDOW`, preventing terminal window flicker during startup indexing and filesystem-triggered refreshes.
- Windows open-file/open-folder media actions now use `opener::open` instead of `cmd /C start`, removing command-window flicker and reducing launch delay when opening media.
- Details action label changed from `Show in Folder` to `Open Folder` for consistent button sizing in the details actions row.
- Filters dialog chips now wrap to additional lines instead of horizontal overflow scrolling for Type, Extension, Library, and Tags sections.
- Library add/edit/remove/deactivate/reactivate operations now synchronize source roots to config from storage, so removed roots stay removed and deactivated roots remain deactivated after restart.
- Startup root import from config now runs only when storage has no roots, preventing stale config from reactivating previously deactivated roots.
- Modal dialogs now close on backdrop/outside click and explicitly consume inside-clicks so interactions do not pass through to underlying app content.
- Release workflow now embeds real app icons in macOS DMG bundles (`icon.icns`) and Linux AppImage artifacts (`icon-256.png`) instead of a placeholder icon.
- Release packaging metadata now uses canonical product naming (`LibraPix`) for generated macOS/Linux app entries.
- Windows builds now embed `LibraPix` icon/resource metadata into the EXE via crate build script.
- UI branding and icon assets are now embedded directly into the app binary using `include_bytes!`, removing runtime dependency on external asset folders.
- Windows EXE and Linux AppImage release artifacts now render in-app icons/logo without companion asset packages.
- Fixed startup responsiveness regression after embedded-asset migration by caching image/SVG handles in static lazy storage instead of rebuilding handles in render paths.
- New-file detected dialog now uses the same content-sized modal behavior as other dialogs, removing extra bottom gap below actions.

### Fixed
- Copy Path no longer freezes the whole app on Windows. It previously spawned `clip.exe` and blocked on `child.wait()` inside `update()` (the UI thread); it now writes the clipboard directly via the native `SetClipboardData(CF_UNICODETEXT)` API (same flow as Copy File), returning instantly.
- Make Short ffmpeg generation now drains `stderr` while the process is active, preventing long-running encodes from hanging when progress logs fill the pipe.
- Canceling Make Short generation now removes only newly-created partial outputs and preserves pre-existing files at the selected target path.
- `librapix-video-tools` now compiles cleanly under strict clippy settings on non-Windows targets by making Windows-only background command configuration explicitly conditional.
- Newly discovered media opened from the filesystem-watch announcement dialog now shows an intentional animated loading placeholder while its preview is still being prepared, instead of appearing blank or broken.
- Timeline no longer hangs or heavily stalls when scrolling through very large date buckets; an intersecting group no longer forces the UI thread to build every row in that group.
- Timeline large-surface logs now report the real total row count instead of echoing the visible-row count, fixing misleading render-window evidence during Timeline investigations.
- Post-ready background thumbnail failures no longer aggressively retry the same known-bad items on later projection generations in the same session.
- Failing Windows video thumbnail work no longer stays opaque; logs now show the real ffmpeg failure path needed to debug startup and post-ready lag.
- Video thumbnail startup now resolves `ffmpeg` from `PATH` before falling back to a same-named file in the current working directory, avoiding false session-wide disablement when the launch directory contains an unrelated `ffmpeg` file.
- Catalog materialization now preserves literal commas inside tag names instead of splitting them into multiple tags during `media_catalog` refresh/readback.

### Added
- Branding integration: blue logo in app header, GitHub link button, asset-based icons throughout UI.
- `assets` module for centralized asset path resolution.
- `docs/branding.md` documenting canonical brand, logo variants, and icon usage.
- MIT `LICENSE` file.
- `opener` crate for opening GitHub URL from header.
- Diagnostics panel in sidebar showing roots count, indexed media count, gallery/timeline item counts, filter state, and browse status for debugging.
- Event log in diagnostics panel: all processed messages (user actions, system events) are logged with timestamps for visibility into app behavior.
- Introduced a workspace layout with `librapix-app`, `librapix-core`, and `librapix-i18n`.
- Added initial architecture documentation set under `docs/architecture/`.
- Added roadmap documentation for MVP and future phases.
- Added ADR `0001` covering workspace boundaries and dependency direction.
- Added an i18n-ready app shell where user-facing text is key-based.
- Added `librapix-config` crate with typed config schema, TOML persistence, validation, and path normalization.
- Added `librapix-storage` crate with SQLite connection handling, migration tracking, and source-root persistence API.
- Added baseline SQLite migration `0001_baseline.sql` with `source_roots`, `app_settings`, and `ignore_rules`.
- Added `docs/architecture/config.md` and a phase checklist for config/storage foundation.
- Added ADR `0002` (config/path policy) and ADR `0003` (SQLite migration baseline).
- Added ADR `0004` defining source-root lifecycle reconciliation policy.
- Added storage migrations:
  - `0002_source_root_lifecycle.sql`
  - `0003_indexed_media_baseline.sql`
- Added `librapix-indexer` crate with scan roots pipeline, media candidate generation, and ignore engine tests.
- Added ADR `0005` for indexing + ignore-rule baseline.
- Added metadata extraction baseline for indexed media (size, modified time, image dimensions where supported).
- Added `docs/architecture/metadata.md`.
- Added ADR `0006` for metadata extraction, incremental indexing policy, and read-model baseline.
- Added tag-readiness baseline tables (`tags`, `media_tags`) and read-model queries.
- Added `librapix-search` crate with replaceable search contracts and baseline fuzzy ranking strategy.
- Added `librapix-projections` crate for timeline and gallery read projections.
- Added `librapix-thumbnails` crate for deterministic image thumbnail cache generation.
- Added media-details action baseline (load metadata, open file/folder, copy path).
- Added projection-level timeline anchor model (`TimelineAnchor`) with normalized positions for fast date navigation.
- Added Timeline-mode fast scrubber UI (right-side control) with drag/click navigation and year markers.
- Added floating timeline date chip while scrubbing to show active anchor label.
- Added third browse filter axis for tags with selectable tag chips derived from indexed read-model tags.
- Added media card corner badges for fast image/video identification.
- Added compact card metadata row (`kind · size · dimensions`) with padded layout to avoid clipping.
- Added details action to copy the selected media file object (not only path text).
- Added in-app new-file announcement card for filesystem-triggered live refresh, with quick actions (view/open/copy file/dismiss).
- Added modal in-app new-file dialog overlay with preview thumbnail, metadata, and quick actions (view/open/copy file/dismiss).
- Added keyboard shortcuts for copy actions: `Cmd/Ctrl+C` (copy file) and `Cmd/Ctrl+Shift+C` (copy path), wired through ignored key-event subscription.
- Added Windows packaging/signing baseline under `packaging/windows/`:
  - MSIX manifest template with publisher identity `CN=Asad`
  - scripts for dev cert creation, EXE signing, and MSIX pack+sign

### Changed
- Header now displays blue logo icon, GitHub link button, and product name with accent styling.
- Media card badges now use asset icons (type-image, type-video) instead of Unicode symbols.
- Sidebar nav (Gallery, Timeline), Index Library, Refresh, and details actions now use asset icons.
- Filter row now includes filter icon. New-file dialog actions use icons.
- README rewritten with logo, screenshot, features, build instructions, and license section.
- docs/architecture/ui.md updated with header branding details.
- Added live filesystem watch subscription over active roots using `notify`.
- Auto-refresh now reacts to create/modify/remove file events without manual index/refresh.
- Replaced blocking watcher channel receive with async channel delivery in Iced subscription worker.
- Added roadmap checklist for GitHub release update-checker milestone and reconciled architecture/action docs for chip interaction policy.
- Release workflow packaging now outputs versioned asset filenames for active platform artifacts (for example `librapix-0.2.1-windows.exe`, `librapix-0.2.1-macos-apple-silicon.dmg`, `librapix-0.2.1-linux.AppImage`).
- App now auto-indexes and loads gallery/timeline on startup from persisted state.
- App now auto-indexes and refreshes gallery after adding a library root.
- Gallery now refreshes after removing a library root.
- Library root management now supports a native folder picker dialog (Browse button).
- Manual path input remains as a secondary/advanced flow below the Browse button.
- Double-clicking a media item in gallery or timeline opens it in the OS default external app.
- Single-click remains selection-focused; double-click is open-focused.
- File sizes in details panel now display as human-readable values (KB, MB, GB).
- Dates in details panel now display as human-readable local timestamps.
- Dimensions in details panel now display as formatted width × height.
- Details metadata now uses labeled key-value pairs (Type, Size, Modified, Dimensions, Path).
- Gallery card subtitles now show media kind and formatted file size.
- Gallery projection row lookup consolidated to single pass per item.
- Activity status indicator shows in the header during indexing and restore operations.
- Added centralized formatting module with format_file_size, format_timestamp, and format_dimensions helpers.
- Added new i18n keys for folder picker, activity status, and metadata labels.
- Timeline pane scroll is now wired with a stable scrollable `Id` and programmatic jumps via Iced widget operations (`scroll_to` + `snap_to` fallback).
- Timeline scrubber state now stays synchronized with viewport scroll events and nearest anchor mapping.
- Timeline scrubber mapping now uses structure-weighted anchor positions plus continuous viewport-aligned scroll targeting (`scroll_to` with `snap_to` fallback).
- Details-pane action buttons now use responsive layout so the final action is never clipped in narrow widths.
- Media-pane header now shows consistent `Shown`, `Images`, and `Videos` counts derived from the active browse/search result source.
- Search input border radius now matches the standard control radius used by the rest of the design system.
- Search/galleries/timeline now all consume the same tag-filter state alongside media-kind and extension filters.
- Redesigned UI with Fluent-inspired design system: comprehensive color palette, spacing scale, typography hierarchy, and component styles.
- Gallery now renders as a thumbnail-first card grid with selection states instead of a vertical list.
- Timeline renders with styled group headers and selectable media rows.
- Header now features a centered pill-shaped search bar with Fluent-style spacing.
- Sidebar now uses sectioned navigation with root status dot indicators.
- Details panel now uses clear sections separated by dividers with structured action layout.
- i18n strings updated to product-oriented language throughout.
- Gallery projection limit increased from 20 to 60 for richer browsing.
- BrowseItem subtitles simplified to user-facing format.
- Migrated from a single-crate starter to a multi-crate workspace.
- Declared MSRV `1.85` in workspace metadata and repository docs.
- App bootstrap now loads persisted config, opens storage, and syncs configured source roots.
- Storage now tracks root lifecycle states (`active`, `unavailable`, `deactivated`) and supports availability reconciliation.
- App orchestration now supports explicit root management flows (add, update, deactivate/reactivate, remove, refresh, select).
- App now runs an indexing baseline flow against persisted roots and stores candidates in `indexed_media`.
- Ignore rules are now centrally evaluated through the indexer engine.
- Indexing now applies incremental change detection (`new` / `changed` / `unchanged`) and marks missing files without destructive deletion.
- App can run storage read-model queries over indexed media and tags for verification-focused UI output.
- Search queries now run through the dedicated search subsystem instead of UI-owned matching logic.
- Timeline projections now group by indexed modified timestamp using day/month/year buckets.
- Gallery projections now support baseline filtering/sorting over read-model rows.
- Indexing now generates/reuses image thumbnails in app-owned cache with per-run status reporting.
- Storage read-model APIs now include media-by-id lookup and tag attach/detach by tag name.
- App orchestration now supports app-tag/game-tag attachment and media action workflows by selected media id.
- Gallery and timeline routes now render projection-specific panels instead of mixed debug output.
- App now supports enabling/disabling global ignore rules from UI and shows current rule status.
- App browsing now supports direct media selection from search/gallery/timeline route panels.
- Added explicit empty/loading/status messaging for roots, indexing, search, gallery, and timeline flows.
- Added media type filter (All / Images / Videos) as filter chips in the media pane toolbar.
- Added file extension filter (PNG, JPG, GIF, WEBP, MP4, MOV, etc.) as filter chips below the type filter.
- Filters apply to gallery, timeline, and search results simultaneously.
- Added size-based file exclusion during indexing via `ScanOptions.min_file_size_bytes`.
- Min file size is configurable from the sidebar with a KB input and Apply button.
- Gallery and detail preview thumbnail sizes increased to 400px and 800px for HiDPI clarity.
- MVP roadmap and README now reflect a complete usable baseline.
- Remaining MVP checklist now tracks completion of selection UX, state hardening, and final reconciliation.
- Added UI redesign checklist and app-shell/design-token architecture baseline.
- Redesigned app into header/sidebar/main/details shell with thumbnail-first gallery and visual timeline entries.
- Refined details pane into explicit preview, metadata, tags, and actions sections with consistent interaction layout.
- Updated architecture/roadmap docs to include UI shell, visual browsing, and redesign completion tracking.

### Added
- Root-level automatic tag assignment: tags can be assigned to a library root and automatically applied to all media under that root during indexing.
- Migration `0006_source_root_tags.sql` with `source_root_tags` table.
- Storage functions: `upsert_source_root_tag`, `remove_source_root_tag`, `list_source_root_tags`, `ensure_root_tags_exist`, `apply_root_auto_tags`.
- Auto-tag UI section in sidebar when a root is selected.
- i18n keys for auto-tag UI labels.

### Fixed
- Existing thumbnails are now reused earlier at startup even when the exact browse-tier artifact row is missing, as long as a deterministic on-disk browse thumbnail or a compatible detail-tier fallback exists.
- Startup-ready no longer waits for startup-priority thumbnail batches; visible cards can render with reused thumbnails or placeholders while thumbnail work continues in background.
- `Loading library snapshot` no longer deserializes and reapplies a full gallery+timeline browse snapshot before the app can continue startup.
- Existing incompatible broad startup snapshots are now discarded and rebuilt instead of being eagerly rehydrated on the new startup path.
- Stale delayed startup-reconcile ticks no longer trigger duplicate scan/projection passes after the app has already reached ready-enough state.
- Existing real databases from the older runtime line now receive catalog/artifact tables through compatibility migrations, preventing silent empty startup projections on the catalog-first branch.
- Startup activity text/loading indicators are restored on the catalog-first branch and now remain visible until snapshot, reconcile, projection, and thumbnail work actually settle.
- Startup no longer waits for the full browse-tier thumbnail backlog before returning to a real ready-enough state.
- Catalog-backed startup/projection failures no longer disappear behind `unwrap_or_default()` in the runtime path; errors now feed the structured activity state instead of silently clearing to idle.
- Media-pane vertical scrollbar no longer overlays gallery/timeline cards; it now uses embedded scrollbar spacing so content width reserves a dedicated scrollbar gutter.
- Timeline scrubber no longer snaps sideways on first click; scrub mode now keeps slider lane width stable and positions the date chip from the continuous scrub value.
- Windows `Copy File` now writes an actual Explorer-compatible file-drop clipboard payload (native `CF_HDROP` via Win32 `SetClipboardData`) instead of PowerShell-based clipboard indirection.
- New-file announcement modal now renders as a centered, constrained dialog (max width/height with scrollable body) instead of stretching with window height.
- Large projection/search refresh operations (`RunSearchQuery`, route refresh buttons, and filter changes) no longer run synchronously on the UI thread; they now execute in background task mode to prevent hangs on large libraries.
- "All" filter now truly includes both images and videos by removing hidden browse truncation layers; no implicit image-only behavior remains in `All`.
- Timeline grouping now respects local timezone day boundaries, fixing newly added files appearing under the previous day around UTC/local midnight offsets.
- Timeline scrubber year labels now render at anchor-aligned positions, and scrub/viewport sync uses a single continuous mapping model to remove sticky/jumpy behavior.
- New-file announcement UX moved from inline card injection to a modal dialog to avoid layout interference with timeline/gallery content.
- Top Refresh-adjacent stats are now consistent with active filter/search state instead of route-only item counts.
- Removed hidden app-side search truncation (`limit: 20`); search results now return the complete matching set for the current read-model snapshot.
- Multi-root aggregation now consumes full read-model datasets for browse/index/search hydration via unbounded storage reads, avoiding silent root/media loss from hard SQL limits.
- Read-model query ordering changed from `ORDER BY absolute_path ASC` to `ORDER BY modified_unix_seconds DESC, absolute_path ASC` so gallery/timeline show most-recent-first across all roots instead of filling the limit with alphabetically-first paths (which favored one or two libraries).
- Video thumbnails on Windows: use `ffmpeg.exe` explicitly and normalize paths to forward slashes for ffmpeg subprocess compatibility.
- Extension filter chips for "All" type now include mkv and webm; video type includes avi.
- Roots added via UI are now persisted to config file so they survive restarts and bootstrap correctly.
- Startup no longer blocks the UI ("Not Responding" on Windows) while indexing/thumbnails run; all heavy work now executes via `Task::perform` on a background thread, keeping the UI interactive immediately.
- Gallery and timeline now aggregate all active libraries without hidden item caps in rendering (`take(120)` and `min(200)` removed).
- All valid media across registered roots are now indexed and displayed; thumbnail generation, projections, and search hydration use full read-model input instead of capped slices.
- `FilesystemChanged`, `RunIndexing`, `ApplyMinFileSize`, `AddRoot`, and auto-tag operations now run indexing/projections asynchronously instead of blocking the UI thread.
- Dimensions now show correctly for files that were initially indexed before dimension extraction was implemented; indexer re-extracts dimensions for unchanged images missing width/height in the database.
- Media selection lag on first click eliminated by pre-caching detail-size thumbnail paths during projection builds instead of resolving them synchronously on click.
- Thumbnails now use Lanczos3 resampling instead of nearest-neighbor for substantially sharper results.
- Thumbnail cache key now includes the requested size, preventing gallery and detail views from sharing a single low-resolution cached file.
- Refresh button and item count in the media pane are no longer hidden behind the scrollbar; the toolbar is now outside the scrollable region.
- Dimensions now display correctly in the details panel; storage no longer overwrites existing dimensions with NULL for unchanged files.
- Media selection lag reduced by caching read-model data alongside browse items, avoiding per-click storage roundtrips.

### Changed (Media-View Architecture Milestone)
- Gallery and timeline now share a centralized media-view architecture with unified card rendering, thumbnail resolution, and justified row layout.
- Gallery rendering replaced with a Google-Photos-style adaptive justified layout using Iced `responsive` widget; images maintain aspect ratios, rows adapt to available width.
- Timeline rendering redesigned to show date-grouped justified mini-grids using the same card and layout primitives as gallery.
- Search results rendering unified to use the same justified layout as gallery.
- Header branding improved: "Libra" + "Pix" split with accent color on "Pix" and subtle "Media Library" subtitle.
- Minimum file size exclusion moved from Indexing sidebar section to Exclusions/Ignores section where it conceptually belongs.
- Video thumbnails are now generated via `ffmpeg` during indexing and displayed in gallery, timeline, search, and details views.
- Gallery/timeline rendering no longer applies hard item-count limits.
- Gallery gap reduced from 6px to 4px for tighter justified grid.
- Browse items now carry `aspect_ratio` for justified row computation.

### Docs
- Added checklist `docs/roadmap/scrollbar-scrubber-correctness-checklist.md` for the media-scrollbar and timeline-scrubber follow-up fixes.
- Updated architecture docs (`ui.md`, `media-ui.md`, `message-flow.md`) and troubleshooting notes with the scrollbar-overlap and scrubber first-click root-cause fixes.
- Added ADR `0014` for filtering, exclusion, and thumbnail quality decisions.
- Added ADR `0015` for media-view architecture, justified layout, and video thumbnail decisions.
- Added ADR `0018` for projection-driven timeline scrubber architecture.
- Updated ADR `0018` with structure-weighted anchor positioning, aligned year-marker placement, continuous scrub mapping, and local-day grouping follow-up decisions.
- Added ADR `0019` for Windows signing/publisher baseline.
- Added Windows signing/distribution guide and script usage documentation.
- Updated architecture docs for UI/media-view/projections/search/actions/message-flow with tag filtering, card metadata/icon design, file-copy action, and live new-file announcement behavior.
- Updated architecture and troubleshooting docs for Windows file-drop clipboard behavior, centered announcement dialog constraints, and projection/search background task execution.
- Added checklist `docs/roadmap/windows-copy-dialog-background-checklist.md` for this platform/correctness milestone.
- Added checklist `docs/roadmap/windows-copy-timeline-scrubber-correctness-checklist.md` for this follow-up bugfix milestone.
- Added product-updates milestone checklist for tag filter, card metadata polish, copy-file action, announcement flow, search cap fix, and Windows signing setup.
- Added timeline follow-up correctness checklist for scrubber stability, modal announcement UX, copy shortcuts, responsive details actions, stats consistency, and regrouping correctness.
- Added quality milestone checklist.
- Added timeline scrubber milestone checklist.
- Updated architecture docs for thumbnails, UI, indexing, and search.
- Established baseline documentation for dependencies, troubleshooting, architecture, and repository map.
- Recorded dependency decisions for `serde`, `toml`, `directories`, and `rusqlite`.
- Recorded dependency decisions for `globset` and `walkdir`.
- Recorded dependency decisions for `imagesize`.
- Recorded dependency decisions for `strsim`.
- Recorded dependency decisions for `chrono`.
- Recorded dependency decisions for `image` and `sha2`.
- Recorded dependency decision for `rfd` (native file dialog).
- Added ADR `0013` for interaction milestone architecture decisions.
- Added interaction milestone checklist.
