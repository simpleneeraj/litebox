# Contributing to Litebox

Thank you for helping. Bug reports, fixes and small improvements are all welcome.

## Before you start

- Look through the [open issues](https://github.com/simpleneeraj/litebox/issues).
- For anything large, open an issue first, so we agree on it before you write code.
- Report a security problem privately, as [SECURITY.md](SECURITY.md) explains.

Out of scope: Docker Engine API, Kubernetes, Windows, Linux and a custom container runtime.

## What you need

A Mac with Apple silicon, macOS 26 or later, Xcode 26 or later and Swift 6. Running containers also needs [Apple's container tool](https://github.com/apple/container/releases) 1.x.

## Build and test

```sh
swift test --package-path LiteboxKit
xcodebuild -project Litebox.xcodeproj -scheme Litebox build
xcrun swift-format lint --strict -r App LiteboxKit/Sources LiteboxKit/Tests
sh scripts/tests/release.sh
```

The tests that start real containers are off by default. Start the service with `container system start`, then run:

```sh
LITEBOX_REAL_ENGINE=1 swift test --package-path LiteboxKit
```

They create and delete containers, networks and volumes. Read [docs/ENGINE.md](docs/ENGINE.md) first.

## Code

- Rules belong in `LiteboxCore`. The app and the command line tool only call it.
- Reach the engine only through the `Engine` protocol. Unit tests use a fake engine.
- Run programs with a list of arguments, never a shell string.
- Never delete a volume, or stop something Litebox did not start, without asking the user.
- Every error says what happened, why, and what to do next.
- No code comments. Names and small functions carry the meaning. Keep files under 120 lines.
- Read [docs/DESIGN.md](docs/DESIGN.md) before you change a screen.
- Ask before you add a dependency.

## Pull requests

- Keep each pull request to one change, and add a test for it.
- Say what you changed, why, and how you tried it. Add a picture for a change to a screen.
- Your work is shared under the [Apache 2.0 license](LICENSE) of the project.
