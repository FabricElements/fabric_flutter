## [Unreleased]

### Added

* **Configurable fallback file name for name-less drops.** `DropRegion` and
  `ManagedDropZone` accept a `fallbackName` (default `file`) that names a file
  rebuilt from a nameless string item — on iOS a dragged `.csv` or `.vcf`
  arrives as text with no name. Rebuilt names are now
  `<fallbackName>-<yyyy-MM-dd>.<ext>` instead of the fixed `contacts.csv` /
  `contact.vcf`, so a surface can label them by what it accepts (`contacts`,
  `media`) and repeated imports stay distinguishable by date. Real file names
  are unaffected, and the web implementation accepts the parameter for API
  parity while continuing to use the browser's `File.name`.

* **Client-side HEIC/HEIF photo conversion in the drop zone.** Dropped or
  picked HEIC/HEIF photos are now converted to JPEG before upload instead of
  being rejected. On native platforms the conversion decodes the container
  through the Flutter engine's platform image codec — ImageIO on iOS, the
  platform bitmap decoder on Android where available — and re-encodes the
  decoded pixels as JPEG off the UI thread, so the conversion cannot block
  rendering. On the web the existing browser-decoder conversion continues to
  run and now carries the same deadline. Every conversion path resolves: a
  platform that cannot decode the container, a decode that fails, or a
  conversion that exceeds its deadline is reported as a conversion failure
  and the drop zone shows its localized warning — the pipeline never throws
  to the caller and never leaves a drop unresolved. `StateDropZone` exposes
  a `converting` flag so UIs can render a non-blocking progress affordance
  while the work runs, and files are converted one at a time with a
  decoded-pixel cap so a large or hostile image cannot exhaust memory.

* **vCard format in the drop-zone catalog.** `DropFileFormats.vcard` declares
  the `text/vcard` MIME type with `vcf` and `vcard` file extensions, and the
  `dropZoneFormatsContactList` preset now includes it. Contact apps on several
  platforms only export cards as vCard files, so a contact-import drop zone
  driven by that preset previously offered no file type those exports could
  match, leaving the picker with nothing to show. Both MIME variants in the
  wild (`text/vcard` and `text/x-vcard`) resolve through the catalog entry:
  the former matches the declared type directly and the latter falls back to
  the file-extension check in `DropFileFormat.matches`.

* **Optional picker file type for `MediaHelper.getFile`.** `getFile` accepts a
  `FileType? type` parameter that, when provided, replaces the default
  `FileType.custom` + extension filtering. Passing a broad picker category is
  how platform photo pickers are reached on the web: `FileType.image` maps to
  `accept="image/*"`, which every mobile browser honors and, on selection,
  transparently converts photos that the page could not otherwise read into a
  web-safe encoding. The parameter is generic plumbing — callers decide which
  category (if any) fits their surface.

* **Configurable wrapping for boolean `InputData` hints.** `InputData` accepts a
  `hintMaxLines` (default `2`) that caps how many lines a `InputDataType.bool`
  switch title wraps to before truncating with an ellipsis, so longer
  explanatory hint text is no longer silently clipped. The default preserves
  the previous rendering, and the parameter is ignored by every other input
  type.

* **`FilterOperator.whereNotIn` for filter-driven queries.** Filters can now
  express exclusion with `whereNotIn`, the complement of the existing
  `whereIn`. It is supported end to end: `FilterData` serializes a list value
  (dates as ISO 8601 strings) and deserializes it back, `FilterMenu` offers it
  as a multi-value operator with the same bulk-paste editor as `whereIn`,
  `FilterHelper.toSQL` emits `NOT IN (...)` for every dialect (`sql`,
  `bigQuery`, `openSearch`), and the in-memory `FilterHelper.filterJSON` path
  keeps rows whose value is absent from the list. An empty list — and a list
  holding only the blank rows the multi-value editor starts from — constrains
  nothing: `toSQL` drops the predicate for both operators and the in-memory path
  keeps every row, so the two paths agree. Labels are localized as `Not in` /
  `No en`.

### Dependencies

* **Flutter toolchain upgraded to 3.50.3 and the Dart SDK minimum raised to `^3.14.3`.** `environment.flutter` is now `>=3.50.3`, `environment.sdk` `^3.14.3`, and the CI pin, README, `CONTRIBUTING.md` and the agent-facing docs all target 3.50.3 / Dart 3.14.3.
* Upgraded 16 direct dependencies to their latest compatible versions: `cloud_firestore` 7.1.0 → 7.3.0, `cloud_functions` 7.0.1 → 7.2.0, `dlibphonenumber` 1.1.75 → 1.1.78, `file_drop` 1.0.1 → 1.0.2, `file_picker` 13.3.2 → 13.6.3, `firebase_analytics` 13.0.1 → 13.2.0, `firebase_auth` 7.0.1 → 7.2.0, `firebase_core` 5.1.0 → 5.3.0, `firebase_database` 13.0.1 → 13.2.0, `firebase_messaging` 17.0.1 → 17.2.0, `firebase_storage` 14.0.1 → 14.2.0, `google_maps_flutter` 2.19.0 → 2.20.1, `http` 1.6.0 → 1.7.0, `image` 4.12.0 → 4.13.1 and `provider` 6.1.5+1 → 6.1.6.
* Upgraded transitive dependencies within their existing constraints, including `android_file_picker` 2.1.3 → 2.4.1, `archive` 4.6.0 → 4.7.1, `built_collection` 5.1.2 → 6.0.0, `file_picker_darwin` 2.4.2 → 2.7.1, `jni` 1.1.2 → 1.2.1, `material_ui` 1.10.0 → 1.14.0, `objective_c` 9.6.2 → 9.6.4, `petitparser` 7.1.0 → 7.3.0, `test_api` 0.7.12 → 0.7.14, `uuid` 4.6.0 → 4.7.0 and `xml` 7.1.0 → 7.2.0.
* `google_maps_flutter_ios` 2.18.7 leaves the graph and is replaced by `google_maps_flutter_ios_sdk9` 2.19.1; `listen` 1.0.1 is added transitively.
* `omni_datetime_picker` 2.3.2 → 2.3.3, reversing the previous pin. 2.3.2 imports the now-deprecated `package:flutter/material.dart` and asserts on the SDK `MaterialLocalizations`, which is a *distinct type* from `material_ui`'s; under a `material_ui` `MaterialApp` it renders an `ErrorWidget` ("No MaterialLocalizations found"). 2.3.3 is the release that switches to the `material_ui`/`cupertino_ui` forks, so the migration makes it mandatory rather than avoided; it updates `equatable` 2.1.0 → 3.0.0 transitively.
* `material_ui` and `cupertino_ui` are promoted from transitive to **direct** dependencies, and `cross_file` is no longer declared directly (it remains available transitively).

### Changed

* **BREAKING: the package now builds on `material_ui`, not the SDK Material library.** The 3.47.0+
  toolchain deprecates `package:flutter/material.dart` in favour of the `material_ui` fork, so every
  Material import across `lib/`, `test/` and `widgetbook/` was rewritten (157 files) via the
  published fix, `dart fix --apply --code=migrate_design_widgets`. `material_ui` and `cupertino_ui`
  are now direct dependencies.
* **The fork's `ThemeData`, `ColorScheme`, `MaterialApp` and `MaterialLocalizations` are *distinct
  types* from the Flutter SDK's** — verified by the analyzer, which rejects both conversion
  directions with `return_of_invalid_type`. The two libraries therefore cannot be mixed in one
  widget tree or signature, and this release is breaking for consumers rather than additive.
* **`MaterialThemeM3` is the public API that changes type.** Its `apply(ThemeData)` and
  `schemeFromSeed(...)` signatures now take and return the fork's `ThemeData`/`ColorScheme`, so a
  caller holding an SDK-typed theme gains an `invalid_assignment`, and a widget still mounted under
  an SDK `MaterialApp` will not find the fork's `Localizations` (silently mis-resolving to the
  fallback M3 baseline). Applying the same import substitution across the consumer's whole widget
  tree is mechanical but must happen in one step: there is no compatible overlap, since a mixed
  tree compiles in neither direction.
* **Consumers must therefore adopt `material_ui` in the same release.** This is a coordinated
  upgrade, not a drop-in one — the package cannot be consumed from an SDK-Material app.
* **`GlobalMaterialLocalizations` now resolves to `material_ui`'s re-export.** The test that
  previously imported `package:flutter_localizations/flutter_localizations.dart` for it dropped that
  import, since `material_ui` exports the same `delegates` list and importing both made the symbol
  ambiguous. `flutter_localizations` remains a direct dependency.
* **The CI `Analyze` gate no longer treats info-level analyzer findings as fatal.**
  `.github/workflows/ci.yml` runs `flutter analyze --no-fatal-infos`, which keeps errors and
  warnings fatal while letting info-level analyzer notices be reported without failing the build.
  Every finding is still printed in full — only the exit code changed, and `analysis_options.yaml`
  is untouched. This release adds no such notices: the migration leaves `flutter analyze` at
  **zero issues**.

### Fixed

* **Date filters no longer silently drop their serialized value.** A date-based
  `FilterData` whose operator is `whereIn` or `whereNotIn` serialized to
  `value: null` instead of its ISO 8601 list, so the value was lost on
  `toJson` / `fromJson` round-trips and any query built from it matched
  nothing. The list is now serialized correctly. `between` ranges keep their
  existing null/partial-bound behaviour: a null endpoint stays null, and a
  fully-null range still serializes as `null` rather than an empty list.

* **Date-column `whereIn` / `whereNotIn` filtering now works in memory.** The
  in-memory date branch treated `whereIn` as an always-false comparison, so a
  date filter built with `whereIn` matched no rows. Both membership operators
  now test real list membership against the same instant: a UTC member matches
  the equivalent local `DateTime` (and vice versa), and null or non-`DateTime`
  members — such as the blank row the multi-value editor starts from — simply
  never match instead of throwing.

* **Membership filters agree with SQL on rows that have no value.** The
  in-memory `FilterHelper.filterJSON` path treated a null filter value or a null
  row value as a satisfied entry, so a row that was never actually compared
  could be returned. For `whereIn` / `whereNotIn` with a real list value, a row
  whose column is null or missing is now excluded for both operators — the
  answer `col IN (...)` and `col NOT IN (...)` give against a null column in
  SQL. The correction is deliberately scoped to membership filters with at
  least one real member; a null-valued filter shell, a list with no real
  members, and every other operator keep their previous behaviour, so an
  unfinished filter still shows the unfiltered dataset rather than hiding it.

* **Blank list rows no longer reach the SQL literal builder.** The multi-value
  editor starts each new row blank, so a `whereIn` / `whereNotIn` list
  routinely contains `null` placeholders. `toSQL` passed them straight to the
  literal builder, which threw for a date column and rendered the string
  `null` for others. Placeholders are now discarded before rendering, in
  `toSQL` and in the in-memory path alike: a list left with no real members
  drops the predicate exactly as an empty list does, and a mixed list renders
  only its real members.

* **A malformed `whereIn` / `whereNotIn` value can no longer widen a query.**
  `toSQL` treated any non-list membership value as an empty one and dropped the
  predicate, so a scalar where a list belongs — a shape the shared filter
  contract rejects — produced an unfiltered `select * from <table>` while the
  caller believed a constraint was applied. A non-null non-list value is now
  reported with an `ArgumentError` for both operators and in every dialect, and
  `toSQLEncoded` propagates it rather than hiding it behind the payload. A
  null-valued filter shell is unaffected: it is an unfinished row that
  describes no constraint, so it still drops the predicate instead of
  throwing. `FilterData` no longer collapses a malformed scalar date value to
  `[]` on `toJson` either, which previously turned a malformed filter into a
  cleared one on the wire; the scalar keeps its ISO 8601 form, and a null value
  still serializes as `null`.

* **Requests abandoned on purpose no longer surface as errors.** Leaving a view
  resets, disposes, or supersedes the state that owns an in-flight
  `StateAPI` / `StateCollection` / `StateDocument` request, and the resulting
  transport failure (`ClientException: Connection closed before full header was
  received`, an aborted Firestore read, a cancelled snapshot listener) used to
  reach the consumer's `onError` callback and raise an alert for something the
  user never needed. Those requests are now recognised by intent rather than by
  message text: `StateShared.requestGeneration` moves on whenever in-flight work
  is abandoned (`clear()`, `dispose()`) or a newer load starts (pagination), and
  a completion whose captured generation is no longer current is dropped
  silently. A genuine connection drop while the user stays on the view keeps its
  generation and still reports through `error` / `onError`, and a stale response
  can no longer overwrite newer data or leave stale `loading` / `error` state
  behind.

* **A failed, unsupported or timed-out conversion no longer blocks a drop.**
  When the converter cannot re-encode a file — the platform decoder is
  missing, the decode fails, or the conversion exceeds its deadline — the
  drop zone now stages the original file unchanged whenever the accepted
  formats already allow its type, instead of discarding it. Only a file whose
  original type is not accepted is rejected with the localized conversion
  warning. `StateDropZone` also enforces its own `conversionTimeout`
  (defaulting to `mediaConversionTimeout`) around every converter call, so a
  converter that never settles cannot stall a drop.

* **Web drops over the region are no longer cancelled by other window-level
  drag listeners.** The web `DropRegion` sets the `copy` drop effect in the
  capture phase, but plugins that listen on the window in the bubble phase
  reset it to `none` for drags outside their own targets, which made the
  browser cancel the drop before it was delivered. The region now stops
  propagation of `dragenter` and `dragover` while the pointer is inside it.

* **iOS csv and vCard drops are no longer rejected as unreadable.** On iOS a
  dragged file whose UTI conforms to `public.text` (a `.csv` or `.vcf` contact
  export) is classified as a string by the drop plugin and delivered as text
  with no file identity, which the native drop region skipped and surfaced as
  "Nothing in this drop could be read". `DropRegion` now recognizes string
  items that carry file content — by a file-like MIME type (`text/csv`,
  `text/vcard`, and variants) or, for the untyped iOS form, by sniffing the
  content for vCard or csv structure — and rebuilds them into a `DropZoneFile`
  with a derived name (`contacts.csv`, `contact.vcf`), the canonical MIME type,
  and the UTF-8 bytes of the text. Genuine plain-text drops are still skipped
  and still warn, as before.
* **Rejected or failed drops are no longer silent.** `StateDropZone` now
  records every rejected file in `rejections` (`DropRejection` with a
  `DropRejectionReason`: unsupported type, unreadable, empty, conversion
  failed, duplicate) and shows a localized warning naming the file and the
  reason through `reportRejection`. New `label--drop-*` locale keys (en/es).
  `DropRegion` now delivers `DropZoneFile.unreadable(name)` placeholders for
  directories, string-only drops, read failures and drops with no files (a
  single empty-name placeholder), so consumers can surface them too.
* **Dropped files stage their canonical content type.** Browser aliases and
  `application/octet-stream` (for example `image/jpg`, `audio/x-wav`) are
  replaced by the matched format's MIME type, so strict downstream checks
  accept png/jpeg/mp4/pdf/mp3 drops. Behaviour change: a vCard now stages as
  `text/vcard` instead of `text/x-vcard`.
* **Web drop listeners run in the capture phase** and fall back to
  `DataTransfer.items` when `files` is empty, so a descendant that stops
  propagation or a browser that only fills `items` no longer swallows drops.

* **Photo-library images rejected on mobile browsers.** `MediaHelper
  .getImage` with `MediaOrigin.files` now requests `FileType.image` on the
  web, so the file input advertises `accept="image/*"` instead of a hard-coded
  extension list. Mobile browsers that default to high-efficiency photo
  encodings could not satisfy that list, making library photos impossible to
  pick; the broad accept lets the browser hand the page a converted file
  instead. Native platforms keep the previous extension-based flow unchanged.
  The gallery branch benefits from the same repair: browsers may convert the
  picked photo yet keep the original file name, so the MIME type is now
  resolved from the file bytes, and a name that no longer matches the actual
  content no longer mislabels the upload or fails validation.

* **`MediaHelper.getFile` resolved MIME types from the file name alone.** A
  renamed or mislabeled file produced a wrong content type (or a null one that
  crashed the dimension probe). The MIME type is now derived from the file
  bytes with the name as fallback, matching the behavior already used by
  `StateDropZone`, and an unresolvable type degrades to
  `application/octet-stream` instead of throwing.

