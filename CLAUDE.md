# Litebox

Open-source Mac app and CLI that runs a project's containers on Apple's `container` tool.

Read `docs/PLAN.md` for the build plan and `docs/DESIGN.md` before any screen. The shared rules come from SwiftKit through `~/Apps/CLAUDE.md`; this file wins where it differs.

## Requirements

macOS 26, Apple silicon, Swift 6, Apple `container` 1.x installed.

## Commands

- Core tests: `swift test --package-path LiteboxKit`
- Core tests with real containers: `LITEBOX_REAL_ENGINE=1 swift test --package-path LiteboxKit`
- Command line tool: `swift run --package-path LiteboxKit litebox --help`
- App: `xcodebuild -project Litebox.xcodeproj -scheme Litebox build`
- Rules audit: `sh ~/.claude/skills/swift-clean-code/scripts/rules.sh App`

## Rules

- All logic goes in LiteboxCore. The app and CLI only call it.
- Reach the engine only through the `Engine` protocol. Unit tests use a fake engine.
- Run processes with an argument array. Never build a shell string.
- Before using a `container` flag, check `container <command> --help`.
- Decode JSON leniently: unknown fields must not fail. Save real output as fixtures.
- State comes from container labels. Do not add a database or a daemon.
- Never delete a volume or stop a process Litebox did not start without explicit consent.
- Every user-facing error has: what happened, why, and a next step.
- Every command that prints data supports `--json`.
- Write a test with each change. Run the tests before saying it is done.
- The product name comes from `Product.name` in code and from the target name in Xcode.

## Where the shared iOS rules do not apply

- This is a Mac app: no touch targets, haptics, tab bar, StoreKit or ProMotion key.
- The app is not sandboxed, because it runs the `container` command.
- Custom-drawn UI is allowed only for the server stack, in `App/Design/Server`.

## Out of scope

Docker Engine API, Kubernetes, Windows, Linux, a custom runtime.
