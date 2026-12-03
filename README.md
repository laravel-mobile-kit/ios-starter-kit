# Laravel Starter Kit for iOS

**A SwiftUI app that signs in to a Laravel API out of the box — the demo of [Laravel Mobile Kit](https://github.com/laravel-mobile-kit/swift-sdk) and a starting point for your own app.**

![Swift 6](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white)
![Platforms](https://img.shields.io/badge/Platforms-iOS%2016%2B-blue?logo=apple)
![Xcode 16+](https://img.shields.io/badge/Xcode-16%2B-147EFB?logo=xcode&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey)

It is three projects put together:

| Part | Role |
|---|---|
| **[Laravel Mobile Kit](https://github.com/laravel-mobile-kit/swift-sdk)** | The networking and auth layer: token in the Keychain, session restoration, and the transport under the generated API client |
| **[iOSAppTemplate](https://github.com/konotori/iOSAppTemplate)** | The project this one is built from: Clean Architecture, three environments, lint/format tooling, agent guidance |
| **[laravel-api-kit](https://github.com/laravel-mobile-kit/laravel-api-kit)** | The API it talks to: Sanctum tokens, `/api/v1` routes. Our fork of [Grazulex/laravel-api-kit](https://github.com/Grazulex/laravel-api-kit) that publishes a tested OpenAPI document |

What the app does: sign in, register, request a password reset, restore the session at launch, show the profile, resend the verification email, sign out. Validation errors from the API appear under the field they belong to.

The app does not describe the API by hand. Requests, responses and every documented error are Swift types [generated from the API's OpenAPI document](#the-typed-api-client), so a change on the server that the app has not caught up with is a compile error.

## Run it

Start the API (PHP 8.4+ and Composer; SQLite by default):

```bash
git clone https://github.com/laravel-mobile-kit/laravel-api-kit.git && cd laravel-api-kit
composer install
cp .env.example .env && php artisan key:generate
touch database/database.sqlite && php artisan migrate
php artisan serve                  # http://127.0.0.1:8000
```

Then open `LaravelStarterKit.xcodeproj`, choose the **LaravelStarterKit-Dev** scheme and run it on a simulator. Create an account on the registration screen; the verification and reset emails land in the API's `storage/logs/laravel.log`.

- **Another address:** the API URL is `API_BASE_URL` in `LaravelStarterKit/Config/<Env>/<Env>.xcconfig`. A physical device needs your Mac's LAN address there, and `php artisan serve --host=0.0.0.0`.
- **Throttling:** the API allows five sign-in or registration attempts a minute; the app says so when you hit the limit.

## Where the kit is wired

| What | File |
|---|---|
| The generated client and the auth stack around it | [`Data/Network/Services/LaravelAPI.swift`](LaravelStarterKit/Data/Network/Services/LaravelAPI.swift) |
| The generated code (do not edit) | [`Data/Network/Generated`](LaravelStarterKit/Data/Network/Generated) |
| Sign in, register, sign out, session state | [`Data/Repositories/AuthRepositoryImpl.swift`](LaravelStarterKit/Data/Repositories/AuthRepositoryImpl.swift) |
| API failures → the app's own `AppError` | [`Data/Mappers/ErrorMapper.swift`](LaravelStarterKit/Data/Mappers/ErrorMapper.swift) |
| The flow that follows the session | [`Presentation/Screens/Root/RootScreen.swift`](LaravelStarterKit/Presentation/Screens/Root/RootScreen.swift) |

Only the `Data` layer imports `LaravelMobileKit` or touches the generated types. For your own endpoints, regenerate the client and add a repository that calls `api.endpoints` — see [docs/SAMPLE_FEATURE.md](docs/SAMPLE_FEATURE.md).

## The typed API client

[`OpenAPI/openapi.json`](OpenAPI/openapi.json) is the API's description, exported on the server by [Scramble](https://scramble.dedoc.co). [swift-openapi-generator](https://github.com/apple/swift-openapi-generator) turns it into `Data/Network/Generated`, which is checked in:

```swift
switch try await api.endpoints.login(body: .json(credentials)) {
case let .ok(response):                    // 200 — { user, token }
case .unauthorized:                        // 401 — wrong password
case let .unprocessableContent(response):  // 422 — messages per field
case let .tooManyRequests(response):       // 429 — with Retry-After
case .undocumented:                        // anything the document does not list
}
```

When the API changes:

```bash
# in the Laravel app
php artisan scramble:export --path=openapi.json

# here
make api-client SPEC=../laravel-api-kit/openapi.json   # take the new document, rewrite the client
make api-client-check                                  # CI: fail if the client is behind the document
```

The first run builds the generator pinned in `Tools/`, which takes a few minutes; the app's own build never does.

- **The document in this repository** comes from [our fork of `laravel-api-kit`](https://github.com/laravel-mobile-kit/laravel-api-kit), which has its OpenAPI description corrected — error bodies, dates, the bearer scheme, the `429` — and with tests on the server that hold every response to it. The API answers exactly as the original does, so the app runs against an unmodified `laravel-api-kit` too.
- **The session's user is generated too.** Laravel Mobile Kit restores the session with a loader that calls `me()` on the generated client, so the user the app keeps is `Components.Schemas.UserResource`, not a hand-written copy.

## Tests

```bash
xcodebuild test -scheme LaravelStarterKit-Dev -destination 'platform=iOS Simulator,name=iPhone 17'
```

`LiveAPITests` runs the whole stack against the running API and is skipped unless asked for: prefix the command with `TEST_RUNNER_LARAVEL_API_LIVE=1`.

## Make it your app

```bash
make bootstrap                     # install tools (Mint, SwiftLint, SwiftFormat, pre-commit)
# edit .env → NEW_PROJECT_NAME / NEW_BUNDLE_ID
make new-app                       # rename the whole project + verify it builds
```

Then set your development team in Xcode, point `API_BASE_URL` at your API, and replace `ProfileScreen` with your first screen.

## Table of Contents

- [Run it](#run-it)
- [Where the kit is wired](#where-the-kit-is-wired)
- [The typed API client](#the-typed-api-client)
- [Tests](#tests)
- [Make it your app](#make-it-your-app)
- [What's Inside](#whats-inside)
- [Requirements](#requirements)
- [Getting Started](#getting-started)
- [Project Structure](#project-structure)
- [Bundled Packages](#bundled-packages)
- [Tooling](#tooling)
- [Continuous Integration](#continuous-integration)
- [`make` Command Reference](#make-command-reference)
- [Documentation](#documentation)
- [License](#license)

## What's Inside

| Area | What you get |
|---|---|
| **Architecture** | Clean Architecture (App · Domain · Data · Presentation · Foundation) with a strict one-way dependency rule |
| **UI** | SwiftUI, `NavigationStack`-based navigation, ready-made folders for Screens / Components / Sheets / Covers / Popups / Theme |
| **Environments** | Dev · Staging · Prod — separate `.xcconfig` files **and** schemes |
| **Networking & auth** | [Laravel Mobile Kit](https://github.com/laravel-mobile-kit/swift-sdk) — client for Laravel REST APIs: Keychain token storage, session restoration, validation errors, pagination, uploads |
| **Navigation** | [NaviStack](https://github.com/konotori/NaviStack) — type-safe, interceptable SwiftUI router |
| **Logging** | [LogPipe](https://github.com/konotori/LogPipe) — structured, multi-destination logging pipeline |
| **Code quality** | SwiftLint + SwiftFormat, version-pinned via **Mint**, wired into pre-commit, an Xcode build phase, and `make` |
| **Compile health** | `-warn-long-function-bodies` / `-warn-long-expression-type-checking` flags surface slow-to-compile code (Dev only) |
| **CI** | GitHub Actions starters (rename `*.yml.example` to enable):<br>• **`ci.yml`** — lint · test · duplicate-image gate, with Mint & SPM caching.<br>• **`hygiene.yml`** (weekly) — unused images · dead code · self-test.<br>Layered-gates rationale in [docs/CI.md](docs/CI.md). |
| **CD** | **Not included by design** — code signing & distribution (TestFlight, fastlane, …) are environment-specific, so they're left for you to add. |
| **Hygiene** | Duplicate / unused images, an oversized-asset pre-commit guard, and unused Swift code (Periphery) — see [docs/IMAGE_HYGIENE.md](docs/IMAGE_HYGIENE.md) & [docs/DEAD_CODE.md](docs/DEAD_CODE.md) |
| **Scaffolding** | `make new-app` renames the entire project (folders, target, schemes, bundle IDs, `@main` struct) from one config file |
| **AI agents** | • **[`AGENTS.md`](AGENTS.md)** — tool-neutral guide (Claude Code, Cursor, Copilot, Codex, …) giving any agent the verify loop, conventions, and guardrails up front; a one-line `CLAUDE.md` bridges it for Claude Code, and `make new-app` keeps it in sync.<br>• **[`.mcp.json`](.mcp.json)** — a Claude Code agent gets build/test/run-sim + screenshots (XcodeBuildMCP) and live Apple-docs lookup (sosumi) out of the box.<br>• **`PreToolUse` guard hook** ([`.claude/`](.claude/)) — hard-blocks agents from editing `.pbxproj`/`.entitlements`/`.storyboard`/`.xib` (Claude Code; other agents honor it via `AGENTS.md`); humans editing in Xcode are unaffected. |
| **Testing** | Swift Testing: view model, error mapping and API contract tests, plus an opt-in run against the live API |

## Requirements

| | Minimum |
|---|---|
| iOS | 16.0 (uses SwiftUI `NavigationStack`) |
| Swift | 6.0 |
| Xcode | 16.0 (filesystem-synchronized groups + native `.editorconfig` support) |
| Tooling | [Homebrew](https://brew.sh) (bootstrap installs the rest) |

## Getting Started

### 1. Install the toolchain (once per machine)

```bash
make bootstrap
```

Installs [Mint](https://github.com/yonaskolb/Mint), the pinned SwiftLint/SwiftFormat versions (from `Mintfile`), and `pre-commit` (and installs the git hook).

### 2. Create your app

Edit **`.env`**:

```bash
NEW_PROJECT_NAME=MyApp                 # hyphen-free (becomes Swift type names)
NEW_BUNDLE_ID=com.yourcompany.myapp
```

Then:

```bash
make new-app
```

This renames the source folder, `.xcodeproj`, schemes, target, module, `@main` struct, and bundle IDs, then **builds the result to verify nothing was missed**. Open `MyApp.xcodeproj` from the new folder and run.

> ⚠️ Use a **hyphen-free** name. A hyphen becomes an underscore in Swift type names (e.g. `my-app` → `my_appApp`) and trips the SwiftLint `type_name` rule.

### 3. Add the SwiftLint build phase (one-time, in Xcode)

For in-editor, click-to-navigate lint warnings on the files you change:

1. Target → **Build Phases** → **+** → **New Run Script Phase** → name it `SwiftLint (incremental)`.
2. Script: `bash "${SRCROOT}/scripts/run-swiftlint-incremental.sh"`
3. Uncheck **"Based on dependency analysis"**.

(`ENABLE_USER_SCRIPT_SANDBOXING` is already set to `NO` so the script can run `git`/`mint`.)

## Project Structure

```
MyApp/
├── App/                 # Composition root: @main entry, AppDelegate, DI container (AppContainer)
├── Config/              # Per-environment .xcconfig (Dev / Staging / Prod)
├── Domain/              # Pure business logic — no framework dependencies
│   ├── Models/
│   ├── UseCases/
│   └── RepositoryProtocols/
├── Data/                # Implementations of the Domain protocols
│   ├── Network/         #   Generated API client + its setup (built on Laravel Mobile Kit)
│   ├── Database/
│   ├── Repositories/
│   └── Mappers/         #   Generated type / entity ↔ Domain model
├── Presentation/        # SwiftUI UI layer
│   ├── Screens/         #   Flow-level screens
│   ├── UIComponents/    #   Reusable, app-agnostic components
│   └── Views/ Theme/ Modifiers/ Navigation/ Sheets/ Covers/ Popups/ Alerts/ Extensions/
├── Foundation/          # Shared, app-wide helpers
│   ├── Extensions/      #   Swift/SwiftUI/Foundation extensions
│   └── Helpers/         #   Stateless utilities
└── Resources/           # Assets, fonts, localizable strings, media
```

**Dependency rule (one-way):** `Presentation → Domain ← Data`. The `App` layer is the only place that wires everything together. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/FOLDER_STRUCTURE.md](docs/FOLDER_STRUCTURE.md).

> Empty skeleton folders keep a `README.md` (excluded from the build target) so the structure is preserved in git and visible in Xcode. Replace them with real files as you go.

## Bundled Packages

The app depends on three Swift packages (resolved via SPM):

| Package | Role |
|---|---|
| **[Laravel Mobile Kit](https://github.com/laravel-mobile-kit/swift-sdk)** | Networking and authentication against a Laravel API — Codable requests, token storage, session restoration, validation errors, pagination, uploads, retries. |
| **[NaviStack](https://github.com/konotori/NaviStack)** | Navigation — centralized, type-safe SwiftUI router with a two-phase interceptor pipeline (auth guards, analytics, locks). |
| **[LogPipe](https://github.com/konotori/LogPipe)** | Logging — one API for every layer, structured events, per-destination levels, redaction, crash-reporter facade. |

A full vertical-slice example wiring all three is in [docs/SAMPLE_FEATURE.md](docs/SAMPLE_FEATURE.md).

## Tooling

Code quality is enforced by **SwiftFormat** (style, auto-fixed) and **SwiftLint** (safety/logic, blocks), version-pinned with **Mint** so every teammate and CI use identical versions. The two are deliberately separated — SwiftFormat owns style, SwiftLint owns everything else — to avoid conflicts.

| Stage | What runs |
|---|---|
| **While coding** | Xcode build phase lints changed files → navigable warnings |
| **On commit** | `pre-commit`: SwiftFormat auto-fixes, SwiftLint (strict) blocks, image-size guard |
| **On demand / CI** | `make verify` (local) · `make verify-github` (CI — same gate with inline PR annotations) |

Full details — version bumps, the SwiftFormat/SwiftLint split, the image-size guard, `.editorconfig`, and the compile-time warning flags — are in **[docs/TOOLING.md](docs/TOOLING.md)**.

## Continuous Integration

**`.github/workflows/ci.yml` is live** in this repository. The weekly **`.github/workflows/hygiene.yml.example`** is still a starter: rename it to `hygiene.yml` to enable it.

> **CD is intentionally not set up.** Code signing, provisioning, and distribution (TestFlight / fastlane / Xcode Cloud) are environment-specific and credential-bound, so the template leaves them to you rather than ship something you'd have to rip out.

CI is organised as **layered gates** — each check runs at the moment that fits its speed, scope, and noise. The reasoning behind the structure is in **[docs/CI.md](docs/CI.md)**:

| Layer | Runs | Checks |
|---|---|---|
| pre-commit | every commit | SwiftFormat · SwiftLint · image-size guard |
| PR — `ci.yml` | every push / PR | lint · test · duplicate-image gate |
| push to `main` — `ci.yml` | merge / direct push | duplicate-image (whole-project) |
| weekly — `hygiene.yml` | schedule | unused-image scan · dead-code scan · tool self-test |

**`ci.yml` jobs** (run in parallel):

| Job | What it does |
|---|---|
| **lint** | `make verify-github` — SwiftFormat `--lint` + SwiftLint `--strict`. No Xcode, so it returns in seconds and posts inline PR annotations. |
| **test** | Checks the generated API client matches `OpenAPI/openapi.json` (`make api-client-check`), builds the `-Dev` scheme and runs the unit tests via `xcodebuild`, piped through `xcbeautify`, then uploads the `.xcresult` bundle. |
| **duplicate-images** | Soft gate (cheap Ubuntu runner, no Xcode): on a PR fails only on duplicate images it *introduces*; on a push to `main` fails on *any* duplicate (the whole-project backstop). |

**`hygiene.yml` jobs** (weekly, advisory — these never gate):

| Job | What it does |
|---|---|
| **unused** | Unused-image scan (FengNiao). See [docs/IMAGE_HYGIENE.md](docs/IMAGE_HYGIENE.md). |
| **dead-code** | Unused Swift code ([Periphery](https://github.com/peripheryapp/periphery), tuned in `.periphery.yml`). See [docs/DEAD_CODE.md](docs/DEAD_CODE.md). |
| **self-test** | Guards the image tools against regressions (runs on every change to them). |

Duplicates are handled by the `ci.yml` gate above, so there is no weekly duplicate scan.

Out of the box it gives you:

- **Cached, pinned tooling** — the Mint binaries (keyed on `Mintfile`) and resolved SPM checkouts (keyed on `Package.resolved`) are cached, so runs reuse the exact versions everyone else uses and skip re-resolving packages.
- **Latest stable Xcode** — via `maxim-lobanov/setup-xcode@v1` (`latest-stable`); swap in an explicit version for byte-reproducible builds.
- **Debuggable failures** — `TestResults.xcresult` is uploaded on every run and `xcodebuild.log` on failure; open the bundle in Xcode to inspect failing tests.
- **Sensible scheduling** — `concurrency` cancels superseded runs and `timeout-minutes: 30` caps a hung job.

> ⚠️ **`Package.resolved` is committed** (the `.gitignore` no longer ignores it) — the SPM cache key and reproducible builds depend on it. If you scaffolded with `make new-app`, update `PROJECT` / `SCHEME` and the `Package.resolved` path in the cache key (the rename script doesn't touch CI YAML).

A commented **"Production tuning"** block at the bottom of the workflow covers the next steps as the project grows — parallel test sharding, a simulator/OS matrix, code coverage, a Release smoke build, and required status checks. Full walkthrough in **[docs/TOOLING.md → Adding CI](docs/TOOLING.md#adding-ci)**.

## `make` Command Reference

```
make bootstrap     Install Mint + tools + pre-commit hooks
make new-app       Scaffold a new app from .env (rename + verify build)
make fix           Format + auto-fix lint (run before committing)
make verify        Full read-only gate for CI (format check + strict lint)
make verify-github Same gate, with inline GitHub Actions PR annotations
make lint          SwiftLint (warnings only)
make lint-strict   SwiftLint --strict (fails on any warning)
make format-run    SwiftFormat (format all files)
make format-check  SwiftFormat (check only)
make versions      Print pinned SwiftLint / SwiftFormat versions
make help          List all commands
```

## Documentation

| Doc | Contents |
|---|---|
| [AGENTS.md](AGENTS.md) | Entry point for AI coding agents — the verify loop, conventions, and guardrails (tool-neutral; bridged to Claude Code via `CLAUDE.md`) |
| [ARCHITECTURE.md](docs/ARCHITECTURE.md) | Clean Architecture, dependency rule, data flow, DI, modularization |
| [FOLDER_STRUCTURE.md](docs/FOLDER_STRUCTURE.md) | What each folder is for |
| [CONVENTIONS.md](docs/CONVENTIONS.md) | Naming, file placement, error handling |
| [TOOLING.md](docs/TOOLING.md) | Lint/format/Mint/pre-commit/build-phase/compile-flags setup |
| [CI.md](docs/CI.md) | CI philosophy — layered gates, gate vs advisory, where a new check belongs |
| [IMAGE_HYGIENE.md](docs/IMAGE_HYGIENE.md) | Duplicate / unused / oversized image checks — what each covers and the CI wiring |
| [DEAD_CODE.md](docs/DEAD_CODE.md) | Periphery unused-Swift-code scan — the false-positive rules and what needs manual `// periphery:ignore` |
| [USAGE.md](docs/USAGE.md) | Day-to-day workflow and scaffolding details |
| [SAMPLE_FEATURE.md](docs/SAMPLE_FEATURE.md) | An end-to-end feature across all layers |
| [CHECKLIST.md](docs/CHECKLIST.md) | Step-by-step checklist for adding a feature |

## License

[MIT](LICENSE). Built from [iOSAppTemplate](https://github.com/konotori/iOSAppTemplate) © konotori.

This is an independent open-source project, not affiliated with Laravel Holdings Inc.