* **Native drag-and-drop for `DropRegion` on iOS, Android, macOS, Windows and
  Linux.** `DropRegion` was previously a no-op passthrough outside the browser,
  so a `ManagedDropZone` rendered on a native platform showed no hover
  feedback and silently discarded anything dropped on it. The conditional
  export now selects a real native implementation built on `file_drop`
  (`DropTarget`), which restores the hover animation through
  `onDraggingChanged` and converts dropped items into the same
  `List<DropZoneFile>` the web path produces. The `DropRegion` contract
  (`child`, `onDrop`, `onDraggingChanged`) and the file-picker flow are
  unchanged, so no caller has to adapt — `drop_region_web.dart` is untouched
  and remains the implementation used by the web build.

  What an external drag can reach is a windowing property, not a platform one:
  desktop and web always qualify, and on mobile only an iPad or an Android
  device in split-screen, freeform, or desktop windowing has a window to drop
  onto. iOS offers a copy operation only, and a dropped **directory** is
  skipped unless the app has been granted access to it on Android.

  `file_drop` requires iOS 14.0 and Android `minSdkVersion 24` (both at or
  below Flutter's defaults) and ships no NDK/CMake native code, so it adds no
  shared library to the APK and no 16 KB page-size exposure. It is a young
  package — validate drops on real hardware.

* **Custom validator for `PhoneInput`.** `PhoneInput` now accepts an optional
  `FormFieldValidator<String>? validator` parameter. The built-in phone
  validation runs first and its error message wins when it rejects the value;
  otherwise the custom validator runs with the same raw field text so callers
  can layer additional rules (for example rejecting a specific area code) on
  top of format correctness. Omitting the parameter leaves validation
  behaviour unchanged.

## [3.6.0] - 2026-11-16

### Fixed

* **The email-link sign-in view no longer shows the "check your inbox" step
  after the flow is over.** Completing a sign-in from an emailed link resets
  the view to its first section, and mounting the page while signed out now
  clears any link-flow state left behind by a previous session, so signing
  out right after signing in no longer resurrects the "link was sent" step.
  Opening the link also no longer shows the "sign-in link sent" alert: the
  visitor already received the link, so the confirmation is redundant.

* **A dropdown or enum field now shows the new selection as soon as the parent
  rebuilds with a different `value`.** Previously the field compared the
  incoming value against itself, so the comparison always reported "no
  change" and the displayed label was never refreshed — the label stayed on
  the previous selection until the user tapped the field again, and a value
  that no longer matched any option kept its stale label. `InputData` now
  resolves the incoming value before comparing, so the label and the field's
  own value follow the parent on the very next frame for
  `InputDataType.dropdown` and `InputDataType.enums`, and the label is cleared
  when the value becomes empty. Text-like fields keep writing through their
  text controller after the frame, so their behaviour is unchanged.

### Added

* **Custom upload metadata on media helpers and upload widgets.**
  `FirebaseStorageHelper.saveFile`, `saveFileData`, `uploadImageMedia` and
  `uploadMedia`, plus `ManagedDropZone`, `UploadImageMedia` and
  `StateDropZone.upload`, accept an optional `customMetadata` map that is
  stored as custom metadata on the resulting Storage object, so a backend
  trigger can read a caller-supplied tag and choose per-upload processing.
  The content type and inline content disposition are still set by the helper
  itself and are never overridden by the caller's pairs. Omitting the map
  leaves every existing upload byte-for-byte unchanged.

* **`StatusPage` and `StatusVariant` for full-page status, error and empty
  states.** One widget renders not-found, forbidden, resource-not-found,
  unauthenticated, unavailable, archived and unexpected states with a
  Material 3 layout: an icon, a localized title and description, and an
  actions row with Back, Retry and Home plus any caller-supplied extra
  actions. Back pops the current route when there is history and otherwise
  opens `homeRoute`, so deep links still land somewhere useful. Retry is
  offered only for transient variants and only while the device is online,
  reusing `StateGlobal`'s connection stream. The title and description are
  announced to assistive technology through `LiveAnnouncer`, and `parent`
  wraps the page in its own `Scaffold` for hosts that render it outside an
  existing route shell. `StatusVariant.fromErrorCode` maps `error--###`
  locale keys and plain HTTP status codes to variants, keeping the widget
  backend-agnostic. New default locale keys: `label--retry`,
  `label--go-back`, `label--go-home` and the `status--*` title/description
  pairs.
* **`RouteHelper.unknownView` and `RouteHelper.deniedView` fallback
  overrides.** Hosts can now supply a widget rendered for addresses that do
  not exist in the active route table (`unknownView`) and for protected
  destinations the current role cannot reach (`deniedView`). Both default to
  `null` and preserve the existing resolution — unknown routes keep falling
  back to `unknownRoute`, and denied routes keep falling back to `authRoute`
  (signed out) or `unknownRoute` — so existing consumers are unchanged.
* **`ButtonOptions.back` for drill-down ancestor links.** Set `back: true` on a
  crumb, menu entry or `SmartButton` that points at a screen the user came from
  and the control pops back to it instead of replacing the current route. This
  keeps the browser and system back button working, because replacing a route
  drops the entry the user expects to return to. The control falls back to
  opening its `path` when there is nothing to pop — a deep link can surface a
  detail screen with no history beneath it. `ButtonOptions.pop` still selects
  redirect-style replacement and takes precedence; the default stays `false`, so
  existing call sites are unchanged. `Utils.popOrPushNamed` exposes the same
  primitive for custom navigation controls.

### Changed

* **`ViewAuthPage` sign-in buttons sit 16px apart.** The stacked provider
  buttons used a vertical rhythm that read as far too much whitespace at
  standard density. The painted gap between two adjacent buttons is now 16px.
  Only the spacing changed — button size, tap targets, order and behaviour are
  untouched.

### Fixed

* **`ViewAuthPage` keeps its header logo clear of the iOS status bar.** The
  header is bottom-anchored in a `Stack`, so the logo slid upward as the
  column grew and could paint beneath the clock and Dynamic Island once the
  content was taller than the space below the top inset. On iOS, when a
  non-zero top inset is present, the header is now pinned below that inset and
  its column lives inside a scroll viewport clipped at the inset, so the logo
  can never rise above it at any content height or text scale. When the
  content already fits, the layout is pixel-identical to before. Android and
  web keep the previous un-pinned layout untouched.

* **`InputData` notifies `onChanged` when the user types into a supplied
  `textController`.** The value-sync listener added for stale hints ran before
  the field's own change handler, so on every keystroke it adopted the typed
  text first and the field then reported the change as a no-op — swallowing
  the host `onChanged` notification. Hosts that mirror the reported value
  (for example a chat composer gating its send action on it) never saw typed
  text. The listener now syncs only when an externally supplied controller is
  cleared, which is the only case where the stale value surfaces as the hint.

## [3.5.0] - 2026-11-07

### Added

* **`StateShared.combineStream` for `text/event-stream` accumulation.** When a
  `StateAPI` request consumes a server-sent event stream, each event is now
  folded into a single accumulated object exposed through `data`, instead of a
  list of raw events. The default implementation understands OpenAI-compatible
  chat-completion chunks (concatenating `delta.content` into
  `choices[].message.content`, carrying the latest `finish_reason` forward) and
  preserves an in-progress accumulation when interleaved side-channel events
  (for example `{"message": "Calling tool..."}` status frames) arrive with no
  `choices`. Override `combineStream` to implement a different strategy.

### Changed

* **`liveUpdates` flag bypasses the debounce window for live sources.** While an
  active `text/event-stream` / `x-json-stream` response is streaming,
  `data` assignments and `notifyListeners` publish immediately so incremental
  updates render frame by frame, then debounced publishing is restored when the
  stream ends. A new `publishImmediately` getter routes both the
  `debounceTime <= 0` and `liveUpdates` cases through one path.

### Fixed

* **`InputData` no longer shows a stale value as the hint after the caller
  clears a supplied text controller.** When the host owns the
  `textController` and mutates it directly (for example `controller.clear()`
  after submitting a message), the field now syncs its internal value so the
  previous text does not linger as the hint while the field is visually empty.

## [3.4.0] - 2026-11-05

### Dependencies

* Upgraded direct dependencies to their latest compatible versions: `dlibphonenumber` 1.1.74 → 1.1.75, `file_picker` 13.2.0 → 13.3.2, `gap` 3.0.1 → 3.1.0.
* Upgraded transitive dependencies within their existing constraints, including `analyzer` 14.6.0 → 14.7.0, `archive` 4.5.2 → 4.6.0, `crypto` 3.0.7 → 3.0.8, `google_sign_in_ios` 6.3.8 → 6.4.0, `image_picker_ios` 0.8.13+13 → 0.8.13+15, `material_ui` 1.8.0 → 1.10.0, `posix` 6.5.2 → 6.5.4 and `vector_math` 2.4.3 → 2.4.4.
* `omni_datetime_picker` stays pinned at 2.3.2. Version 2.3.3 switches to the `material_ui`/`cupertino_ui` forks, whose `MaterialLocalizations` type differs from the Flutter SDK's, so the picker renders an `ErrorWidget` ("No MaterialLocalizations found"). The pin is deliberate and unchanged by this release.
* No public API changes. Callers are unaffected.

### Changed

* **`StepperExtended` visual redesign.** Steps now render around a continuous
  connector rail: a fixed leading indicator column (a circular state badge
  plus a connector segment that joins each step to the next) sits beside a
  single text column, so the title, subtitle and content of every step share
  one left edge with a clear vertical rhythm at every width, including
  360 px screens and large text scales. The whole step list sits inside one
  `ContentContainer` so the rail runs down a single continuous surface.
  Indicator colors now come from the Material 3 `ColorScheme` instead of
  hardcoded values: the step being edited uses `primary`, completed steps
  use `primaryContainer`, error steps use `errorContainer`, and upcoming
  steps use `secondaryContainer` — an intentional, visible color change from
  the previous grey/teal/red badges. The step body no longer paints a
  left border, which was not RTL-safe. The public API is unchanged.

* **`StepperExtended` leading area on compact windows.** The leading badge is
  decorative, so on compact windows (under 600 logical pixels) it now renders
  at 28 px with a 16 px icon instead of 32 px with an 18 px icon, the gap
  between the badge and the text column tightens from 16 px to 12 px, and the
  gap above the step content tightens from 12 px to 8 px. The badge, the
  leading gap and the content gap shrink together, so the title, subtitle and
  content keep one shared left edge and the content stays aligned with the
  header text. Wider windows are unchanged.

### Added

* **Billing fields on `UserData`.** Two read-only billing fields are now read
  from the user document: `bss` (`UserBillingStatus` enum — `ok`, `grace`,
  `hold`) tracks the Billing Subscription Status, defaulting to `ok` when
  missing (a missing status means the account is not on hold); `bgu`
  (Billing Grace Until, a `DateTime?`) carries the end of the subscription
  grace period. Both use `includeToJson: false` so they are never written back
  to Firestore; they are populated server-side by the billing provider.

### Fixed

* **`StepperExtended` mobile layout and leading alignment.** On narrow
  screens the step content ran flush against the right screen edge while the
  leading badge sat flush against the left one, and the badge did not align
  with the step title. The step list is now inset symmetrically: the
  `ContentContainer` that wraps it applies `DensitySpacing.symmetric`
  horizontal padding (16 px, floored at 4 px) so the leading badge, the text
  column and the content all keep a 4 px minimum inset from either screen
  edge at every width and text scale. The text column also uses
  `EdgeInsets.only` for its bottom padding instead of `DensitySpacing.only`,
  which floors every unspecified side at `minVertical` and so added hidden top
  padding that pushed the title below the badge; with it gone the title and
  the leading badge center on the same line again. The public API is
  unchanged.

* **`StepperExtended` step content that measures itself.** Each step was
  wrapped in an `IntrinsicHeight` to stretch the connector segment, which
  fails during layout for any step content containing a `LayoutBuilder` or a
  shrink-wrapping viewport — both refuse to report intrinsic dimensions. The
  connector is now painted behind the step by a `Stack` that sizes to the
  step's own row, so the rail still spans badge to badge and step content is
  free to measure itself again.

* **Auth page error handling, loading states, and accessibility.** The
  sign-in page could render raw exception text to users, left the Google
  button without a loading state (allowing double taps), and had no
  in-flight guard on the phone verify action. Generic error catches now log
  the raw error and surface a localized "Sign in failed" alert instead of
  `error.toString()`; the Google and anonymous sign-in actions set the
  page-level loading state while pending; the phone verify button disables
  while a request is in flight; the anonymous sign-in success and
  disabled-provider messages are now localized; a malformed Apple sign-in
  locale key (trailing `": "`) was corrected; a screen-reader announcement
  duplicated by the alert helper was removed; and the phone verification
  failure alert no longer embeds the raw backend message and code.
  Untyped button/container builder parameters were also given concrete
  types, and a dead label assignment in the phone button case was removed.
* **State classes keep the last good data on errors.** `StateDocument`,
  `StateCollection`, and `StateAPI` cleared their data when a read failed, a
  Firestore snapshot reported `exists == false`, or a stream surfaced an
  error — rendering the UI as if there were no data instead of showing the
  last known good state. Error paths now set `error` and keep the existing
  data; stream errors no longer replace data with an empty payload.
* **Pagination races and last-page handling.** `StateAPI` pagination could
  show partial results or wipe newer results under fast scrolling: a stale
  response landing after a newer request overwrote fresh data, and
  `canPaginate` used `totalCount / page >= 1`, which fetched one extra
  (empty) page past the end and never stopped on the last page. Page loads
  now carry a generation token so stale responses are discarded, and
  `canPaginate` is `page * limit < totalCount`, so the last page stops
  further fetches and short pages self-correct the total count.


* **Pin `omni_datetime_picker` to 2.3.2.** Version 2.3.3 switched from Flutter's
  built-in `material.dart`/`cupertino.dart` to the `material_ui`/`cupertino_ui`
  forks, which define their own `MaterialLocalizations` type. Because
  `MaterialApp` registers Flutter's `MaterialLocalizations`, not the fork's,
  `MaterialLocalizations.of(context)` returns `null` inside the picker, throwing
  `No MaterialLocalizations found` and rendering a grey ErrorWidget in release
  mode. Pinning to 2.3.2 restores the picker.

### Changed

* **Web sign-in now uses a redirect by default.** `ViewAuthPage` signs in with
  Google and Apple on web through `signInWithRedirect` instead of
  `signInWithPopup`. A popup is a separate browser window, and automated
  browsers, embedded webviews, and strict popup blockers routinely refuse to
  open one, which failed the sign-in with `auth/popup-blocked` and left the user
  with nothing to do. A redirect navigates the whole tab and cannot be blocked.
  The page collects the result itself with `getRedirectResult()` during
  initialization, shows its normal loading state while resolving, and on success
  continues down the same post-sign-in path a popup took; a failure is surfaced
  through the same localized alert and announced. Nothing sensitive is written
  to the URL. Native platforms are unaffected.

  **This changes the default behaviour of an existing widget.** The popup flow
  is still available — pass `webSignInMode: AuthWebSignInMode.popup` (new
  `AuthWebSignInMode` enum, new optional `webSignInMode` parameter on
  `ViewAuthPage`, `AuthService.signInWithGoogle`, and
  `AuthService.signInWithApple`). In explicit popup mode a blocked or
  closed-by-blocker popup is retried automatically through the redirect flow.
  New `AuthService.resolveRedirectSignIn()` (and the matching
  `ViewAuthPageState.resolveRedirectSignIn()`) lets a host collect a redirect
  result at app start; it is a no-op when no redirect is pending.

  **Project setup required:** the Firebase `authDomain` should be the app's own
  domain, served via Firebase Hosting `/__/auth`, and the OAuth client needs
  `https://<app domain>/__/auth/handler` as an authorized redirect URI. See the
  README for why browser storage partitioning makes this necessary.

### Added

* **Passwordless email-link sign-in.** `ViewAuthPage` gains an opt-in
  `email` mode (`email: true`) that offers sign-in by emailed link alongside
  Google, Apple, phone, and anonymous. There are **no password fields, no
  password reset, and no sign-up form** — the only email entry point sends a
  link, and opening it is the only way to finish. New optional constructor
  parameters: `email`, `emailLinkDomain`, `emailLinkAndroidInstallApp`,
  `iOSBundleId`, and `androidPackageName`, mapped onto Firebase's
  `ActionCodeSettings` with `handleCodeInApp: true`. `AuthService` (and
  `FirebaseAuthService`) expose the matching seam — `sendSignInLinkToEmail`,
  `isSignInWithEmailLink`, `signInWithEmailLink`, and `completeEmailLinkSignIn`.
  The address is remembered across the round trip so the requesting device
  finishes without retyping it, and a link opened on a device that never asked
  for it prompts for the address instead. Every control carries an
  `automationKey`, and the strings ship in `en` and `es`.

* **Email-link continue URL keeps the host's path and query.** The
  `ActionCodeSettings.url` the link returns to defaults to the **current
  location** (`Uri.base` on web, including path and query) so a host page
  resumes exactly where it left off — for example `/connect?request=<rid>` —
  and stays there after sign-in; pass `url` to override it. On web the Firebase
  `oobCode`/`mode`/`apiKey` parameters are stripped with `history.replaceState`
  after the code is redeemed, leaving the host's own path and query intact. On
  native, which has no ambient URL, the host forwards the incoming link to
  `ViewAuthPageState.completeEmailLinkSignIn`.

* **Agent element options for choice inputs.** `AgentElementSnapshot` now
  carries an `options` field — `null` for free-text inputs, and a list of
  `{"value": …, "label": "…"}` objects for dropdown, enum, and radio inputs.
  Each value is JSON-safe and matches what `set_value` accepts. `InputData`
  populates it automatically from its `options` / `enums` lists with localized
  labels. `set_value` on an element with options rejects a value not in the
  list with `invalid_params`. New `AgentElementOption` serialized model
  (`lib/serialized/agent_element_option.dart`). New `optionsGetter` on
  `AgentElement` and `AgentElementHandle`.

* **MCP facade over the agent bridge.** New `AgentMcpAdapter`
  (`lib/helper/agent/agent_mcp_adapter.dart`) translates MCP JSON-RPC 2.0
  (protocol version `2025-06-18`) onto the existing `AgentBridge` so any MCP
  client can drive a fabric_flutter application through the bridge transports
  that already exist. No new network server, no new authentication layer — the
  adapter reuses the bridge's configured `AgentAuthorizer` exactly as `handle`
  does. Supports `initialize`, `ping`, `tools/list` (with JSON Schema built
  from `AgentParam`), and `tools/call`. Bridge command ids with dots are mapped
  to MCP-safe names (`element.reveal` → `element__reveal`). Bridge errors are
  mapped to MCP tool results or JSON-RPC errors per the specification. Auth
  tokens travel in `params._meta.token`. See the new "MCP" section in
  [`doc/agent.md`](doc/agent.md) for the full mapping table, name mapping,
  error mapping, and auth details.

  MCP is served by `AgentDispatcher` on every transport (native WebSocket and
  POST, web, in-process): frames carrying `jsonrpc: "2.0"` go to a
  dispatcher-owned adapter whose bridge calls use the dispatcher's normal path,
  so the size limit, rate limit, audit log, principal resolution and transport
  token apply. `tools/call` refreshes the tool-name map from `describe` on a
  miss, so no prior `tools/list` is needed.

  **Breaking:** `AgentDispatcher.handle` / `handleJson` and
  `AgentInProcessTransport.send` / `sendJson` now return a nullable result —
  `null` for an MCP notification (no `id`), which must produce no frame; the
  POST server answers `202`. `AgentMcpAdapter` now takes an `AgentMcpDispatch`
  function plus `appName` / `appVersion` callbacks instead of an `AgentBridge`
  (use `AgentMcpAdapter.forBridge(bridge)` to call a bridge directly).

* **Agent interface documentation.** New [`doc/agent.md`](doc/agent.md) is the practical
  reference for the agent bridge: how an app configures `AgentBridge`, how
  `AgentElement` and `automationKey` form the single identity shared by
  `Semantics.identifier`, the test finder, and the agent registry, the
  `AgentElementType` values, and the exact parameters and result shape of every
  built-in command (`navigate`, `set_value`, `tap`, `read_value`, `wait_for`,
  `screen_state`, `list_commands`, `element.reveal`, `element.focus`,
  `form.submit`). It also covers `ensureSemanticsOnWeb`, `semanticActions`,
  `announce()`, `ScrollReveal`/`RevealController` for lazy and nested lists, and
  testing with `find.bySemanticsIdentifier`. A new
  [`.github/skills/fabric-agent/SKILL.md`](.github/skills/fabric-agent/SKILL.md)
  skill tells coding agents how to make a widget agent-ready and how to add a
  built-in command. Documentation only — no behaviour change.

* **Agent `tap` activates through `ActivateIntent`.** The `tap` command now first
  tries the Flutter `Actions` system (`Actions.maybeInvoke(context, const
  ActivateIntent())`) on the element's context after revealing it. When an
  `ActivateIntent` handler is registered and enabled the tap routes through
  `Actions` — the same path keyboard activation (Enter / Space) takes — and the
  result reports `{id, method: 'actions', activated: true}`. When no
  `ActivateIntent` handler exists the command falls back to the element's own
  `activator` callback (the legacy path), reporting `{id, method: 'activator',
  activated: true}`. Disabled elements are rejected before either path is tried.
* **Agent form validation commands.** Three changes extend the existing `set_value`,
  `read_value`, and a new `form.submit` command so an agent can validate forms
  through indexed `InputData` fields:
  - `set_value` now runs the element's `FormField` validator (when one is
    registered through `AgentElement.validatorFn`) after applying the value and
    returns `{id, value, valid, error}`.
  - `read_value` now includes the current validation `error` in the snapshot
    (the `AgentElementSnapshot` model gained a nullable `error` field).
  - `form.submit` validates the enclosing `Form` (`Form.of(context).validate()`)
    for a given element id and returns `{valid: true}` when every field passes
    or `{valid: false, errors: [{"elementId": "...", "error": "..."}, ...]}`
    with one entry per failing field. It does **not** call `FormState.save` or
    submit the form — it only validates.

