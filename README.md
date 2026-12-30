<div align="center">

<img src="docs/images/icon.png" alt="Litebox icon: a glass case holding a lit bay above two servers, one of them running" width="128">

# Litebox

**Your whole project, running with one click.**

A native Mac app for starting a project's containers together, built for Apple's [`container`](https://github.com/apple/container) tool.

![Status: in development](https://img.shields.io/badge/status-in_development-F2B01E)
![macOS 26 or later](https://img.shields.io/badge/macOS-26%2B-141618)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138)
[![License: Apache 2.0](https://img.shields.io/badge/license-Apache_2.0-12805C)](LICENSE)

<picture>
  <source media="(prefers-color-scheme: light)" srcset="docs/images/running-light.png">
  <img src="docs/images/running-dark.png" alt="Litebox showing four running services as a stack of servers: web, api, cache and db" width="820">
</picture>

</div>

> [!IMPORTANT]
> **Litebox is in development.** The app and the `litebox` command can run a folder with a `compose.yaml` on Apple's `container` tool, if you build them yourself. There is no download yet. Follow the [milestones](https://github.com/simpleneeraj/litebox/milestones) to see what is next.

## The idea

A project is rarely one container. It is a website, an API, a cache and a database that have to start in the right order and find each other.

Litebox shows them as one stack of servers. Press Start and the stack opens, each service lights up as it becomes ready, and the site is one click away. Each kind of service has its own hardware, so you can tell a database from a cache at a glance.

| Look inside a service | Fix a port that is taken |
| --- | --- |
| ![The api service selected, with its addresses, memory and logs](docs/images/service.png) | ![A blocked database with three ways to fix the port](docs/images/port.png) |

## What works today

In the app:

- Open a folder with a `compose.yaml` and run it on Apple's `container` tool
- Start and stop a whole project from the window or the menu bar
- See each service's address, memory and logs, and open a terminal inside it
- See changes made with the `litebox` command within two seconds
- Choose a fix when a port is already in use
- Start Apple's `container` tool when it is off, and get a link to its installer when it is missing
- Switch between projects from the title bar
- Light and dark mode, and Reduce Motion

In the core, covered by unit tests, and by tests that start real containers where it matters:

- Read `compose.yaml` and build or download each image
- Start services in order and wait until each one is ready
- Reach other services by name, without an administrator password
- Restart a service that crashes, and stop trying after five times in a minute
- Find running projects again after a crash or a restart, without a database
- Explain a failed image download, and run Intel-only images through Rosetta
- Hide passwords, tokens and keys in logs, errors and JSON

In the command line tool:

| Command | What it does |
| --- | --- |
| `litebox up` | Starts the project, prints its addresses and stays open. Ctrl-C stops it and keeps its data |
| `litebox up --detach` | Starts the project and returns once everything is ready |
| `litebox down` | Stops the project and keeps its data. `--volumes` also deletes its volumes, after asking |
| `litebox ps` | Shows the project's services |
| `litebox logs web -f` | Follows one service's log |
| `litebox shell web` | Opens a shell inside a service |
| `litebox open` | Opens the site in the browser |
| `litebox doctor` | Checks this Mac, Apple's tool and the network, with a next step for each problem |

Run them in the project's folder, or name it with `--project`. `up`, `down`, `ps`, `logs` and `doctor` print JSON with `--json`.

To try it, start one of the projects in [`Examples`](Examples): Node with Postgres, Laravel with MySQL, or Python with Redis.

```sh
litebox up --project Examples/python-redis
```

Restarts work only while the app or `litebox up` is open. Litebox has no background service, so nothing restarts a service after you quit, or after `litebox up --detach` returns.

## What is coming

| Release | Plan |
| --- | --- |
| **0.1** | Real containers, `compose.yaml` support, and `litebox up`, `down`, `ps`, `logs`, `shell`, `open` and `doctor` |
| **0.2** | Start a folder that has no Compose file, share a site with a temporary public link, or forward your own domain to a service's port |
| **0.3** | Local names such as `web.chai-shop.test`, without port numbers |
| **0.4** | Bring images and volumes over from Docker Desktop |

Every piece of work is an [open issue](https://github.com/simpleneeraj/litebox/issues).

## Principles

- **Projects, not containers.** You start a project. Litebox works out the rest.
- **One core.** The app and the command line tool share the same Swift package, so they always agree.
- **Errors with a fix.** Every failure says what happened, why, and what to do next.
- **Your data is yours.** Stopping a project will never delete its data.
- **Light.** Native SwiftUI, no web view and one small outside library, for reading YAML. The optimised app is about 5 MB.

## Build it

You need a Mac with Apple silicon, macOS 26 or later, and Xcode 26 or later.

```sh
git clone https://github.com/simpleneeraj/litebox.git
cd litebox
xcodebuild -project Litebox.xcodeproj -scheme Litebox -configuration Release -derivedDataPath build build
open build/Build/Products/Release/Litebox.app
```

Build the command line tool:

```sh
swift build --package-path LiteboxKit -c release --product litebox
"$(swift build --package-path LiteboxKit -c release --show-bin-path)/litebox" --help
```

Run the tests:

```sh
swift test --package-path LiteboxKit
```

To include the tests that start real containers, install [Apple's container tool](https://github.com/apple/container/releases) and set `LITEBOX_REAL_ENGINE=1`.

## Find your way around

| Folder | What is in it |
| --- | --- |
| `LiteboxKit` | `LiteboxCore`, which holds every rule, the `litebox` command, and their tests |
| `App/App` | Entry point, main window and menus |
| `App/Design` | Colours, spacing, shared parts and the server drawing |
| `App/Features` | One folder per screen |
| `App/Services` | The project store and the sample engine |
| `Examples` | Three small projects to try |
| `scripts` | Signing and packaging a release |
| `docs` | Design and engine notes |

## Out of scope

Docker Engine API, Kubernetes, Windows, Linux and a custom container runtime.

## License

[Apache 2.0](LICENSE). Litebox is an independent project and is not affiliated with Apple.

Compose files are read with [Yams](https://github.com/jpsim/Yams), under the MIT license. The command line tool uses Apple's [Swift Argument Parser](https://github.com/apple/swift-argument-parser), under Apache 2.0.