* **Agent focus & reveal** — `AgentElement` now accepts an optional `focusNode`
  parameter. The registered handle exposes `reveal({alignment = 0.1})` which
  calls `ScrollReveal.reveal` on the element's context (walking past the
  `Semantics` wrapper to the content child), and `requestFocus()` which either
  uses the provided `focusNode` or walks to the first focusable descendant in
  the subtree. Two new built-in commands — `element.reveal` (elementId,
  optional alignment) and `element.focus` (elementId) — let an agent scroll an
  element into view and move input focus to it before typing or activating.
* **Agent identity** — a single `automationKey` now drives one identity across
  four surfaces: the in-app agent registry id (`AgentElementIndex`), the
  `Semantics.identifier` (surfacing as the web `flt-semantics-identifier` DOM
  attribute), the test finder (`find.bySemanticsIdentifier`), and the
  accessibility/automation id. Components that previously carried an
  `automationKey` only on `Semantics` — `AdaptiveNavigationScaffold`,
  `PopupEntry`, `ScreenContext`, `SmartImage`, and `UserAvatar` — are now also
  wrapped in `AgentElement` so the in-app agent can discover them, while the six
  already dual-wired components (`CardButton`, `SmartButton`,
  `ExpressiveButtonGroup`, `ExpressiveFab`, `GoogleMapsSearch`, `InputData`)
  keep their single, shared key. A null or empty `automationKey` registers
  nothing and adds no identifier.
* **`ScrollReveal`** (`lib/helper/scroll_reveal.dart`) scrolls a target into view
  and keeps it there while the layout settles, so async content that grows above
  the target — or an expanding tile that shifts it — no longer strands it
  offscreen. `ScrollReveal.reveal(BuildContext target, {alignment = 0.1, settle =
  1500ms, quiet = 500ms, duration = 250ms, curve = Curves.easeInOut})` walks
  every enclosing `Scrollable`, re-checks the alignment until the layout holds
  still, stops as soon as the user scrolls or the target unmounts, and jumps (no
  animation) when the platform requests reduced motion. It returns `true` only
  when the target ended in view, and `false` when it unmounted, has no enclosing
  scrollable, or the user took over. The helper is stateless and does nothing
  unless called.
* **`RevealController`** (`lib/helper/scroll_reveal.dart`) is the single controller
  a component opts into, exposing one method — `reveal(Object target, {alignment =
  0.1})`. Each component maps `target` onto its own layout: `PaginationContainer`
  takes an item index or a predicate `bool Function(dynamic item)` (loading
  further pages, bounded, when the item is not loaded yet); `StepperExtended` takes
  a step index, or a `RevealTarget(target: index, within: fieldKey)` to reveal a
  widget inside a step; `ExpansionTable` takes a `TableRowData` or a row index,
  with `RevealTarget(column: index)` for a specific column. Targets are
  re-resolved against the live data on every rebuild, so a list that loads more
  items or is prepended to still reveals the same item, and only one reveal runs
  at a time — starting a new one cancels the one in flight, which then returns
  `false`. Pass the controller to the existing `controller:` parameter of the
  component. Item keys are only added while a reveal is in flight, so existing
  trees are unchanged.
* **`RevealTarget`** (`lib/helper/scroll_reveal.dart`) is the small value type used
  when a reveal needs more than a plain target — `const RevealTarget({Object?
  target, int? column, GlobalKey? within})`.
* **`PaginationContainer.embedded`** renders the list inside a parent scrollable
  instead of owning scrolling: it sizes to its content (`shrinkWrap`), ignores
  `primary`, never captures drag gestures, and swaps the scroll-edge pagination
  trigger for an explicit "load more" button. Combine it with the new optional
  `items` argument to render a fixed JSON-friendly snapshot with no stream and no
  further pages. `embedded` defaults to `false`, which keeps the previous
  behavior.
* **`StepperExtended.controller`** and **`ExpansionTable.controller`** accept a
  `RevealController`. `StepperExtended` works with `scrollable` both on and off —
  with it off, the enclosing scrollable moves. `ExpansionTable` inherits the root
  controller in nested tables.
* **`ExpansionTable.columnWidth`** overrides the fixed column width so a table can
  be sized for a narrow generative surface. Defaults to the existing behavior
  when `null`.

* **Agent-readiness checklist and guard tests.** New
  [`.github/instructions/agent-readiness.instructions.md`](.github/instructions/agent-readiness.instructions.md)
  collects the rules every new agent-, MCP-, API-, or scrolling-related feature
  must follow — `automationKey` plus `AgentElement` on interactive components,
  the correct `AgentElementType`, value/setter/enabled/error getters,
  `optionsGetter` for choice inputs, `semanticActions` for existing visible
  actions, `announce()` for non-visual changes, `RevealController` for lazy
  lists, documenting new built-in commands and their MCP names, and platform
  import boundaries. It is linked from
  [`.github/copilot-instructions.md`](.github/copilot-instructions.md) and
  enforced by five source-scan guards under `test/guards/`. No runtime behavior
  changes.

### Changed

* **`ViewAuthPage` legal links replace the bundled policies dialog.**
  **Breaking:** the `policies` parameter (a bundled markdown asset path) is
  removed, along with the accept/reject dialog it opened and the
  `policiesAccepted` gate that blocked sign-in until the user accepted. Pass
  `legalLinks` instead — a `List<ViewAuthLegalLink>` of `{label, url}` pairs
  pointing at the consumer's own hosted documents. When non-empty, the page
  renders a short localized consent line below the sign-in options
  (`By continuing, you agree to our {links}.` / `Al continuar, aceptas
  nuestros {links}.`) with each link tappable and opened externally through
  `UrlSafety` (http/https only). Each link is an `AgentElement` of type
  `navigation` with automation key `auth_legal_link_<index>`. `null` or an
  empty list renders nothing, so no consent line appears unless the consumer
  supplies links. `flutter_markdown_plus` is no longer a dependency.

* **Lazy web semantics in AgentBridge.** `ensureSemanticsOnWeb` now acquires the
  `SemanticsHandle` on the first **authorized** request (instead of immediately
  when the bridge is enabled), and releases it after `semanticsIdleTimeout`
  (new, default 5 minutes) of inactivity. Unauthorized or disabled-bridge
  requests never acquire the handle. This lets the bridge stay always-enabled
  in production without imposing a permanent semantics-DOM cost for every user.
  The handle is still released on `reset()` and when `ensureSemanticsOnWeb` is
  toggled off. Configure via `AgentBridge.instance.configure(semanticsIdleTimeout: ...)`.

* **Screen-reader announcements are now gated on the platform capability.**
  `SemanticsService.sendAnnouncement` is a no-op on platforms that do not
  implement announcements, so every announcement in the package now goes through
  the new `announce(BuildContext context, String message, {Assertiveness
  assertiveness = Assertiveness.polite})` helper (`lib/helper/announce.dart`,
  exported from `fabric_flutter.dart`). It returns early when the context is
  unmounted, the message is empty, or the ambient `MediaQuery` reports
  `supportsAnnounce: false`; a missing `MediaQuery` is treated as supported. The
  message and assertiveness each call site already used are unchanged, so
  behavior on platforms that support announcements is identical — the difference
  is that unsupported platforms no longer receive a call that cannot be honored.
  `LiveAnnouncer` is included, so it stays silent where announcements are
  unsupported.

### Fixed

* **`LiveAnnouncer` now keeps a stable widget structure as its message toggles.**
  It previously returned `child` bare when there was no message and wrapped it in
  `Semantics` otherwise, so going from a message to no message (and back) changed
  the widget type at that position and re-parented the child subtree — destroying
  the child's `State`. A subtree that owned a `ScrollController` or a
  `FocusNode` lost its scroll offset and focus, which callers could only work
  around by hoisting a `GlobalKey`. The announcer now always builds the same
  wrapper and varies only its `container` / `liveRegion` / `label` properties, so
  the child's element is preserved. The announced output is unchanged: a
  non-blank message still publishes a live region carrying it, and a `null`,
  empty, or whitespace-only message still publishes no live region and no label.

### Notes for consumers embedding in generative UI surfaces

`contact_table` maps onto `ExpansionTable` and `plan_stepper` onto
`StepperExtended`; in a parent chat `ListView`, use
`PaginationContainer(embedded: true)` (with `items:` for a fixed snapshot),
`StepperExtended(scrollable: false)` (the default), `ExpansionTable(columnWidth:
...)`, and `LogsList(scrollable: false)` (the default). All of these are opt-in: no
existing signature, callback, or rendered behavior changes unless the new
arguments are supplied.

## [3.3.0] - 2026-10-24

### Dependencies

* Upgraded direct dependencies to their latest major versions: `cloud_firestore` 6 → 7, `cloud_functions` 6 → 7, `connectivity_plus` 7.3.2, `file_picker` 11 → 13, `firebase_analytics` 12 → 13, `firebase_auth` 6 → 7, `firebase_core` 4 → 5, `firebase_database` 12 → 13, `firebase_messaging` 16 → 17, `firebase_storage` 13 → 14, `package_info_plus` 9 → 10.
* **Breaking for consumers:** `firebase_core` 5, `cloud_firestore` 7, and `firebase_auth` 7 raise their Firebase SDK floors. Check your own pins before adopting this release.
* `file_picker` 13 removed `withData`, `allowMultiple`, and `PlatformFile.bytes`/`size`. `MediaHelper` and `StateDropZone` now read bytes with `readAsBytes()` and take sizes from the byte length.
* `firebase_messaging` 17 deprecates `getToken()` and `onTokenRefresh`. They still return the FCM token, which consumer backends store, so they are kept with an explicit `deprecated_member_use` ignore. The replacement (`register()` + `onRegistered`) returns Firebase Installation IDs, so migrating needs backend work.
* Dart 3.13 rejects `final` on optional named parameters. Removed `final` from five `alertData` parameters. Callers are unaffected.

## [3.2.0] - 2026-10-23

### Added

* **`WebPointerInterceptor`** (`lib/helper/web_pointer_interceptor.dart`) wraps
  its child in `PointerInterceptor` on the web only. On iOS and Android the
  plugin inserts a native view that can paint above Flutter menus and dropdowns,
  so the helper returns the child unchanged there. Fabric's inputs, dialogs and
  filter menus use it.
* **`scopedAutomationKey`** (`lib/helper/automation_key.dart`) builds a
  `<screen>.<control>` automation key from the active named route, so the same
  control name stays unique per screen. It moved here from the app so every
  app shares one implementation.
* **`ExpressiveFab`** (`lib/component/expressive_fab.dart`) is a Material 3
  Expressive FAB in small (56dp), medium (80dp) and large (96dp) sizes. Pressing
  springs its outline into a lobed cookie while it scales down; release springs
  it back with an overshoot. It publishes to the agent element index through
  `automationKey`.
* **`ExpressiveButtonGroup`** (`lib/component/expressive_button_group.dart`) is a
  single-selection row of separate segments. The selected segment springs into
  the cookie and takes the primary container colour.
* **`ExpressiveShapeBorder`** (`lib/helper/m3_expressive_shape_border.dart`)
  morphs between a superellipse and a lobed cookie. Its path fits the rect it is
  given.
* **`M3ExpressiveMotion.spring`** (`lib/helper/m3_tokens.dart`) is the shared
  spring for expressive state changes.
* **`WindowSizeClass`** (`lib/helper/window_size.dart`) maps a width to the
  Material 3 window size classes (compact, medium, expanded, large,
  extra-large) and exposes the recommended 16dp/24dp window margins.
* **`M3Shape` and `M3Motion`** (`lib/helper/m3_tokens.dart`) expose the
  Material 3 corner radius scale, motion durations and easing curves, plus a
  `M3Motion.resolve` helper that returns `Duration.zero` when the platform
  requests reduced motion.
* **`MaterialThemeM3.schemeFromSeed`** derives a light or dark Material 3
  `ColorScheme` from a brand seed using the fidelity variant, and **`InitApp`
  / `InitAppChild` accept an optional `seedColor`**.
* **`AdaptiveNavigationScaffold`** (`lib/component/adaptive_navigation_scaffold.dart`)
  shows a `NavigationBar` below 600dp, a `NavigationRail` from 600dp and an
  extended rail from 1200dp, choosing by `WindowSizeClass`, and pads the body
  with the 16dp/24dp window margin.
* **Widgetbook catalog** (`widgetbook/`, dev only, not exported from `lib/`)
  covers `CardButton`, `SmartButton`, `StatusChip`, `SectionTitle`, and
  `AdaptiveNavigationScaffold` across light and dark, every `VisualDensity`
  used by `DensitySpacing`, and compact, medium, and expanded widths. Golden
  tests in `test/widgetbook/` render the same use cases.

### Dependencies

* **`widgetbook` ^3.25.0** added as a dev dependency for the development-only
  catalog in `widgetbook/`. It is not a runtime dependency and is excluded from
  publishing via `.pubignore`.

### Changed

* **Dart SDK minimum raised to `^3.13.7`** (`environment.sdk`) for the eMudhra CA TLS advisory GHSA-frr6-h895-5pxp, which is fixed in Dart 3.13.7 and later. Dart 3.12.x is no longer accepted.
* **Flutter toolchain upgraded to 3.47.8.** CI pin, `environment.flutter`
  (`>=3.47.8 <4.0.0`), and contributor docs now target 3.47.8. This includes the
  eMudhra CA certificate compromise fix (Flutter 3.47.8 / Dart 3.13.7).

* **`InitApp` color schemes are now seed-derived.** The light and dark schemes
  come from `MaterialThemeM3.schemeFromSeed`, using `seedColor` or, when it is
  omitted, the ambient theme's primary color, instead of the baseline
  `ThemeData.light()` / `ThemeData.dark()` schemes. Colors change visibly after
  upgrading; pass `seedColor` to keep your brand hue.

* **`MaterialThemeM3.apply` now fills flat, tonal Material 3 component
  themes** for the app bar, navigation bar, rail and drawer, FAB, chips,
  inputs, snackbars, bottom sheets, menus and tooltips. Surfaces use elevation
  0 with `surfaceContainer` roles and `outlineVariant` borders, inputs are
  outlined, the FAB is flat, and corner radii come from `M3Shape`. Each
  default applies only when the base theme leaves that value unset, so an
  explicit consumer theme is preserved. Apps that relied on the previous
  elevated or filled defaults will render flatter after upgrading.

### Fixed

* **Hardcoded palette colors now use Material 3 color roles** so components
  follow light and dark themes: `UserAvatar` presence badges (`primary`,
  `error`, `surface` border), `UserAdmin` remove and chip avatars (`error`,
  `onSurfaceVariant`), and the `InputData` error text (`error`). Google brand
  colors are intentionally unchanged.
* **Flat surfaces:** the `ExpansionTable` heading and the `UploadImageMedia`
  refresh indicator no longer cast shadows; the table heading uses an
  `outlineVariant` divider instead.
* **Reduced motion is respected:** `SmartImage` fades in instantly and
  `JsonExplorerSearch` jumps to results instead of scrolling when the platform
  requests reduced motion.
* **`JsonExplorerSearch` copy action keeps a 48dp touch target** instead of
  forcing compact visual density.

### Dependencies

* Upgraded direct dependencies within their current major versions, including
  `cloud_firestore` ^6.10.2, `cloud_functions` ^6.5.1, `firebase_auth` ^6.7.1,
  `firebase_analytics` ^12.6.1, `firebase_storage` ^13.6.1,
  `firebase_database` ^12.6.1, `firebase_messaging` ^16.7.1,
  `firebase_core` ^4.15.2, `google_fonts` ^9.0.0, `cupertino_icons` ^2.0.0,
  `google_maps_flutter` ^2.19.0, `image_picker` ^1.2.4, `image` ^4.12.0,
  `intl` ^0.20.3, `speech_to_text` ^7.5.0, `build_runner` ^2.17.1,
  `json_serializable` ^6.15.2, and others listed in the README.
* Held back, pending a migration: the Firebase family to its next major
  (`firebase_core` 5, `cloud_firestore` 7, `firebase_auth` 7, and related
  packages), `file_picker` 13 (removed the APIs used by `MediaHelper` and
  `StateDropZone`), `firebase_messaging` 17 (deprecates `getToken` and
  `onTokenRefresh`), `package_info_plus` 10 (requires `win32` 6, which conflicts
  with `file_picker` 11), and `connectivity_plus` 7.3.2 (its `nm` 0.6 chain
  conflicts with `file_picker` 11).

## [3.1.2] - 2026-10-20

### Fixed

* **`AgentElementIndex` no longer reports duplicate `automationKey` warnings for
  elements that are not actually visible.** Visibility previously meant only
  "mounted", so two same-key elements mounted at once — during a route
  transition, in a nested navigator, in a two-pane layout, or on an offstage
  route — both counted as visible and produced a false positive. An element is
  now visible only while it is mounted, its route is the current one, and its
  subtree is not muted because an opaque route covers it. The warning still
  fires when two genuinely visible elements share a key.
* **`StateNotifications.getToken()` requests permission and fetches the token
  once per session.** It previously re-ran the permission request on every
  signed-in stream event, and the granted-permission line was printed twice.
  Repeated and concurrent calls now share the first in-flight request, a failed
  request is not cached so a later call can retry, and `reset()` clears the
  cached request.
* **Spanish locale typo:** the `alert--copy-clipboard` message read
  "Popiado al portapapeles" and now reads "Copiado al portapapeles".

## [3.1.1] - 2026-09-23

### Fixed

* **`GoogleMapsSearch` now exposes its search field through the agent
  automation surface** with a deterministic identifier, live value, setter, and
  activation support. (#234)
* **Agent command authorization now runs before command lookup**, so callers
  cannot distinguish registered commands from unknown commands without access.
  (#235)
* **Agent bridge failures no longer expose unexpected exception details to
  remote callers**, and malformed JSON responses use a generic validation
  message. (#238)
* **Agent bridge authorization now fails closed by default.** Hosts that intend
  to allow unauthenticated in-process access must explicitly configure
  `AgentAllowAllAuthorizer`. (#239)
* **Agent bridge documentation no longer uses consumer-specific example
  branding.** (#236)
* **Pinned the FlutterFire dependency set to the versions compatible with the
  package's current Flutter SDK.** This keeps `flutter pub get` and the test
  compiler on a mutually compatible API surface.

## [3.1.0] - 2026-09-11

### Added

* **`StateShared.includeSql` now defaults to `false`.** Client-generated SQL is no longer added to outgoing query parameters unless a caller explicitly sets `includeSql = true`; the readable `sql` getter remains available.

### Changed

* **`StateShared.filtersEncoded` — the active filter set as a compact, declarative payload.** Mirrors the existing `sql` getter in shape and nullability, so a caller assembling the query-parameter map can use either. Unlike `sql`, the payload is a closed `{id, type, operator, value, index}` grammar: it carries no SQL text and no table name, so a server decoding it can only reconstruct a filter list, never an executable fragment. Returns `null` when no filter is active or when encoding fails, which lets callers omit the parameter instead of sending an empty payload. `queryParameters` now sources its existing `filters` entry from this getter; the emitted value is unchanged.

* **`FilterHelper.encode` accepts an `includeSort` flag, and `StateShared.filtersIncludeSort` exposes it.** A sort directive is stored as an ordinary `FilterData` carrying `FilterOperator.sort` in the same list as real filters, so it was encoded alongside them. That is correct for this package's own round-trip — sort selection travels exclusively inside the encoded payload and is restored from it when filter state is rebuilt from a URL, because this state never writes a `sort` query parameter of its own. It is wrong for a service that receives ordering through its own dedicated parameter and validates filter fields against a closed allow-list, because a sort directive names no filterable field and can only be rejected. `encode` now takes `includeSort`, and `StateShared` exposes `filtersIncludeSort`, both defaulting to `true`: the encoded bytes and the round-trip are **unchanged** unless a caller opts in. Setting `filtersIncludeSort = false` removes sort directives from `filtersEncoded` and therefore from the `filters` query parameter; a caller that does so is responsible for sending the ordering itself. The flag is a settable field rather than a method parameter because `queryParameters` reads the getter internally when assembling the request, so a parameter defaulting to `true` would never reach the wire. Exclusion tests the operator alone, so a genuine constraint on a field that happens to be named `sort` is still encoded, and the surviving rows keep their original `index` rather than being renumbered.

* **`FilterHelper.encode` now requires both an operator and a value.** Previously a row was encoded whenever it carried an operator, regardless of its value, while `FilterHelper.toJSON` kept rows based on their value alone. The two rules disagreed, so a row could be encoded and then dropped by a consumer applying the other rule — a lossy round-trip. `encode` now emits a row only when it has a non-null operator that is not `FilterOperator.any` and a value that is neither `null` nor an empty string. A row failing either half describes no constraint, and is the normal intermediate state of a filter the user is still configuring. Falsy-but-meaningful values such as `0` and `false` are retained. The encoded bytes for fully configured filters are **unchanged**, so existing decoders need no update, and narrowing what is emitted is backward compatible for anything already parsing the wider set. One consequence is local rather than on the wire: a partially configured filter row no longer survives an `encode` → query parameter → `decode` round-trip, so it is not restored when filter state is rebuilt from a URL. `StateShared.applyFilters` already stripped `FilterOperator.any` before storing filters, so that half of the rule was already in effect on the main path. The rule is stated once, in a single predicate that is deliberately independent of `FilterHelper.filter`, so a future change to on-screen filtering cannot silently alter the encoded payload.

* **`FilterHelper.decode` no longer throws on a malformed payload.** The encoded filters value travels as a query parameter, so it is attacker-controlled: it can be edited, truncated, or replaced by whoever issues the request. Previously a payload that was not valid base64, not valid JSON, or whose JSON root was not a list threw a `FormatException` or a cast error out of the public API; a single malformed entry discarded the entire payload. `decode` now returns an empty list for an unusable payload and skips individual entries that fail to deserialize, keeping the ones that decoded correctly. Input length and entry count are bounded so an abusive payload cannot force unbounded parsing work. This **widens** what `decode` accepts, so it is backward compatible — every payload that decoded before decodes identically now.

### Notes

* The existing SQL generation path (`FilterHelper.toSQL`, `toSQLEncoded`, `valueFromType`, `SQLQueryType`, and `StateShared.sql`) is **unchanged**, and `queryParameters` still emits its `sql` entry. This release adds the declarative payload **alongside** the existing behavior rather than replacing it, so no consumer needs to migrate. Consumers that want to stop sending client-generated SQL should treat that as a separate, deliberate migration.

## [3.0.1] - 2026-09-10

### Added

* **`ContentContainer.spacing` for internal `Flex` layouts.** `ContentContainer` can now forward an optional `spacing` value directly to the `Flex.spacing` of its internal multi-child layout. The default remains `0`, so existing call sites keep the same behavior unless they opt in to explicit spacing.

### Fixed

* **Safe content-spacing conversions continue to use `DensitySpacing` where a fixed gap was clearly a content separator.** The existing density-aware spacing pass remains limited to obviously safe UI gaps and leaves structural, navigation-sensitive, and touch-target sizing untouched.

## [3.0.0] - 2026-09-06

### Added

* **`DensitySpacing` (`lib/helper/density_spacing.dart`) — density-aware spacing derived from `Theme.of(context).visualDensity`.** Custom layouts that hardcode a padding, gap, or fixed height do not automatically scale with `VisualDensity` the way Material widgets do. `DensitySpacing` closes that gap by reusing `VisualDensity.baseSizeAdjustment` — the same offset Material widgets use internally — via `horizontal`, `vertical`, `gap`, `all`, `symmetric`, and `only`, each with a `min` floor so a value never collapses below a usable size at compact density. `appBarExtra` additionally reports how much taller a fixed-height header (e.g. a `PreferredSize`/`Size.fromHeight`) needs to grow at a less dense/larger setting than the compact baseline, so its Material content doesn't overflow. Construct via `DensitySpacing.of(context)` or `DensitySpacing(visualDensity)`. Exported from `package:fabric_flutter/fabric_flutter.dart`.

* **`FilterMenu`, `UserAdmin`, `EditSaveButton`, `PhoneInput`, `UserAddUpdate`, `PaginationNav`, `AlertData`, `ManagedDropZone`, and `ViewAuthPage` now use `DensitySpacing` for previously-hardcoded gaps around Material controls.** Each of these had a fixed `SizedBox`/`Wrap`/`Row` gap sitting directly between buttons, chips, dropdowns, or text fields — e.g. `EditSaveButton`'s cancel/update button gap, `PhoneInput`'s country-picker/phone-field gap, `UserAddUpdate`'s inter-field spacer, `PaginationNav`'s control-row spacing and page-size dropdown gap, `AlertData`'s action-button `Wrap`, `ManagedDropZone`'s upload/clear-all button row, and `ViewAuthPage`'s phone-verification button spacers. These now scale with `Theme.of(context).visualDensity` instead of staying fixed. At the default/standard density the rendered values are unchanged; they only diverge at non-default density settings, and `DensitySpacing.gap`'s default floor of `0` still guards against a negative or collapsed gap at compact density. Generic layout spacing that isn't specifically between density-sensitive Material controls (e.g. `PaginationContainer`'s list-item spacing, icon-and-label rows, table-row dividers) was left untouched.

* **`StateShared.copy` — a typed working draft that always holds an instance of `serialized`.** The draft is always either a single model instance (`MyModel`) or a list (`List<MyModel>`), matching the shape returned by the subclass's `serialized` getter. The draft is built lazily on the first access after `data` changes and reset to `null` when `data` is `null`. Assigning a new value to `data` invalidates the draft so the next read reflects the new payload; the rebuild is deferred to the accessor rather than the setter to avoid triggering listener notifications during a widget build phase. Mutating the draft does not mutate the memoized `serialized` — `copy` calls `_freshSerialized`, which bypasses `cachedSerialize`'s memo for the duration of the call so the returned instance is guaranteed to be a separate allocation. Assigning to `copy` stores the value without notifying listeners, because the draft is local UI state and a rebuild on every keystroke would fight the existing debounce. `clear()` resets both the value and the dirty flag. Subclasses do not need any changes; they may narrow the type with `@override MyModel? get copy => super.copy as MyModel?;` (or the `List<MyModel>?` equivalent) to avoid casts at call sites.

* **`StateShared.edit` / `StateShared.set edit` — edit mode hoisted from `StateDocument` to the common base class.** Every state that extends `StateShared` — including `StateAPI` subclasses — now has edit mode. Entering edit mode (`edit = true`) invalidates the `copy` draft so the first read after entry returns a fresh instance built from the current `data`. Leaving edit mode (`edit = false`) discards the draft so a subsequent entry starts clean rather than resuming a stale session.

### Breaking changes

* `StateDocument.save()` removed. It persisted the canonical `data` snapshot rather than the `copy` draft, so after the draft-based editing model landed it round-tripped unmodified data back to Firestore and could overwrite newer server-side values with an older local snapshot. Action required: persist explicitly with `set(...)`, passing a payload you build from your own serialized draft.

* **`StateDocument.copy` (the old `Map<String, dynamic>?` edit snapshot) is removed entirely.** There is no replacement for the snapshot itself. `copy` now resolves to `StateShared.copy`, a typed working draft. Under the new model, edits are written to `copy` rather than to `data`, so `data` does not change during an edit session and a snapshot of the pre-edit `data` is not needed.

* **`StateDocument.editSnapshot` and `StateDocument._snapshot()` are removed.** These were the interim rename of the old `copy` snapshot. Consumers that relied on either name must migrate to the `copy`-based workflow.

* **`StateDocument.revert()` is removed.** The method had no callers within this package and was behaviourally identical to `edit = false` while in edit mode. The one difference — an unconditional `notifyListeners()` that fires even when not editing — is a defect that produces a spurious notification, not a feature worth preserving. The migration is mechanical.
  * **Migration:** replace every `state.revert()` call with `state.edit = false`. The observable outcome is identical in all edit-mode scenarios; `edit = false` additionally no-ops when already out of edit mode rather than notifying unnecessarily.

* **`StateDocument.editField(key, value)` is removed.** The method wrote directly to canonical `data` with no undo path, making it inconsistent with the `copy`-based draft model where `data` should remain untouched until `save()` succeeds. There is no like-for-like replacement by design.
  * **Migration:** callers staging an edit for later confirmation should mutate `copy` and call `save()` when the user commits. Callers that genuinely intend to overwrite canonical data immediately should assign `data` directly.

* **`StateDocument.set edit` override is removed.** `StateDocument` now inherits `StateShared.set edit` directly. The edit-mode toggle still works identically; the only removed behaviour is the `_editSnapshot` management, which no longer exists.

* **`StateShared.edit` shadows any `edit` member on a `StateAPI` subclass.** A consumer that declared its own `bool _edit` field and a `set edit` override on a class extending `StateAPI` now has two separate `_edit` values — the local one and the inherited `StateShared._edit`. The custom setter never calls `super.edit = value`, so the `copy` draft is never invalidated on toggle, and the two flags diverge silently with no compile error. **Action required:** delete any hand-rolled `_edit` / `edit` / `set edit` on `StateAPI` subclasses, or have the setter call `super.edit = value`.

### Security

* **Firestore `user` collection queries now carry their account scope as a filter instead of only an ordering, so a project can deny unscoped listing.** Firestore evaluates a `list` operation by matching the rule against the query's **filters**; `request.query` exposes only `limit`, `offset`, and `orderBy`. An `orderBy` does restrict which documents are returned — Firestore omits documents that lack the ordered field — but a rule cannot *require* it, so a `list` rule cannot distinguish a legitimate ordered read from an enumeration of the entire collection. The practical consequence is that a project **cannot tighten `list` on a collection at all** while any client still issues an unfiltered query against it: the tightened rule would break the legitimate screen while the attacker simply reissues the same query. Because the queries live in this package rather than in the application, the fix has to land here before any consuming project can close the gap.
  * **New `UserQuery` helper (`lib/helper/user_query.dart`).** The single place that builds `user` collection queries. `UserQuery.scopeToField` applies the `where` filter together with the matching lead ordering, because Firestore requires an inequality field to be the first ordering and a caller applying only one half gets either a runtime error or an unscoped read. `UserQuery.byGroup` scopes by group identifier, `UserQuery.isScoped` reports whether a query is constrained to an account by inspecting its **filters** rather than its ordering, and `UserQuery.collection` returns a `CollectionReference` so callers can reach a single document. Exported from `package:fabric_flutter/fabric_flutter.dart`.
  * **`UserAdmin` and `UserRolesFirebase.getUsers` scope group listings with a filter.** A group listing now carries `groups.<group> != null` (`UserAdmin`) or `roles.<group> != null` (`UserRolesFirebase.getUsers`) alongside the ordering it already applied. **The returned documents are unchanged** — Firestore already omitted documents lacking the ordered field — but the constraint is now something a `list` rule can match against. `UserAdmin`'s query construction is exposed as `resolveUserAdminQuery` so the scoping decision can be asserted without mounting the widget.
  * **Both listing entry points accept a caller-supplied query.** `UserAdmin(query: ...)` and `UserRolesFirebase.getUsers(query: ...)` replace the collection reference the package would otherwise build, so a project whose rules deny unscoped `list` can pass a query it has already narrowed. Ordering, group scoping, and `limit` are applied on top; the package never widens what the caller supplied.
  * **`StateUsers` batched lookups are now `get` operations, not a `list`.** `StateUsers.fetchUsersById` previously resolved a batch with `where(FieldPath.documentId, whereIn: uids)`, which is a **`list`** operation. It now issues concurrent `doc(uid).get()` reads, which are **`get`** operations governed by a separate rule. This lets a project keep `allow get` open for the users a caller may legitimately resolve while denying `allow list` on the collection outright. Billed document reads are unchanged (both forms bill one read per returned document) and the batch still resolves in roughly one round trip. Documents that do not exist are omitted, matching the previous `whereIn` behaviour. `StateUsers.whereInLimit` keeps its name and value (30) for API compatibility but now bounds read concurrency rather than satisfying a query restriction.
  * **Unscoped, collection-wide reads remain the default when no group and no query are supplied**, deliberately: removing them would break consumers that pin this package. Those paths require the consuming project to permit unscoped `list`. Prefer passing `group` or `query`.
* **Untrusted URLs are validated against a scheme allow-list before reaching a platform handler (`lib/helper/url_safety.dart`).** `ExpansionTable`, `JsonExplorerSearch`, and `GoogleChartContainer` render values they did not author — table cells, decoded JSON, chart links — and passed them to `launchUrl`/`launchUrlString` after nothing stronger than a parse. `Uri.parse` is not validation: it succeeds for `javascript:alert(1)` and for `file:///etc/passwd`, and the `hasAbsolutePath` check previously used by `JsonExplorerSearch` accepts both `file:///…` and `javascript:/x`. The new `UrlSafety` helper enforces an `https`/`http` allow-list plus a non-empty host (an allow-list, not a denylist, because a denylist is correct only until a platform adds another scheme), and the three widgets now render a value as tappable only when it passes. Exported from `package:fabric_flutter/fabric_flutter.dart`.
* **The APNS device token is no longer written to release logs.** `StateNotifications` logged the resolved APNS token through an unguarded `debugPrint`, which is **not** stripped from release builds. A push token is a bearer credential for delivering to a device. It now logs only that a token resolved, and only under `kDebugMode`.

#### Breaking-change assessment

**None of the above is a breaking change.** All new parameters are optional, all new API is additive, and no existing signature changed:

* Group listings return the **same documents** as before, because the added `!= null` filter selects exactly the set the existing `orderBy` already produced.
* `StateUsers.fetchUsersById` keeps its signature and its `@protected @visibleForTesting` override point; only the implementation changed. Tests that override it are unaffected.
* `StateUsers.whereInLimit` and `StateUsers.chunkUids` keep their names, values, and behaviour.

**Consumer migration — opting into scoped listing.** No change is required to keep working. To let a project deny unscoped `list` on the user collection, supply a scope:

```dart
// Before — ordered only; indistinguishable from an enumeration to a `list` rule.
UserAdmin();
await UserRolesFirebase.getUsers();

// After — scoped by group, or by a query the project has already narrowed.
UserAdmin(group: 'acme');
UserAdmin(query: myScopedQuery);
await UserRolesFirebase.getUsers(group: 'acme');
await UserRolesFirebase.getUsers(query: myScopedQuery);
```

Projects that pin this package by exact commit must bump the pin before the rule change takes effect in production.

**Known inconsistency, left unchanged deliberately.** `UserRolesFirebase.getUsers` scopes on `roles.<group>` while `UserAdmin` and `UserRoles.roleFromData` use `groups.<group>`; `UserData.roles` is a `List<String>` and `UserData.groups` is a `Map<String, String>`. Each call site was scoped on the field it already ordered by so that a security change did not silently alter a result set. Reconciling the two belongs in a separate, clearly-labelled change.

**Documented as consumer responsibilities** rather than changed here, because changing them would break existing consumers: `IframeMinimal` on native enables unrestricted JavaScript and permits every navigation request, so its `src` must be trusted content; `FirebaseStorageHelper` reads and writes Cloud Storage objects directly with no application logic in between, so path, content type, size, and read access are governed only by the project's Storage rules; and client-side role checks (`StateUser.admin`, `StateUser.accessByRole`, `UserRoles.roleFromData`) decide what to render and are never an authorization decision.

### Fixed

* **`StateUser.serialized` and `StateUsers.serialized` now expose a non-deduplicated `hadSerializationError` flag.** When JSON deserialization fails (e.g. an enum field receives an unknown value), the state sets `error` and returns a fallback value. The `error` setter uses dedup logic to avoid notifying listeners repeatedly for the same error, which is efficient but creates an observability gap: if deserialization fails identically on repeated reads, the error is reported once (from a callback) and then silently swallowed. A `hadSerializationError` bool flag is now set fresh on every read, independent of dedup, so consumers can reliably detect every failure. The flag is reset at the start of each `serialized` getter so it reflects the current state, not a stale value from a previous successful read. **This is a consumer-visible change:** code that checks `error` is unaffected, and code that reads `hadSerializationError` gains observability; the fallback value and the error message are unchanged.
* **`StateUsers.getUser` now retries lookups after network failures.** When `fetchUsersById` fails (e.g. a transient network error), failed UIDs are tracked in a `_failedUids` set. On the next call to `getUser` for a failed UID, the cached placeholder is discarded and the UID is re-enqueued for fetch, allowing retry. Documents that genuinely do not exist (present in Firestore query results but without data) are not marked as failed and are not retried. **This is a consumer-visible change:** code that calls `getUser` with a network-error UID on the second attempt now triggers a retry instead of returning a stale placeholder; the batching, dedup, and public API are unchanged.

### Added
* **`GoogleMapsSearch` now supports an injectable HTTP client factory.** Pass `clientFactory` to use a custom transport for autocomplete and place-details requests. The widget creates one client per mounted state, reuses it for both request types, and closes it on disposal; omitting the factory preserves the standard `http.Client` behavior.
* **Agent Bridge transports, authentication gate, and audit log — an external agent can now connect to a running application over a real channel, prove who it is, and leave a trail.** This layer sits on top of the transport-agnostic Agent Bridge core (below) and changes nothing about it: all access control is implemented as an `AgentAuthorizer`, and every transport funnels through one dispatcher, so a new transport cannot widen the attack surface by accident. It adds **no new dependencies** and is **inert until a host explicitly turns it on twice** — once with `AgentBridge.instance.configure(enabled: true, ...)`, and once by starting a transport.
  * **Three transports behind one entry-point shape.** `AgentBridgeServer.start({options, bridge, verifier, principals, auditSink, requireAuthenticationForDiscovery})` / `stop()` resolves through the repository's conditional-import idiom: on **native** (desktop, mobile) it binds a `dart:io` `HttpServer` that serves both a WebSocket upgrade (one JSON request per text frame) and `POST` (one JSON request per body) on the same port; on **web** — where a page cannot listen on a socket — the transport is inverted and a callable `window.fabricAgentBridge(request)` is installed via `dart:js_interop`, so Playwright, Puppeteer, a CDP client, an extension, or the console can drive the app. `AgentInProcessTransport.start(...)` mirrors the same signature for tests, embedded automation, and hosts that already own a channel (a platform channel, an MCP stdio server, a callable function), so a host can swap transports without changing its bootstrap. Every transport decodes JSON into a map, calls `AgentBridge.handle`, and encodes the result: **a malformed, non-object, or oversized payload always produces a well-formed `invalid_params` response and never an unhandled exception or a dropped connection**.
  * **Bearer token gate that reuses the existing OAuth flow and invents nothing.** The bridge implements **no login, token minting, or token refresh**. An agent obtains a normal OAuth 2.0 access token through the host's existing authorization-code flow and presents it in the reserved **`params.auth`** field of the request envelope (the `Bearer ` prefix is optional and case insensitive). `params.auth` is stripped before dispatch and is never passed to command handlers, which continue to receive only `params.params`. The native transport additionally accepts an `Authorization: Bearer` header or a `?token=` query parameter — browsers cannot set headers on a WebSocket handshake — and normalizes either into the same field, so the authorizer has exactly one place to look; an envelope token always wins, which lets one connection act for several principals. Verification is delegated to the host through `typedef AgentTokenVerifier = FutureOr<AgentPrincipal?> Function(String token)`, keeping `fabric_flutter` agnostic of Firebase or any particular backend; returning `null` or throwing denies the request, and the reason is never echoed to the caller.
  * **`AgentTokenAuthorizer`.** A real `AgentAuthorizer` that resolves the token through `AgentPrincipalResolver` — an LRU + TTL cache (5 minutes, 128 entries by default) that **never caches a rejection** and re-verifies on expiry, so a revoked token stops working promptly without a verifier call per request — denies with `unauthorized` when the token is missing, invalid, or expired, and enforces `AgentCommand.requiresRole` against the principal. The default role check passes `admin` unconditionally (`superRole`), then an exact role match, then a `<group>-<role>` requirement resolved against `AgentPrincipal.groups` (with a group `admin` passing), then a bare requirement held in any group; a custom `roleCheck` replaces those rules entirely. On approval the resolved principal is forwarded to the handler through `AgentAuthorization.allow(meta: ...)` under the keys `principal`, `principalId`, `role`, and `groups`. Because `command` is `null` for `ping` and `describe`, **discovery is gated independently** through `requireAuthenticationForDiscovery` and `requireAuthenticationForState` (both `true` by default), so a host can expose an anonymous capability listing without exposing execution — or, by default, expose nothing at all.
  * **Safety controls, restrictive by default.** A global kill switch (the core's `enabled` flag; every request answers `disabled` until a host opts in), loopback-only binding (`127.0.0.1`), port `8757`, a 64 KiB maximum request size, at most 4 concurrent connections, and a sliding-window rate limit of 60 requests per minute bucketed per principal (or per connection while anonymous), all tunable through `AgentBridgeServerOptions` (`copyWith` included). Oversized bodies answer `413`, excess connections `503`, and a non-`POST` method `405`. **Starting a transport throws an `ArgumentError` while the bridge is disabled, and throws when no verifier is supplied while the bridge still carries the permissive `AgentAllowAllAuthorizer`** (unless `requireAuth: false` is passed explicitly), so a transport can never exist ahead of the kill switch and shipping an unauthenticated bridge has to be a deliberate, visible act rather than an omission. This matters most on the web, where the transport installs a callable `window` property: a release build that never called `configure(enabled: true)` has no such property at all.
  * **Redacting audit log.** Every `invoke` — successful or not — emits one `AgentAuditRecord` (`timestamp`, `requestId`, `principalId`, `commandId`, `outcome`, `durationMs`, `params`, `errorCode`, `transport`) to an injectable `AgentAuditSink`, so hosts can forward it to Firestore, a log pipeline, or an analytics collector; `principalId` is `anonymous` when the caller presented no verifiable token, and a sink that throws is caught and reported so auditing can never fail a request. **Parameter values are never recorded**: each value is replaced by a type and size summary (`<string:3>`, `<num>`, `<bool>`, `<list:2>`, `<map:1>`, `<null>`), and a credential-shaped key (`auth`, `token`, `accessToken`, `refreshToken`, `idToken`, `password`, `apiKey`, `secret`, … matched case-insensitively with `_`, `-`, and `.` removed) becomes `<redacted>` with no size at all, so **not even a token's length leaks**. `describe`, `state`, and `ping` are not audited because they mutate nothing. Redaction, and the absence of any token substring anywhere in the emitted records, is covered by tests.
  * **New serialized models.** `AgentPrincipal` (`id`, `role`, `groups`, `scopes`, `expiresAt`, `claims`, plus `isExpired` and `roleInGroup`) and `AgentAuditRecord` with `AgentAuditOutcome`, both null-tolerant and exported from `package:fabric_flutter/fabric_flutter.dart` alongside `AgentAuditLog`, `AgentBridgeServer`, `AgentBridgeServerOptions`, `AgentDispatcher`, `AgentPrincipalResolver`, `AgentRateLimiter`, `AgentTokenAuthorizer`, and `AgentTransport`.
  * **Documented exposure model.** `docs/agent-bridge-protocol.md` carries a threat model (loopback-only default and why `0.0.0.0` is a bad idea, that the token is the only thing between a local process and full app control, that `enabled` belongs behind a remote flag rather than a compile-time constant, that the verifier is the revocation point, and that client-side role checks remain a blast-radius control rather than a security boundary) and a web exposure model stating plainly that `window.fabricAgentBridge` is reachable by any script in the page and is bounded by exactly three guarantees: the property exists only after a successful `start(...)`, `stop()` deletes it, and with the defaults an unauthenticated caller is refused on **every** method — `ping`, `describe`, `state`, and `invoke` all answer `unauthorized` and disclose neither the command catalog, the parameter schemas, the `requiresRole` values, the route list, the application name, nor any on-screen value, so a page script without a token cannot even enumerate capabilities. One known, accepted leak is documented: `invoke` with an unknown command answers `not_found` before authorization, so command identifiers are guessable.
  * **Documentation and an end-to-end test.** The wire protocol, the envelope, where the bearer token belongs, the authorization rules, the safety table, the audit shape and redaction guarantees, all three transports, and a host bootstrap snippet are specified in [`docs/agent-bridge-protocol.md`](docs/agent-bridge-protocol.md) and summarized in the README. An integration test drives a small sample application through the in-process transport end to end — authenticate, `describe`, `state`, `set_value`, `wait_for`, `tap`, `navigate` — and asserts the unauthorized and insufficient-role paths, the audit ordering and attribution, and that no token appears in any record.
* **Agent Bridge core — external agents can now discover and drive an application the way a user can.** A new, self-contained layer under `lib/helper/agent/` exposes a JSON-RPC-shaped, MCP-friendly protocol so an autonomous agent (Claude, an MCP client, a cloud workflow) can read the current screen, set any input, tap any button, navigate anywhere, and run host-registered actions. The layer is **transport agnostic and performs no access control**: `AgentBridge.handle` takes a decoded request map and returns a decoded response map, which lets a socket server, a JavaScript interop entry point, or an in-process test drive it without any protocol change. It is **disabled by default** — every request answers with the `disabled` error until a host calls `AgentBridge.instance.configure(enabled: true, ...)` — and it adds **no new dependencies**.
  * **Protocol.** Requests are `{ "id", "method": "describe" | "state" | "invoke" | "ping", "params": {...} }`; responses are `{ "id", "ok": true, "result": {...} }` or `{ "id", "ok": false, "error": { "code", "message" } }` with the error taxonomy `unauthorized` / `not_found` / `invalid_params` / `disabled` / `failed`. `describe` publishes `{ app, version, routes, commands }` and is shaped to map 1:1 onto MCP tool definitions, so a remote MCP server can wrap it later without a protocol change.
  * **Capability registry.** `AgentRegistry` (`register`, `registerAll`, `unregister`, `contains`, `byId`, `byCategory`, `withCategory`, `catalog`, `clear`) stores `AgentCommand`s — a serializable `AgentCommandInfo` paired with a handler that never crosses the transport boundary. Registering a duplicate identifier throws unless `override: true` is passed. Host applications register their own domain commands into the same registry, and a host may specialize a built-in by registering its own version *before* calling `configure`, which never overwrites an existing identifier.
  * **Built-in commands.** `navigate`, `set_value`, `tap`, `read_value`, `wait_for`, `screen_state`, and `list_commands`. `wait_for` polls a condition (`visible`, `absent`, `enabled`, `disabled`, `value`, or a route match) until it holds or its timeout elapses, so an agent can synchronize without polling screenshots. Every `invoke` runs under a timeout (30s by default, shortened per request with `timeoutMs`).
  * **Live element index.** Keyed widgets publish themselves to `AgentElementIndex` on mount, refresh on rebuild, and remove themselves on dispose, exposing `{ id, type, label, hint, value, enabled, visible }` plus an optional setter and activator. **The existing accessibility metadata is reused as the agent-facing contract** — `automationKey` is the identifier, `semanticsLabel` the label, `semanticHint` the description — so there is no parallel metadata to maintain. `InputData`, `SmartButton`, `CardButton`, and (through `InputData`) `UsersDropdown` are wired. The binding widget `AgentElement` adds **no `Semantics` node, no layout, and no rendering change**, and registers nothing at all when the identifier is absent, so the accessibility tree and the widget tree are byte-for-byte unchanged and wrapping an unkeyed widget is free. `set_value` drives an input exactly as user input would, including validation and listener notification; for date, time, and selection inputs it parses the JSON value and resolves options by value, identifier, name, or label rather than opening a platform picker.
  * **Authorization seam.** The core deliberately ships **no** authentication. `AgentBridge.configure(authorizer: ...)` accepts an `AgentAuthorizer`, which receives the decoded request and the resolved command — including its `requiresRole` — and returns an `AgentAuthorization`. The default `AgentAllowAllAuthorizer` approves everything. An approving decision may attach `meta`, which is forwarded to the command handler through `AgentCommandContext.meta`, so a future authentication layer can pass the resolved principal or role claims down without changing a single signature.
  * **Serialized models.** `AgentParam`, `AgentCommandInfo`, `AgentRouteInfo`, `AgentElementSnapshot`, `AgentRequest`, `AgentError`, `AgentResponse`, `AgentDescribeResult`, and `AgentStateResult`, all null-tolerant and exported from `package:fabric_flutter/fabric_flutter.dart` alongside the helper layer.
  * Hosts that expose the bridge beyond a trusted process **must** replace the default authorizer, and should attach `AgentNavigatorObserver.instance` to `MaterialApp.navigatorObservers` and `AppGlobal.navigatorKey` to `MaterialApp.navigatorKey` so route reporting and `navigate` work.

### Fixed
* **`StateDocument.revert()` now leaves edit mode reliably, including when nothing was edited.** `revert()` clears the `edit` flag and then restored the snapshot through `data = snapshot` as its only notification. But `copy` is a `Map.from(data)` taken when editing began, so cancelling an edit that changed nothing hands the `data` setter a *fresh but structurally equal* payload — exactly the case the setter deliberately suppresses. The flag flipped to `false` and no listener ever heard about it, leaving views bound to `edit` stuck in edit mode after a cancel. `revert()` now notifies unconditionally, because `edit` is state the `data` setter knows nothing about and cannot be responsible for publishing.
  * **This one is a genuine regression**, unlike the aliasing defects below. At `99ab64e` the guard compared with `==`, which is *referential* for `Map`, so a fresh snapshot never matched it and the notification always fired. The deep structural comparison introduced in #221 is what began suppressing it. Note that `revert()` itself arrived later, in #222, so the broken behaviour only appears where both changes are present.
  * Measured, as notifications delivered by the cancel action:

    | Scenario | `99ab64e` | after #221 | after this fix |
    |---|---|---|---|
    | Cancel **without** editing anything | 1 | **0** | 1 |
    | Cancel after editing a field | 1 | 1 | 2 |

  * **The #221 optimisation is untouched.** The setter's structural comparison is unchanged — the bottom row is identical before and after — and the fix only stops `revert()` depending on that comparison to publish an unrelated state change.
  * **The `2` is deliberate:** reverting an edit that *did* change a field notifies once from the `data` setter and once from `revert()`. The debounce coalesces those into a single rebuild outside of tests, and a redundant rebuild is the right trade for never missing the edit-mode exit. The existing test asserting a single notification was updated to pin the new count.
  * The suite missed this because every pre-existing `revert()` test changed a field first, which is the path that still worked. The no-op cancel is now covered.
* **`StateShared.data` notifies again when the assigned payload is the object the state already holds, and `StateShared.merge` no longer mutates the list it was given.** `privateData` and `privateOldData` reference the *same* instance, so the value under comparison and the baseline it is compared against are one object. Anything mutated in place is therefore already reflected in the baseline, and the guard in the `data` setter could only ever conclude "unchanged" — the notification was dropped, and no listener rebuilt. `merge()` made this reachable from inside the package: it started with `List<dynamic> newData = base;` (no copy), mutated, and returned `base`, while its callers do exactly `data = merge(base: data, toMerge: ...)` (`state_api.dart`, both the incremental-pagination path and the chunked-stream path). The setter now treats a same-instance assignment as changed rather than as identical, and `merge()` copies before mutating, so `base` is left intact and stays usable as a comparison baseline. The setter also drops any value memoized through `cachedSerialize`, which keys on `identical()` and so cannot detect a same-instance reassignment on its own — this is what left `StateUser.serialized` returning a stale `UserData` after an in-place edit.
  * **These are pre-existing latent bugs, not a regression from the `DeepCollectionEquality` change in #221.** Verified by direct comparison against `99ab64e`, the last version known to work in a consuming application, where the guard read `privateOldData == dataObject` — and `==` is *referential* for `Map` and `List`, so a same-instance reassignment was dropped there too — and where `merge()` already read `List<dynamic> newData = base;`. Both defects predate that commit. **This does not claim to explain any particular report of a state class not notifying**; it closes two demonstrable holes and adds the regression tests that should have caught them.
  * **Deduplication of structurally-equal *fresh* payloads is deliberately preserved.** A brand-new `Map` or `List` that deep-equals the current value is still ignored, so the rebuild reduction from #221 is intact and is now pinned by a test.
  * **Behavioural change worth auditing: a listener that reassigns `data` unconditionally now recurses without bound.** The previous guard compared references, so `state.data = state.data` from inside a listener was swallowed silently; it now notifies, re-enters the setter, and notifies again. Measured: under `flutter test`, where notification is synchronous, this overflows the stack, and the `StackOverflowError` is reported through `FlutterError` rather than thrown where a `try`/`catch` around the assignment could contain it; in a release build the debounce turns the same pattern into an endless timer loop that rebuilds forever instead of crashing. Nothing in this package does this. A listener that writes back to `data` must first check that the value actually needs changing.
  * **Behavioural change worth auditing: `merge()` no longer mutates its `base` argument.** It is a public method on an exported class. Every call site inside this package assigns the return value and is unaffected, but a consumer that called `merge(base: myList, ...)` and then read `myList` expecting it to have been updated in place must now read the returned list instead. The copy is shallow — entries are shared, which is sufficient because merging replaces and appends elements without mutating one — and adds no complexity class, since building the `indexById` map was already `O(base)` per call.
  * **Known limitation, unchanged:** a consumer that mutates `data` in place and *never* reassigns still poisons the comparison baseline, so a later fresh payload that deep-equals the mutated value is still deduplicated. Closing that would require an unaliasable baseline — a deep copy or a fingerprint captured at assignment time — at the cost of the #221 optimisation. After this fix no path inside this package mutates the baseline; assign a copy, as `StateDocument.editField` does.
  * **Known test gap, reported but not changed here:** `kIsTest` (`lib/variables.dart`) makes both `notifyListeners()` and `_notifyData()` return before the debounce path under `flutter test`, so any defect living in the debounce logic is structurally invisible to the current suite. The debounce code is untouched by this change.
* **`SmartButton` now fires `ButtonOptions.onTap` on buttons that have an `onTap` and no `path`.** Activation ran the callback only as a side effect of navigating, so a button configured with `onTap` alone rendered as enabled, focusable, and announced as actionable — but pressing it did nothing. `onTap` is now always invoked, and navigation still follows exactly as before when a `path` is present (including the `pop: true` replace behavior). **This is a behavioral change on upgrade:** any existing `ButtonOptions(label: ..., onTap: ...)` without a `path` was silently inert and will now run its callback, which matters most for destructive actions such as remove or delete confirmations. No call site should need to change — nobody writes an `onTap` expecting it to be ignored — but audit tap-only buttons whose callbacks were never actually reached. The fix also makes such buttons reachable through the agent bridge's `tap` command, which would otherwise have been a no-op. Covered by regression tests asserting `onTap` fires when `path` is `null`, that the `path` and `pop` behavior is unchanged, and that a button with neither remains inert.

### Accessibility
* **`CardButton` is announced as a single button.** The card previously published a plain container node, so screen readers read the image placeholder, the headline, and the description as separate, unlabeled fragments and never announced the card as actionable. The card now renders one `Semantics` node with `button: true`, the tap action, and a single label; the decorative background image is excluded from the semantics tree (`SmartImage.excludeSemantics`), and the overlay text is excluded because it is already carried by the node's label — so the whole card is announced exactly once. When `semanticsLabel` is omitted the label is derived from the visible content (`headline` and `description` joined into one sentence) instead of only `headline`, so **existing call sites get a better announcement without any change**. No parameters were added, removed, or made required: `semanticsLabel`, `automationKey`, and `semanticHint` remain optional and nullable, and the change is fully backward compatible.
* **New `LiveAnnouncer` component** (`lib/component/live_announcer.dart`, exported from `package:fabric_flutter/fabric_flutter.dart`). A small, generic helper for announcing transient state — "3 results found", "Saving…", connectivity changes — that never receives focus and would otherwise be silently missed by assistive technology. It combines a `Semantics(liveRegion: true)` node (the preferred, non-disruptive, platform-idiomatic mechanism) with `SemanticsService.sendAnnouncement` (which works even when nothing visible changed but is disruptive on Android), and **deduplicates**: the message is announced only when it actually changes, so rebuilding a hundred times with the same message announces once. A `null`, empty, or whitespace-only message announces nothing and is not an error, and also resets deduplication so restoring the previous message announces it again. Announcements are dispatched after the current frame and guarded by a `mounted` check, so an announcer disposed mid-frame never announces. Signature: `LiveAnnouncer({Key? key, required String? message, Widget? child, Assertiveness assertiveness = Assertiveness.polite, bool announce = true, bool liveRegion = true, bool announceOnMount = true})`. The optional `announceOnMount` flag (default `true`, preserving the announce-on-mount behavior) can be set to `false` to suppress the first announcement and speak only on subsequent transitions — useful when the widget is mounted with a message that reflects already-present state; when `false` the deduplication state is seeded with the current message, so a later change to a different message still announces while a rebuild with the seeded value stays silent. `announceOnMount` is purely additive and non-breaking: the default leaves every existing call site announcing on mount exactly as before.
* **`LiveAnnouncer` can now announce repeated events (`announcementTag`).** `LiveAnnouncer` deduplicates identical consecutive messages, which is correct and load-bearing for **state** ("3 results found" can rebuild a hundred times and must be spoken once) but wrong for **events**: two taps on *Send* are two distinct occurrences that happen to share the label "Message sent", and the second announcement was silently dropped, leaving screen-reader users with no confirmation that the second send happened. Consumers were working around this downstream by keying the widget on a counter (`ValueKey(sendAttempt)`) to force a state reset. The new optional `announcementTag` (`Object?`, defaults to `null`) makes the deduplication key the pair `(message, announcementTag)` instead of `message` alone: an identical message paired with a **new** tag announces again, an identical message paired with the **same** tag is still suppressed, and a `null` tag reproduces today's message-only deduplication exactly. A tag is used rather than a `forceRepeat` flag on purpose — a flag cannot distinguish a new event from an incidental parent rebuild, so it would reintroduce the spam the deduplication prevents, while a tag ties re-announcement to an explicit caller-owned event identity. It composes with `announceOnMount: false` (mount seeds both the message and the tag, so a mount-silent announcer stays silent) and with the blank-message reset path (a `null`/empty/whitespace message still clears the state). Purely additive and non-breaking: `LiveAnnouncer({Key? key, required String? message, Widget? child, Assertiveness assertiveness = Assertiveness.polite, bool announce = true, bool liveRegion = true, bool announceOnMount = true, Object? announcementTag})`. The state-versus-event distinction is now documented in the class dartdoc with a worked example.
* **Opt-in operating-system text scaling for `InitApp`.** `InitAppChild` (`lib/component/init_app.dart`) continues to render the application with `TextScaler.noScaling` by default, so **upgrading changes nothing about text sizing on any platform**. Disabling the OS text scale is deliberate: honoring it caused a layout bug on iOS, and consuming applications are sized against the fixed-scale behavior. The rationale is now documented at the call site so it is not removed by mistake. Applications that want the standard Flutter behavior can opt in with the new `InitApp`/`InitAppChild.honorSystemTextScale` flag (defaults to `false`), optionally tuning the new `minTextScaleFactor` (`kDefaultMinTextScaleFactor`, `1.0`) and `maxTextScaleFactor` (`kDefaultMaxTextScaleFactor`, `1.4`) bounds, which apply only when the flag is enabled; passing `null` to both opts out of clamping entirely. The clamping logic is exported as the standalone `clampedTextScaler` helper. Opting in is at the host application’s own risk and should follow a visual pass over every screen, especially on iOS.
* **Images and avatars are now labelable.** `SmartImage` gained the package's standard `semanticsLabel` / `automationKey` / `semanticHint` trio plus an `excludeSemantics` escape hatch for purely decorative imagery, and its loading (`downloading`) and error (`image_not_supported`/`broken_image`) placeholders announce localized state. `UserAvatar` exposes the same trio, defaults `semanticsLabel` to the user's resolved display name, forwards it into the `SmartImage` it renders, and merges the avatar, name, and presence indicator into a single announced node. All parameters are optional and nullable.
* **`Breadcrumbs` is now a navigation landmark (WCAG 2.4.8).** The trail is wrapped in `Semantics(container: true, label: ...)`, the current crumb is marked as the current location, each interactive crumb is exposed as a labeled button (non-interactive crumbs are not announced as buttons), and the `/` dividers are excluded from the semantics tree.
* **Icon-only controls have accessible names.** Added tooltips or `Semantics` labels to previously unlabeled controls in `connection_status`, `alert_data`, `expansion_table`, `logs_list`, `google_chart_container`, `filter_menu`, `json_explorer_search`, `edit_save_button`, `user_admin`, `upload_image_media`, `input_data` (the show/hide-password toggle), `flag_chip`, and `user_chip`.
* **Status changes are announced.** `SemanticsService` announcements were added for connection lost/restored (`connection_status`), alert appearance (`alert_data`), page transitions (`pagination_nav`, `pagination_container`), upload success (`upload_image_media`), dictation start/stop (`voice_dictation_button`), and authentication failures and step changes (`view_auth_page`). Announcements fire only on real transitions, never on every rebuild.
* **Forms surface errors and follow a logical focus order.** Radio inputs in `input_data` now render through `InputDecorator` so their label and `errorText` are visible and announced (validation failures were previously invisible for radio fields); `profile_edit` converted snackbar-only name validation to inline `errorText`; `update_password`, `profile_edit`, and `user_add_update` chain `textInputAction` for a sane focus order; and the verification-code field in `view_auth_page` gained `AutofillHints.oneTimeCode`.
* **Groups announce as groups.** Single-select options expose `inMutuallyExclusiveGroup` and `selected` (radio and dropdown suggestions in `input_data`, steps in `stepper_extended`), and option lists and filter chip sets carry a container label so their purpose is announced once instead of per option.
* **Assistive-technology preferences are respected.** `Tabs` disables its indicator animation under `MediaQuery.disableAnimationsOf`; `PaginationContainer` renders an explicit "load more" button instead of relying on scroll-edge detection when `MediaQuery.accessibleNavigationOf` is true; `AlertData` extends the visible duration of critical alerts for screen-reader users; and `ViewFeatured` skips its staged reveal so content is not hidden-but-present.
* **Tap targets and landmarks.** Enlarged sub-48×48 tap targets (`expansion_table` expand/collapse, `json_explorer_search` copy, `pagination_nav` arrows, `upload_image_media`), marked headings with `Semantics(header: true)` (`section_title`, `route_page`, `view_auth_page`, `view_featured`), gave raw map views a text alternative (`google_maps_preview`, `google_maps_search`), and exposed bare `GestureDetector`/`InkWell` handlers as labeled buttons.
* **New optional public parameters** (all nullable, no consumer changes required): `InitApp`/`InitAppChild.honorSystemTextScale`, `.minTextScaleFactor`, `.maxTextScaleFactor`; `SmartImage.semanticsLabel`, `.automationKey`, `.semanticHint`, `.excludeSemantics`; `UserAvatar.semanticsLabel`, `.automationKey`, `.semanticHint`; `CountryPicker`/`LanguagePicker`/`PhoneInput.semanticsLabel`, `.automationKey`, `.semanticHint` (plus `PhoneInput.countrySemanticsLabel`, `.countryAutomationKey`, `.countrySemanticHint`); `GoogleMapsPreview.semanticsLabel`; `EditSaveButton.disabledHint`; `ContentContainer.isDialog`, `.semanticsLabel`; `PopupEntry.semanticsLabel`, `.automationKey`, `.semanticHint`; `ViewAuthPage.logoSemanticLabel`. New localization keys were added to `lib/placeholder/default_locales.dart` with English and Spanish translations.

### Performance
* Fixed `StateShared.dispose()` never cancelling its debounced *data* timer (`lib/state/state_shared.dart`). `dispose` cancelled `_timerNotify` but not `_timerData`, so a state disposed inside the debounce window left a pending `Timer` that later fired `_controllerStream.sink.add(...)` and `super.notifyListeners()` on an already-disposed `ChangeNotifier` with a closed `StreamController`. Both timers are now cancelled.
* **Fixed `StateDocument`, `StateCollection`, and `StateAPI` never cancelling their active `StreamSubscription` on disposal.** None of the three subclasses overrode `dispose()`, so a Firestore snapshot listener (document or collection) or an HTTP JSON-stream subscription started by `listen()` stayed alive after the owning widget was torn down. Each snapshot or stream event that arrived afterwards called `notifyListeners()` on a disposed `ChangeNotifier`, which Flutter treats as a programming error. All three classes now override `dispose()` to cancel and null the subscription before calling `super.dispose()`. `StateDocument` and `StateCollection` also rename their internal subscription field from private to `@protected streamSubscription` so concrete subclasses and test helpers can assign a subscription set up through a mock transport without importing Firestore types.
* **Fixed four post-dispose and build-phase lifecycle defects in `StateShared` (`lib/state/state_shared.dart`).** (1) `notifyListeners()` lacked a disposed guard, so any call after `dispose()` scheduled an uncancellable `Timer` whose callback then invoked `super.notifyListeners()` on a disposed `ChangeNotifier`, tripping Flutter's `debugAssertNotDisposed` and throwing in every widget test. (2) The `error` setter and `_publishData()` each called `_controllerStream.sink.add(…)` on a `StreamController` already closed by `dispose()`, throwing `Bad state: Cannot add event after closing`. (3) `applyFilters()`'s fetch path scheduled a `Future.delayed(400ms).whenComplete(call)` with no `mounted` guard, while the structurally identical redirect path immediately below it correctly guarded with `if (!context!.mounted) return;` — an asymmetry that is an evident oversight. (4) Both synchronous-dispatch paths in `notifyListeners()` and `_publishData()` (active when `debounceTime <= 0`) called `super.notifyListeners()` during the Flutter build phase, throwing `setState() or markNeedsBuild() called during build`. For (1)–(3), `dispose()` now sets a `_disposed` flag checked by `notifyListeners()`, `_notifyData()`, `_publishData()`, `set error`, and the fetch callback; a `kDebugMode` diagnostic is emitted on the (1) path so callers who caused the notify after dispose can detect it. For (4), both immediate-dispatch paths detect `SchedulerPhase.persistentCallbacks` and defer via `addPostFrameCallback`, with the deferred callback re-checking `_disposed` because post-frame callbacks cannot be cancelled. The deferred notification settles after one extra rebuild because the `error` setter's existing change-guard (`if (_error == errorMessage) return`) suppresses the duplicate on the second build. No public API was changed and no existing behaviour outside the after-dispose and build-phase cases is affected.
* De-duplicated the memoized `serialized` implementations in `StateUser` and `StateUsers` onto the new shared `StateShared.cachedSerialize` helper (see **Added**), removing two independent copies of the same cache/token/flag bookkeeping. Behavior is unchanged, including the existing error paths, which still retry on the next read rather than caching a failure.
* Marked the two `Spacer` instances in `LoadingScreen` (`lib/placeholder/loading_screen.dart`) as `const` so they are allocated once instead of on every build.
* Fixed the N+1 Firestore read pattern behind `UserChip` (`lib/component/user_chip.dart`, `lib/state/state_users.dart`). `StateUsers.getUser` issued one `.get()` per uncached identifier and called `notifyListeners()` once per resolved document (after an artificial 500 ms delay), and `UserChip` called it from `build()` — so rendering a list of N chips produced N document reads and N full-list rebuilds, started from the render phase. Identifiers requested during the same frame are now coalesced into a single batch, resolved with chunked `whereIn` queries (30 per query, the Firestore limit), and produce exactly one `notifyListeners()` once the batch settles. A pending/in-flight guard ensures the same identifier is never read twice. `UserChip` now requests from `initState`/`didUpdateWidget` and only reads the cache in `build`. **Backwards compatible:** `getUser` keeps its signature and still returns a placeholder synchronously; the new `prefetchUsers`, `cachedUser`, `chunkUids`, `whereInLimit`, and `flushPendingUsers` members are purely additive.
* Fixed `InitAppChild` (`lib/component/init_app.dart`) registering a **new, never-cancelled** `StateUser.streamStatus` subscription on every `build()`. Because the widget was a `StatelessWidget` and the `StreamSubscription` was discarded, every rebuild stacked another listener on top of the previous ones, so analytics `setUserId` and the whole `StateNotifications` init/`getUserToken` sequence re-ran once per accumulated subscription for every `UserStatus` event. `InitAppChild` is now a `StatefulWidget` that subscribes once in `initState`, stores the subscription, and cancels it in `dispose`. The one-shot `WidgetsBinding.addPostFrameCallback` that called `StateGlobal.init()`/`StateUser.init()` moved to `initState` for the same reason.
* Fixed `InitAppChild` forcing a **complete teardown and rebuild of the entire application subtree on every rebuild**. The wrapper's key was `ValueKey('init-app-child-${status?.signedIn}-$now')` where `now` was `DateTime.now().millisecondsSinceEpoch`, so the key was different every single time and Flutter unmounted and recreated every descendant widget — discarding all their `State`, scroll positions, controllers, and re-running every `initState`. The key is now `ValueKey('init-app-child-${status?.signedIn}')`, which preserves the intended behavior (rebuild the subtree when the sign-in state flips) without the per-frame churn. The wrapper is also a `KeyedSubtree` instead of a `Container`, removing a redundant render object.
* Fixed `StateShared.data`'s de-duplication guard never actually firing for Firestore and HTTP payloads (`lib/state/state_shared.dart`). The guard compared with `==`, which is *referential* for `Map` and `List`, and Firestore allocates a fresh map/list for every snapshot — so every snapshot, identical or not, notified every listening widget in every consuming app. The setter now compares structurally with `DeepCollectionEquality` behind an `identical()` fast path, so a snapshot that renders identically no longer triggers a rebuild.
* Moved image decoding, resizing, and encoding off the UI isolate in `MediaHelper` (`lib/helper/media_helper.dart`). `resize()` and the camera capture path called `img.decodeImage`, `img.copyResize`, `img.encodeJpg`, and `img.encodePng` synchronously on the main isolate, freezing the UI for the duration (hundreds of milliseconds for a multi-megapixel photo). The work now runs through `compute()`, with the same web/failure fallback pattern already used by `StateAPI` for streamed JSON parsing.
* Fixed `PaginationContainer` (`lib/component/pagination_container.dart`) leaking its stream subscription. `initState` discarded the `StreamSubscription` returned by `listen()`, and `dispose` called `stream.drain()` — which attaches a *second* listener rather than releasing the first one — so the original subscription kept processing events after the widget was unmounted. The subscription is now stored and cancelled in `dispose`.
* Hoisted the per-build filtering and sorting out of `FilterMenu.build` (`lib/component/filter_menu.dart`). Two `O(n log n)` sorts plus a `FilterHelper.filter` pass and an option-mapping pass ran on every build — which for a filter menu means every keystroke, every chip toggle, and every ancestor rebuild. They now run in `_recomputeOptions()`, invoked only from `initState`/`didUpdateWidget`/`didChangeDependencies` when the filter collection actually changes; `build` only copies the cached active list before mutating it.
* Replaced `Query.parameters.toString().hashCode` comparisons in `StateCollection` (`lib/state/state_collection.dart`) with a structural `DeepCollectionEquality` check. Stringifying and hashing was both more expensive on large `whereIn`/`arrayContainsAny` payloads and collision-prone — a hash collision would leave a stale Firestore listener attached when the query had genuinely changed.
* Added equality guards to setters that previously notified unconditionally: `StateViewAuth.phone`, `phoneVerificationCode`, `verificationId`, and `section` (`lib/state/state_view_auth.dart`), and `StateShared.selected` (`lib/state/state_shared.dart`). These are commonly re-assigned per keystroke or from a parent rebuild with an unchanged value, and each redundant `notifyListeners()` fans out to every listening widget in every consuming app.
* Narrowed over-broad `MediaQuery.of(context)` dependencies to the specific aspect being read: `MediaQuery.platformBrightnessOf` in `InitAppChild` and `MediaQuery.devicePixelRatioOf` in `SmartImage` (`lib/component/smart_image.dart`). `MediaQuery.of` subscribes to the entire `MediaQueryData`, so both widgets previously rebuilt on every resize, rotation, text-scale change, and safe-area change.
* Narrowed the bare `import 'dart:io'` directives in `lib/variables.dart`, `lib/component/google_maps_preview.dart`, `lib/state/state_user.dart`, `lib/helper/media_helper.dart`, and `lib/helper/firebase_storage_helper.dart` to `show Platform` / `show File`, so web builds and tree-shaking only pull in the symbol that is actually used.

### Fixed
* Fixed `GoogleChartContainer` (`lib/component/google_chart_container.dart`) inflating the vertical range-slider maximum on every rebuild. The bounds guard read `if (min >= min)` — a comparison of `min` with *itself*, so it was unconditionally `true` — and therefore ran `max += (min + 100)` on every `reset()`. Because `reset()` is called from both `initState` and `didUpdateWidget`, a chart configured with, say, `min: 10, max: 200` rendered a slider that topped out at `310` instead of `200`, and the ceiling drifted further on each parent rebuild. The comparison is now `if (min >= max)`, which is what the branch was always meant to express: only widen the upper bound when the supplied range is empty or inverted. The normalization was extracted into a pure, top-level `chartRangeBounds({num? min, num? max})` helper — following the same pattern as the existing `chartRangeLabel` — so it can be verified without rendering the webview-backed chart, and is now covered by tests.
* Fixed `InputData` (`lib/component/input_data.dart`) disposing a `TextEditingController` it does not own. `textController` is assigned `widget.textController ?? TextEditingController()`, but `dispose()` called `textController.dispose()` unconditionally, destroying a controller that the *parent* created and may still read from or reuse after the field leaves the tree — any subsequent access throws `A TextEditingController was used after being disposed`. The adjacent `searchController` already had the correct ownership guard; the text controller now has the same one, so only internally created controllers are disposed. Covered by a regression test.
* Fixed `Tabs` (`lib/component/tabs.dart`) keeping a stale `TabController` when the number of tabs changes. The controller's `length` was fixed once in `initState` with no `didUpdateWidget`, so a parent that added or removed a tab left the controller describing the old count and tripped a framework assertion inside `TabBar`. The controller is now rebuilt when `tabs.length` changes, preserving the selected index. Separately, `build()` assigned `_tabController.index = widget.tabs.indexWhere((e) => e.selected)`, which is `-1` when no entry is marked selected — not a valid index — so a tab list with no explicit selection threw; the index is now clamped and skipped entirely for an empty list. The state moved from `SingleTickerProviderStateMixin` to `TickerProviderStateMixin` because recreating the controller requires a second ticker. Covered by tests.
* Fixed `ViewFeatured` (`lib/view/view_featured.dart`) leaking four of its five animation timers. All five staged `Timer`s were assigned to a single `_timer` field, so each assignment orphaned the previous one and `dispose()` could only cancel the last — the other four kept running against an unmounted state. Compounding this, `animationTrigger()` was invoked from `didChangeDependencies()`, which fires again on *every* inherited-widget change (theme, locale, media query, text scale), so each of those spawned five more timers and restarted the reveal animation mid-flight. Timers are now tracked in a list, cancelled both before a re-trigger and in `dispose()`, and the sequence starts once from `initState`.
* Fixed `ConnectionStatus` (`lib/component/connection_status.dart`) registering a new auto-dismiss callback on every build. `WidgetsBinding.instance.addPostFrameCallback` was called from inside the `StreamBuilder` builder, so every rebuild stacked another pending 10-second dismissal; each one checked `mounted` *before* its `await` but not after, so `setState` could fire on a disposed state. The dismissal is now a single cancellable `Timer` that is replaced when the banner reopens, re-checks `mounted` when it fires, and is cancelled in `dispose()`.
* Fixed `RoutePage` (`lib/component/route_page.dart`) invoking `onContextReady(context)` directly from `build()`. Consumer side effects — navigation, provider writes, analytics — therefore re-ran on *every* rebuild rather than once when the context became usable, and running them during the build phase is illegal for anything that triggers a rebuild. The callback now fires from a post-frame callback, latched so it runs once per not-ready → ready transition and re-arms if `status` goes back to not-ready. **Behavior-visible to consumers** that relied on the repeated invocation.
* Fixed `BuildContext` use across async gaps throughout the package, and re-enabled the lint that detects it (see *Changed*). Every site now guards with `context.mounted` before presenting an alert, navigating, or reading an inherited widget after an `await`: `ProfileEdit` (both `catch` blocks after the `user-actions-update` callable, and the avatar-picker failure path), `GoogleMapsSearch` (place-search and place-details failures — the `onError` callback still fires either way), `UserAddUpdate` (success alert and `Navigator.pop` after `onConfirm`), `UserAdmin` (all three remove-user outcomes), `AlertData` (post-action dismissal and navigation, which also silently fell back to a stale context), `FirebaseStorageHelper` (both upload flows, whose duplicated error branches were consolidated into one guarded helper), `StateShared.setFilters` (the 400 ms delayed redirect), and `ViewAuthPage` (14 sites across phone, Google, Apple, and anonymous sign-in, plus the policies dialog). Previously any of these could throw or act on a defunct element if the user navigated away mid-request.
* Fixed `RegexHelper.urlStrict` rejecting every top-level domain longer than 6 characters, such as `.digital`, `.services`, `.technology`, and `.photography`. The `{1,6}` cap was inherited from the legacy unanchored `RegexHelper.url`, where the trailing character class silently absorbed the overflow past 6 characters; once the pattern was anchored with `$`, the `\b` after the TLD label made the cap a hard rejection instead. The quantifier is now `{2,63}` — 2 being the real-world minimum and 63 the DNS maximum label length — which is strictly more correct than `{1,6}`. Every rejection the anchoring was introduced for is preserved. This also fixes `InputValidation.isUrlValid` and `InputValidation.validateUrl`, the only consumers of the pattern, which would otherwise have rejected customers on those domains. The legacy `RegexHelper.url` is unchanged.
* Removed a dead index-renumbering statement in `FilterMenu.build` (`lib/component/filter_menu.dart`). `activeOptions.map((e) => e.index = activeOptions.indexOf(e));` used a lazy `map` with no terminal operation, so it never executed. It was replaced with a comment rather than enabled, because enabling it would be incorrect: it mutates shared `FilterData` instances from `build`, assigns `0` to the first entry even though `FilterHelper` treats a non-positive `index` as "unset", and renumbers the locally constructed sort chip instead of the instance held in `data`. Rendering order already comes from the sort in `_recomputeOptions`, so behavior is unchanged.
* **Fixed a buggy URL validation pattern.** `RegexHelper.url` is **unanchored**, so it reported a match for any string that merely *contained* something URL-shaped — `'garbage https://example.com'`, `'xhttps://example.com'`, and `'https://example.com trailing junk'` all passed. That made it unsuitable as a form validator, which is how `InputValidation.isUrlValid` (and therefore `validateUrl`) was using it. Added the anchored `RegexHelper.urlStrict` (`^https?://...$`) and switched `InputValidation.isUrlValid`/`validateUrl` over to it. **This is an intentional behavior change:** those three inputs now correctly fail validation. Every genuinely well-formed URL that passed before still passes — verified against `https://example.com`, `http://example.com/path`, `https://example.com/a?b=c#d`, and `https://sub.example.co.uk/x`. `RegexHelper.url` itself is unchanged and still exported for backwards compatibility, but is now documented as a contains-a-URL pattern that should not be used for validation.
* Fixed `MediaHelper.getFile` (`lib/helper/media_helper.dart`) throwing `UnsupportedError` on web when a video was selected. The video-dimension probe called `File.fromRawPath` — a `dart:io` API with no web implementation — without a `kIsWeb` guard. The probe is now skipped on web, where raw-byte dimension extraction is not possible anyway.
* Fixed `VoiceDictationButton` triggering iOS `error_unknown (300)` (`kAFAssistantErrorDomain`) when a new press started a fresh recognition session before the previous session's `stop()` had finished tearing down on the platform side. The widget now guards against re-entrant starts and awaits the pending `stop()` before requesting a new `listen()` session.
* Fixed `VoiceDictationButton` surfacing `error_unknown (300)` (and similar iOS teardown noise) as a user-facing error even when the button was no longer pressed. `speech_to_text` only honors the `onError`/`onStatus` callbacks passed to the *first* `initialize()` call for the lifetime of its singleton — every later call is a no-op — so the same error listener kept receiving delayed native teardown events from already-stopped sessions. The listener now discards any error that doesn't correspond to a session currently being requested or actively listened to.
* Fixed `VoiceDictationButton` still surfacing `error_unknown (300)` even after the above fix, because the native session can also emit this code while the button is genuinely still being held (e.g. the platform's own end-of-utterance/pause detection ends the recognition task "unsuccessfully" before the user releases). `kAFAssistantErrorDomain` code 300 (like Android's equivalent catch-all) is simply the platform's generic "task finished without a match" signal, not an actionable failure — the underlying package itself only maps a handful of codes (permission/config/network/assets) to anything specific. `_handleError` now classifies error messages: benign end-of-session codes (`error_no_match`, `error_speech_timeout`, `error_busy`, `error_client`, `error_retry`, `error_request_cancelled`, `error_speech_recognizer_already_active`, `error_speech_recognizer_connection_invalidated`/`_interrupted`, and any unmapped `error_unknown (*)`) are now fully ignored; only genuinely actionable errors (permission denied, disabled recognizer, missing assets, network/server failures, unsupported locale) are still forwarded via `onError` and stop the session.
* Fixed `VoiceDictationButton` appearing to stop listening the instant the button was pressed. The previous benign-error fix still called `stop()` for benign codes, and because the persistent error listener has no way to tell which session an event actually belongs to, stale `error_unknown`/`error_no_match`-style noise from the *previous* session frequently arrived right as a new session was starting, immediately ending it. Benign errors are now fully discarded — neither reported nor treated as a reason to stop — so a fresh press-and-hold session is no longer interrupted by leftover teardown noise from the last one.
* Fixed `VoiceDictationButton` going silent (mic still showed "listening" but no further transcripts/callbacks ever arrived) after the previous fix, because on some devices `error_unknown (300)` genuinely reflects the *current* recognition task ending (e.g. the platform's own end-of-utterance/pause timeout) rather than stale noise, and fully ignoring it left `_listening` stuck `true` with a dead recognizer underneath. `_handleError` now transparently requests a fresh `listen()` task when a benign error arrives while the button is still held, instead of doing nothing, so dictation keeps going without the caller ever seeing a gap. Because each new task starts fresh recognition, already-recognized words are now committed into an accumulator before restarting so `onPartialTranscript`/`onFinalTranscript` keep reporting the full combined transcript across the restart instead of only the newest segment.
* Fixed a possible silent infinite-restart loop introduced by the auto-restart fix above: if the recognizer keeps ending benignly on every single restart attempt without ever producing one real result (e.g. a broken audio route/permission state that fails the same way every time), the button would appear stuck "listening" forever while never reporting any transcript or telling the caller why. After 3 consecutive benign restarts without a result, the error is now finally surfaced via `onError` and the session stops instead of retrying silently forever; any real result resets the counter.
* Fixed `VoiceDictationButton` letting an exception thrown by a caller-supplied callback (`onPartialTranscript`, `onFinalTranscript`, `onListeningChanged`, `onAvailabilityChanged`) propagate and crash the recognizer lifecycle. Every callback invocation is now wrapped and any failure is routed to `onError` instead (a throwing `onError` itself is caught and only logged via `debugPrint` under `kDebugMode`, since there is nowhere further to report it).
* Applied the same callback-safety pattern across the rest of the package wherever an external callback is invoked from code we control (async/listener contexts, not synchronous Flutter gesture dispatch which the framework already protects):
  * `StateShared` (`lib/state/state_shared.dart`, the base for `StateDocument`/`StateCollection`/`StateAPI`/`StateUsers`) now guards its `callback` and `onError` invocations — a throwing `callback` or `onError` no longer prevents `notifyListeners()`/`stream`/`streamError` from still publishing the update, and is only logged via `debugPrint`/`LogColor` under `kDebugMode`.
  * `PaginationContainer` and `StepperExtended` now guard their `onScrollOffsetChanged` scroll-listener callback so a throwing callback can no longer skip the pagination-detection logic that runs after it in the same listener. Both widgets now expose a new optional `onError` (`ValueChanged<String>?`) so consumers have a dedicated place to receive these (and other internal) errors instead of only a debug log; `PaginationContainer.onError` also now receives `paginate()` and stream failures that previously were only reflected in the inline error footer.
* Fixed `StepperExtended` never actually reporting scroll offset changes: `build()` created a second, unrelated `ScrollController` for the visible `SingleChildScrollView`/`Scrollbar` instead of reusing the `_controller` field that `onScrollOffsetChanged` was registered against, so the listener was permanently dead code. Both now share the same controller.

### Removed
* **BREAKING:** Removed the deprecated `OpeningHoursPeriodDate.dateTime` getter (`lib/serialized/place_data.dart`). Use `toDateTime()`, which it already delegated to and which is unchanged.
* **BREAKING:** Removed the deprecated `FirebaseStorageHelper.upload` static method (`lib/helper/firebase_storage_helper.dart`). Use `FirebaseStorageHelper.save`. This also let the file drop its now-unused `dart:io` `File` import, so the helper no longer pulls a `dart:io` symbol into web builds.

### Changed
* Made the `context` argument of `alertData` and `dismissAlerts` (`lib/component/alert_data.dart`) **optional**, and consolidated context resolution into a single new public helper, `alertContext(BuildContext?)`. `alertData` was already internally context-safe — it early-returns on a null or unmounted context — but `use_build_context_synchronously` fires on *referencing* a `BuildContext`-typed expression after an async gap and has no way to know the callee is safe. Every post-`await` `alertData(context: context, ...)` was therefore flagged despite being harmless, which pushes callers toward pointless `mounted` guards, `// ignore:` comments, or disabling the lint outright (exactly what this package had done). The fix is to stop passing a context at all: **after an `await`, call `alertData(...)` without a `context` argument** and it resolves the root context through `AppGlobal.navigatorKey`. This is not just lint appeasement — it is strictly better behavior, because the previous code *dropped* the alert when the caller's element had been unmounted, whereas the fallback still shows it. `alertContext` prefers a supplied mounted context, falls back to `AppGlobal.navigatorKey.currentContext`, and returns `null` only when neither exists, in which case the alert degrades to a `debugPrint` and returns without throwing. The three ad-hoc `AppGlobal.navigatorKey.currentContext ?? context` fallbacks previously scattered through the file now route through it. **Source-compatible:** `context` stays nullable and every existing call site that passes it keeps working unchanged — relevant given the consumer app has 259 `alertData(` call sites. Consumers must assign `AppGlobal.navigatorKey` to `MaterialApp.navigatorKey` (and `AppGlobal.snackbarKey` to `scaffoldMessengerKey`) for the contextless path to render UI; without that wiring it degrades to a log. Covered by tests.
* Simplified the `context.mounted` guards that existed *purely* to satisfy an `alertData` call in `GoogleMapsSearch`, `ProfileEdit`, `UserAddUpdate`, `UserAdmin`, `ViewAuthPage`, and `FirebaseStorageHelper` into contextless `alertData(...)` calls. Guards protecting genuinely context-dependent work — `Navigator`, `ScaffoldMessenger`, `FocusScope.of`, `AppLocalizations.of`, `setState` — were all kept. Two of these were silently swallowing behavior: the `ProfileEdit` catch blocks used `if (!context.mounted) return;`, which also skipped the trailing `loading = false`, and `UserAdmin`'s `apiError` callback is wired to `StateUser.onError`/`StateShared.onError` and so can fire long after the build that created it. `FirebaseStorageHelper._reportMediaError` now uses `alertContext` to keep localizing the message when a root context is available instead of dropping the alert entirely.
* Re-enabled the `use_build_context_synchronously` lint in `analysis_options.yaml`, which had been globally silenced with `use_build_context_synchronously: ignore`. That suppression hid 27 genuine occurrences of `BuildContext` being used after an `await` (all now fixed, see *Fixed*), and this bug class is effectively invisible in review without the analyzer. `flutter analyze` remains clean with the lint active.
* Reworked the repeated sign-in failure alerts in `ViewAuthPage` (`lib/view/view_auth_page.dart`) into a single guarded `alertSignInFailed` helper. Eleven near-identical `alertData(...)` blocks collapsed into one call site each, which is what made the missing `mounted` guards easy to overlook in the first place. The messages presented to users are unchanged.
* Replaced the prose `/// @deprecated ...` comment on `ViewAuthPage.googleClientId` with a real `@Deprecated` annotation carrying a migration message. It was only ever a doc comment, so the analyzer never surfaced it — despite the field being entirely unread since the Google Sign-In client id moved to global configuration via `GoogleSignIn.initialize` (or the `index.html` meta tag on web). The parameter still exists and is still accepted; it is simply now flagged for removal.
* Reworked `InputValidation` phone validation (`lib/helper/input_validation.dart`) to parse with `PhoneNumberUtil` (from `dlibphonenumber`) exactly like `PhoneInput.formatInput()`, instead of a length-only regex. `isPhoneValid` now returns `true` only when `PhoneNumberUtil.isValidNumber` accepts the parsed number and gained an optional `defaultCountry` (defaults to `US`) used as the region for numbers without an international `+` prefix. The previous digit-only regex validator (`validatePhone`) was renamed to `validatePhoneNoPlusSign` to make room for the new parser-backed `validatePhone`. `PhoneInput` now constructs its `InputValidation` with the selected country as `defaultCountry` so the national-number field validates against the chosen country.
* Refactored `UserAddUpdate` (`lib/component/user_add_update.dart`) to build its phone field with the dedicated `PhoneInput` component (`lib/component/phone_input.dart`) instead of a bare `InputData(type: InputDataType.phone)`. The form now gets `PhoneInput`'s country-code picker, per-country parsing/validation via `PhoneNumberUtil`, and normalized E.164-style output written back to `UserData.phone`, keeping phone entry consistent with the rest of the package. `PhoneInput` also gained a `required` flag (defaults to `false`) that is forwarded to its underlying national-number `InputData`, so the field advertises the same asterisk/pending "Required" affordances and `Semantics.hint` as other required inputs; `UserAddUpdate` passes `required: true`.

### Added
* Added `StateShared.cachedSerialize<T>(Object? source, T Function() build)` and the companion `invalidateSerialized()` (`lib/state/state_shared.dart`), a reusable memoization scaffold for the `serialized` getter. `serialized` is read many times per update — once per listening widget build plus any internal consumers — while `data` is replaced by a brand new object on every fetch, so every read previously re-ran the full `fromJson`/sort/filter conversion. `cachedSerialize` returns the previously built value while the `source` stays *identical* (reference equality, so the cache cannot go stale) and rebuilds as soon as a new payload is assigned; `clear()` invalidates it automatically. `null` sources are cached like any other value, and an exception thrown by `build` propagates while leaving the previous cache entry untouched. This replaces the hand-rolled `_serializedCache`/`_serializedCacheToken`/`_serializedCached` triple that `StateUser` and `StateUsers` each carried, and is available to every downstream state class. **Purely additive** — existing subclasses that do not call it are unaffected.
* Added an opt-in edit/revert lifecycle to `StateDocument` (`lib/state/state_document.dart`): `edit`, `copy`, `editField()`, `revert()`, and `save()`. Setting `edit = true` captures a shallow snapshot of `data` into `copy`; `editField(key, value)` applies a local unsaved change by *replacing* the payload (a direct `data[key] = value` mutation would be structurally indistinguishable from the previous value and would never notify listeners); `revert()` restores the snapshot and leaves edit mode; `save()` writes the payload — minus the `id` key, which is the document key rather than a stored field — and only exits edit mode after the write succeeds, so a failed save leaves the user's changes on screen while recording the failure through `error`. `clear()` resets both the flag and the snapshot. **Purely additive and non-breaking:** all members have defaults, and existing `StateDocument` subclasses that ignore them behave exactly as before.
* Added `clientFactory` to the `StateAPI` constructor (`lib/state/state_api.dart`). `StateAPI` recreates its `http.Client` after every request to avoid stale persistent connections, which previously discarded any injected client after the first call and made a second request unavoidably hit the network. Supplying a factory keeps a custom transport in place across those resets. `httpClient` and the existing constructor signature are unchanged; omitting `clientFactory` produces the previous behavior exactly.
* Added `lib/fabric_flutter.dart`, a public entrypoint that re-exports the package's components, helpers, state containers, serialized models, and views. Consumers can now `import 'package:fabric_flutter/fabric_flutter.dart';` instead of deep path imports. Existing deep imports are unaffected — this is purely additive. (The top-level `db` symbol, which is declared in both `state_user.dart` and `state_users.dart`, is hidden from the `state_users.dart` export to keep the barrel unambiguous; it remains reachable via a deep import.)
* Consolidated **every** regular expression in the package into `RegexHelper` (`lib/helper/regex_helper.dart`), which is now the single source of truth. All patterns are `static final RegExp` compiled once at class level — never inside a function, `build()`, or item builder — and each is documented with what it matches, what it does *not* match, and a matching/non-matching example. All existing members (`email`, `phone`, `phoneNoPlusSign`, `url`, `password`, `username`) are unchanged and backwards-compatible. Newly added: `urlStrict`, `urlInText`, `uuid`, `mimePrimaryType`, `htmlTag`, `whitespace`, `multipleSpaces`, `extraNewlines`, `formattingOnly`, `nonDigits`, `plusSign`, `phoneDeniedInput`, `phoneAllowedInput`, `decimalAllowedInput`, `intAllowedInput`, `nonAlphanumeric`, `nonAlphanumericRun`, `slug`, `slugAfterSlash`, `nonSubdomain`, `leadingSlash`, `trailingPunctuation`, `searchSanitize`, `nameSanitize`, `listSeparators`, `placeholder`, `localizationKeyPath`, `invalidLocaleChars`, and `camelCaseBoundary`. Names shared with a downstream consumer's consolidation (`whitespace`, `nonAlphanumeric`, `trailingPunctuation`, `slug`, `slugAfterSlash`, `nonSubdomain`, `urlStrict`, `urlInText`, `mimePrimaryType`) deliberately match so that consumer can drop its local copies. `slug` and `username` are intentionally kept separate — `username` is lowercase-only and bounded to 3-30 characters, `slug` is mixed-case with `-`/`_` and unbounded — and each now documents when to use the other. Duplicate private literals were removed from `input_data.dart`, `phone_input.dart`, `section_title.dart`, `logs_list.dart`, `profile_edit.dart`, `filter_menu.dart`, `app_localizations_delegate.dart`, and `gsm.dart`; three equivalent `{.*?}` placeholder patterns and two equivalent phone-input filter pairs collapsed into one canonical definition each. No validation semantics changed.
* Added an optional `limit` parameter to `UserRolesFirebase.getUsers` (`lib/helper/user_roles_firebase.dart`). The method previously read *every* document in the `user` collection with no bound. `limit` defaults to `null`, which preserves the existing unbounded behavior for current callers, and the doc comment now warns about the cost and points at `StateCollection` for pagination.
* Added `InputValidation.isUsernameValid` and `InputValidation.validateUsername` (`lib/helper/input_validation.dart`), reusing the shared `RegexHelper.username` pattern (`^[a-z0-9]{3,30}$`: lowercase ASCII letters and digits only, 3-30 characters). `validateUsername` is `FormFieldValidator<String>`-compatible and returns the new localized `validation--username` (en/es) message on failure. `UserAddUpdate` (`lib/component/user_add_update.dart`) now validates its username field with `validateUsername` and requires a well-formed handle (not merely a non-empty value) before submitting.
* Added `InputValidation.validatePhone`, a `FormFieldValidator<String>`-compatible validator that returns a localized error message chosen with a `switch` over `dlibphonenumber`'s `ErrorType` (invalid country calling code, not a number, too short, too long). Because national-number input (as entered in `PhoneInput`) usually parses successfully rather than throwing, when a parsed number is not valid the validator additionally inspects `PhoneNumberUtil.isPossibleNumberWithReason` and switches over its `ValidationResult` to still report *too short* / *too long* / *invalid country code* (treating `isPossibleLocalOnly` as too short), only falling back to the generic `validation--phone` message for otherwise-possible-but-invalid or empty/`null` input. Added the localized keys `validation--phone-invalid-country-code`, `validation--phone-not-a-number`, `validation--phone-too-short`, and `validation--phone-too-long` (en/es) to `default_locales.dart`.
* Added a `required` flag to `InputData` (`lib/component/input_data.dart`) so mandatory fields advertise themselves without callers hand-rolling per-field messaging. When `required` is `true` the field appends a colored asterisk (`theme.colorScheme.error`) to its label, shows a subtle localized "Required" helper (`label--required`) while the value is still empty (pending), and — for text-based variants that already run `AutovalidateMode.onUserInteraction` — escalates to a red `validation--required` error once an empty field is interacted with. The required/pending state is also woven into the `Semantics.hint` ("Required field, currently empty and pending input." vs "Required field.") so screen readers and autonomous agents know the field is mandatory and whether it is unfilled. An externally supplied `error` still takes precedence over the pending helper. `user_add_update.dart` now marks its first-name, last-name, and password inputs as `required`. Added `label--required` and `validation--required` (en/es) to `default_locales.dart`.
* Added `VoiceDictationButton` (`lib/component/voice_dictation_button.dart`), a self-contained, press-and-hold microphone widget built on `speech_to_text` that streams partial/final transcripts through constructor callbacks only — no `TextEditingController`, no app-level state writes. Uses a `Listener` (pointer down/up/cancel) instead of `GestureDetector.onLongPress` for immediate response, and guards against late/async recognition results after release. Tooltip labels (`label--hold-to-dictate`, `label--listening`) are resolved through `AppLocalizations`/`default_locales.dart` (en/es) instead of being hardcoded.
* Added a haptic tap to `VoiceDictationButton` — `HapticFeedback.mediumImpact` when listening genuinely starts, `HapticFeedback.lightImpact` when it genuinely stops — so the user gets tactile confirmation of press-and-hold without needing to watch the mic icon. Controlled by the new `enableHapticFeedback` constructor parameter (defaults to `true`); never re-fires for the transparent internal restarts described above, since dictation never actually stopped from the user's perspective. The button's own built-in `IconButton.enableFeedback` is now disabled to avoid a redundant, generic platform tap vibration alongside the explicit one.
* Added `AuthService` and its default `FirebaseAuthService` implementation (`lib/helper/auth_service.dart`), plus an optional `ViewAuthPage.authService` parameter, as an injectable authentication seam. The seam covers every entry point the page exposes — `signInAnonymously`, `signInWithApple`, `signInWithGoogle`, `signInWithPhoneNumber` (web/macOS), `verifyPhoneNumber` (native), `confirmPhoneCode`, `signInWithPhoneCredential`, and `signInWithCredential` — so it never has to be widened later. Every method returns `Future<void>` (or `Future<String>` for the web verification id) rather than a Firebase result type, because `UserCredential`, `User`, and `ConfirmationResult` all have private constructors and could never be faked; the Firebase-specific bookkeeping (provider construction, `currentUser` assertions, the pending `ConfirmationResult`, and the Google sign-out/token dance) moved into `FirebaseAuthService`. **Purely additive and non-breaking:** `authService` defaults to `null`, in which case the page builds a `FirebaseAuthService` and behaves exactly as before, and `view_auth_page.dart` re-exports the seam so the previously top-level `googleSignIn` and `googleProvider` symbols remain importable from their original location. The now-unused `ViewAuthPageState.webConfirmationResult` field is deprecated rather than removed.
* Added a first-class file drag-and-drop upload surface, replacing the deprecated `super_drag_and_drop` / `super_native_extensions` / `irondash_engine_context` stack with zero dependency on any of them. New public API (all re-exported from `lib/fabric_flutter.dart`): `ManagedDropZone` (`lib/component/managed_drop_zone.dart`), the dashed drop target with a staged-file list, keyboard-reachable browse button, and per-file upload status; `StateDropZone` (`lib/state/state_drop_zone.dart`) with `MediaDataUpload`/`MediaDataUploadStatus`, holding file payloads as raw `Uint8List` end-to-end (no base64 round-trip) with `addMediaIfNew` dedupe, disposal guards, and capped-concurrency uploads; `DropFileFormat` plus the `DropFileFormats` catalog, the `dropZoneFormatsGeneral`/`dropZoneFormatsMessageTemplate`/`dropZoneFormatsCallRecording`/`dropZoneFormatsContactList` presets, `extensionsForFormats`, and the `DropZoneFile` payload (`lib/helper/drop_file_format.dart`) — one MIME-plus-extensions declaration drives both drag acceptance and the `file_picker` allowed extensions, collapsing the previously hand-synced parallel lists; and `DropRegion` (`lib/component/drop_region.dart`), a conditional web/native region that implements browser drag-and-drop with `package:web` + `dart:js_interop` (document-level `dragenter`/`dragover`/`dragleave`/`drop` listeners, page-wide `preventDefault`, `RenderBox` hit-testing) on web and is a clean no-op passthrough on Android/iOS. The drop zone announces upload state through the existing `LiveAnnouncer` (see **Accessibility**). Added `FirebaseStorageHelper.saveBytes`/`saveFileData` (`lib/helper/firebase_storage_helper.dart`) for raw-byte uploads via `putData`, mirroring the existing base64 `saveFile` metadata exactly and leaving `saveFile` unchanged, and `FormatData.formatBytes` (`lib/helper/format_data.dart`) for human-readable sizes. The dashed border and byte formatting are implemented in-package, so no new third-party dependencies are introduced. Added `label--drop-zone-hint`, `label--drop-files-here`, `label--browse-files`, `label--clear-all`, and `label--upload-complete` (en/es) to `default_locales.dart`.

### Tests
* Closed the largest coverage gaps in the suite, taking overall line coverage from **38.19%** (3203/8388) to **43.57%** (3655/8388) and adding **231** tests (446 → 677). Per-area line coverage: `lib/state/` 10.60% → 31.16%, `lib/serialized/` 52.87% → 64.37%, `lib/helper/` 54.83% → 61.29%, `lib/placeholder/` 6.25% → 93.75%.
* Closed the `view_auth_page.dart` failure-path coverage gap left open by the previous tests-only pass, taking that file from **34.6%** (123/355) to **56.7%** (183/323) line coverage. The `catch` → `alertSignInFailed` branches were previously unreachable because the mocked Firebase method channel never completes `signInAnonymously`; injecting a fake `AuthService` (see **Added**) makes them reachable. `test/view/view_auth_page_test.dart` now asserts on the **rendered** alert — anonymous success, the `operation-not-allowed` copy, the generic localized failure, a plain `FirebaseException` message, phone-verification rejection, and SMS-code rejection each pin their own distinct message — verifies that a `canceled` code surfaces nothing, and disposes the page while a sign-in future is still pending before completing it, asserting `tester.takeException()` stays null so no `setState` or `BuildContext` is used after unmount.
* Added helper tests for the previously untested `HTTPRequest` (`test/helper/http_request_test.dart` — `formattedCredentials`, `headers`, `authenticated`, the full `error` fallback chain from JSON `message` → `errors[].description` → reason phrase → `error--statusCode`, `jsonDecodeAndClean`, and `response` content-type branches), `RouteHelper` (`test/helper/route_helper_test.dart` — signed-out/signed-in/admin route tables, `PopScope` on the initial route, and every null route-group fallback), `FirestoreHelper` (`test/helper/firestore_helper_test.dart` — all four timestamp representations, both with and without fallbacks, plus the `FieldValue` sentinel converters), and `ProviderHelper` (`test/helper/provider_helper_test.dart` — including that it does not register the caller as a listener).
* Added state tests for `StateAPI` (`test/state/state_api_test.dart` — endpoint/query merging, `urlClear`, exact and wildcard header filtering, request method/body encoding, authentication, the duplicate-call and error-count circuit breakers, `x-total-count` handling, and stream publication, all through a stubbed `http.Client` with no network access), `StateViewAuth`, `StateGlobal`, the new `StateDocument` edit lifecycle (`test/state/state_document_test.dart` — enter-edit, mutate, revert, save/commit, and failed-save transitions), and the new `StateShared.cachedSerialize` (`test/state/state_shared_cached_serialize_test.dart` — cache hit on an identical source, invalidation on a new source / `invalidateSerialized` / `clear`, null and empty sources, and error propagation).
* Added serialization round-trip tests for the previously untested `BaseFirestore`, `LogsData`, `UserStatus`, `NotificationData`, and `FilterData` models, each covering `fromJson`, `toJson`, a `fromJson → toJson → fromJson` round-trip, `fromJson(null)`/empty-map tolerance, and every `unknownEnumValue` fallback.
* Added `test/placeholder/` coverage for `LoadingScreen` and the `defaultLocales` table. The locale test asserts that every key provides English, that no translation is empty, that every key is namespaced with `--`, and that `{placeholder}` tokens match across languages; the sixteen deliberately English-only keys (brand names such as `label--facebook`, plus the `lorem--*` placeholders) are listed explicitly in an exception allowlist rather than silently skipped, and a companion test fails if that allowlist ever goes stale. The assertions are deliberately additive-safe — no exact key count or key set is pinned — so localization work never has to update this test.

### Documentation
* Documented in the README that `VoiceDictationButton` must be tested on a physical iOS device rather than the Simulator: the Simulator's microphone input is unreliable for `SFSpeechRecognizer` and can silently produce zero results (no error, no transcript) even though listening otherwise starts/stops normally — a Simulator/OS limitation outside the widget's control.

### Tests
* Covered `lib/view/` end to end for the first time (previously 0% line coverage), adding `test/view/view_hero_test.dart`, `test/view/view_featured_test.dart`, and `test/view/view_auth_page_test.dart`. These pin *behavior* rather than pixels: `ViewHero`'s route-argument media rendering, its `title`→`SmartImage.semanticsLabel` forwarding, and its no-URL/null-arguments fallback; `ViewFeatured`'s conditional headline/description/child/action rendering, its `onPressed` and `actionUrl` navigation callbacks, its staged reveal reaching the final opaque state, and — critically — that pending stage timers are cancelled on early dispose so a `setState` never fires on a torn-down `State`; and `ViewAuthPage`'s connectivity gating (loader while offline), provider-driven sign-in button visibility, and `IndexedStack` section transitions across the phone/verification steps. The auth-page harness intentionally seeds `StateGlobal`/`StateViewAuth`/`StateAnalytics` through `Provider` and never opens a real Firebase or network connection, relying on the `kIsTest`/`setupFirebaseForTest` pattern already established in `test/support/`.
* Added high-logic component coverage where presentational tests were missing: `test/component/pagination_nav_test.dart` exercises `PaginationNav`'s next/previous/first/last callbacks and, importantly, its boundary *disabling* (back/first disabled on the first page, next disabled when `canPaginate` is false, last disabled on the final page) so a regression that re-enables an out-of-range control is caught; `test/component/update_password_test.dart` walks `UpdatePassword`'s progressive field reveal and validation gating (new password must differ from the current one, must satisfy `RegexHelper.password`, and must be confirmed before the submit button appears) and asserts the change is deferred behind the warning dialog rather than fired immediately; and `test/component/edit_save_button_test.dart` pins the edit↔save/cancel state machine, the immediate-vs-confirmed callback branches, and the labelled/vertical presentation options.
* Added dedicated semantics coverage for interactive components that previously had none, following the established `*_semantics_test.dart` pattern: `card_button_semantics_test.dart` (label/identifier/hint plus a `labeledTapTargetGuideline` check and headline fallback), and `country_picker_semantics_test.dart`, `language_picker_semantics_test.dart`, and `phone_input_semantics_test.dart`, which assert that `semanticsLabel`/`automationKey`/`semanticHint` (and, for `PhoneInput`, the independent `countryAutomationKey`) surface as `Semantics` label/identifier/hint on the underlying `InputData` node. This guards the accessibility + automation contract these wrappers promise to forward.
* Extended `test/component/init_app_text_scaler_test.dart` with the `clampedTextScaler` cases layer 2 had not covered — an exactly-at-bound value, a single-sided minimum-only clamp, and composition with a non-linear `TextScaler` so the clamp is proven to *wrap* rather than replace an arbitrary scaler — and, more importantly, added two `testWidgets` that pump `InitAppChild` and assert what a descendant actually receives instead of only a constructor field: by default the subtree sees `TextScaler.noScaling` despite a large operating-system text scale, and it clamps only when `honorSystemTextScale` is opted in. The default case is an explicit regression guard — honoring the OS text scale caused a layout bug on iOS and the fixed-scale default has been reverted-into once already, so a change that made `InitAppChild.build` clamp unconditionally would now fail a test rather than ship.
* Extended `test/component/alert_data_test.dart` with the `alertContext` resolution case layer 1 left untested: an unmounted caller context falls back to the root context rather than resolving to the dead element or `null`, which is the exact behaviour that previously caused alerts raised from post-`await` `catch` blocks to be silently dropped.

### Dependencies
* Added `speech_to_text` ^7.4.0.

### Material 3 UI Adjustments
* **[Deprecation]** Replaced the Material-2-era `RawMaterialButton` with `InkWell`/`GestureDetector` in `lib/component/alert_data.dart`, `lib/component/input_data.dart`, `lib/component/profile_edit.dart`, `lib/component/card_button.dart`, and `lib/view/view_featured.dart`, so ripple, focus/hover state layers, and disabled styling track `ThemeData`/`ColorScheme` (issue #177).

### Cleanup
* Removed a commented-out, deprecated `MediaQuery.textScaleFactor` reference in `lib/component/smart_button.dart`.
* Reworded `lib/component/stepper_extended.dart` doc comments to drop the no-op `ThemeData.useMaterial3` conditional wording.
* Removed a stale commented-out `Theme.of(context).primaryColor.value` sample line in `lib/helper/utils.dart`.

### CI
* Added `/coverage/` to `.gitignore` so `flutter test --coverage` output is never committed.
* Bumped CI Flutter SDK version from 3.44.4 to 3.44.6.
* Bumped CI Flutter SDK version from 3.44.1 to 3.44.4.

## [2.6.0] - 2026-07-15

### Web/WASM Modernization
* **[Deprecation]** Replaced `universal_html` (`dart:html`) with `package:web` and `dart:ui_web` in `lib/component/iframe_minimal_web.dart`, removing the last `dart:html` dependency and unblocking `flutter build web --wasm` (issue #175).
* Switched the `iframe_minimal.dart` conditional export from `dart.library.html` to `dart.library.js_interop`, which is available on both the JavaScript and WebAssembly web compilation targets.

### Dependencies
* **[Fix]** Downgraded `build_runner` constraint from ^2.15.2 to ^2.15.1 to resolve version solving failure with Flutter SDK 3.44.1 (`meta` pin at 1.18.0 is incompatible with `build_runner >=2.15.2` which requires `meta ^1.18.3`).
* **[Fix]** Downgraded `intl` constraint from ^0.20.3 to ^0.20.2 to satisfy the `intl 0.20.2` pin from `flutter_localizations` in Flutter SDK 3.44.1, resolving version solving failure.
* Removed `universal_html: ^2.3.0`.
* Added `web: ^1.1.1`.

## [2.2.4] - 2026-07-15

### Dependencies
* **[Dependency Modernization]** Bumped 15 dependencies to latest versions (issue #176)
  * **`package_info_plus`**: ^9.0.1 → ^10.2.1 (major version bump; no breaking API changes)
  * Firebase suite updates (unblocks transitive `firebase_core_platform_interface` 7→8):
    * `firebase_core`: ^4.11.0 → ^4.12.1
    * `cloud_firestore`: ^6.6.0 → ^6.7.1
    * `cloud_functions`: ^6.3.3 → ^6.3.5
    * `firebase_auth`: ^6.5.4 → ^6.5.6
    * `firebase_analytics`: ^12.4.3 → ^12.4.5
    * `firebase_messaging`: ^16.4.1 → ^16.4.3
    * `firebase_storage`: ^13.4.3 → ^13.4.5
    * `firebase_database`: ^12.4.4 → ^12.4.6
  * Minor package updates:
    * `connectivity_plus`: ^7.2.0 → ^7.3.0
    * `video_player`: ^2.11.1 → ^2.13.0
    * `flutter_markdown_plus`: ^1.0.11 → ^1.0.12
    * `intl`: ^0.20.2 → ^0.20.3
  * Dev dependency updates:
    * `build_runner`: ^2.15.0 → ^2.15.2
* Pre-1.0 dependency health verified:
  * `json_explorer: ^0.1.2` — community fork of abandoned json_data_explorer; actively maintained
  * `devicelocale: ^0.9.0` — active maintenance; compatible with current SDK
  * `image_network: ^2.6.0` — maintained; complements SmartImage for network image loading
  * `omni_datetime_picker: ^2.3.2` — current and compatible with Flutter 3.44.x

### Documentation & Code Quality
* **[MAJOR]** Comprehensive codebase compliance sweep (June 2026)
  * All 41 component files now fully documented to Effective Dart standards
  * All 22 helper files reviewed and documented
  * All 15 serialized models updated with null-tolerant `fromJson` factories
  * All 10 state files reviewed for code style compliance
  * All 3 view files documented
  * Overall compliance raised from ~65% to ~95%
* Applied Effective Dart documentation standards across entire codebase:
  * Triple-slash `///` comments for all public and private API elements
  * Capitalized first sentences with proper periods
  * Third-person present-tense verb starts
  * Markdown formatting with square brackets for type references
  * Removed Javadoc-style tags in favor of prose documentation
* Enforced code style standards:
  * Single quotes for strings (`prefer_single_quotes: true`)
  * Replaced `print()` with `debugPrint()` throughout
  * Added trailing commas on multi-line function calls
  * Applied `const` constructors where possible
* Serialization improvements:
  * All `fromJson` factories now accept nullable `Map<String, dynamic>?` parameters
  * Added null coalescing (`json ?? {}`) for null-tolerant deserialization
  * 11 classes in `place_data.dart` updated for null safety
  * 2 classes in `user_data.dart` fully documented

### Infrastructure
* Added GitHub Actions CI/CD workflows for automated testing
  * `flutter analyze` runs on all PRs and pushes
  * `flutter test` runs full test suite
  * Prevents regressions in code quality standards
* Added pre-commit hooks to enforce standards locally
  * Automatic code formatting with `dart format`
  * Lint checking with `flutter analyze`
  * Documentation validation
* Updated developer documentation with Flutter-specific guidelines

### Changed
* Updated `CONTRIBUTING.md` with modern Flutter development workflow
* Added compliance validation guide (`PHASE2_VALIDATION.md`)
* Created comprehensive audit reports documenting all changes

### Fixed
* Fixed 5 critical helper files: `enum_data.dart`, `jwt.dart`, `firestore_helper.dart`, `utils.dart`, `log_color.dart`
* Fixed documentation in `AlertType` enum
* Fixed view files: `view_auth_page.dart`, `view_featured.dart`

## [2.2.2] - Previous Release

See git history for changes prior to compliance sweep.
