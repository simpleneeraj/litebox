# Engine notes

Tested with Apple `container` 1.8.0 on macOS 27.0.1.

## How services find each other by name

Every project gets its own network and its own hosts file on the Mac. The file is mounted at `/etc/hosts` in each service, and Litebox rewrites it whenever a service starts.

| Option | Plain `db` works | Admin password | After `db` restarts |
| --- | --- | --- | --- |
| Shared hosts file (chosen) | Yes | No | Works once the file is rewritten |
| Hosts entry written inside the container | Yes | No | Lost when the container restarts |
| Network alias with a search domain | Not without a local DNS domain | Yes, once | Not tested |

- The file is rewritten in place. Replacing it with a new file makes `/etc/hosts` disappear inside running containers.
- The file keeps its length, and each name keeps its line. A running container can read new text at the old length for up to a second, which cuts off the end. That once hid `db` from a service that was starting. So each address is padded to 15 characters, and a service without one gets a `#` line.
- A restarted service can get a new address, so the file is refreshed on every start.
- A running container can see the old file for up to one second after a change. Services that start later read the new file at once.
- A mounted file hides the entry Apple's tool adds for the container's own hostname, so Litebox adds it back.

## Differences that affect Litebox

- There is no health check or restart option, so Litebox does both. See below.
- `container inspect` leaves out the exit code of a stopped container. Litebox reads it from `container logs --boot`.
- Every service has a 1 GB memory limit unless told otherwise.
- Postgres cannot use a Mac folder for its data, because it is not allowed to change the folder's owner. Use a named volume.
- A new named volume contains `lost+found` and none of the image's files. Litebox removes the first and copies the second when it creates a volume, as Docker does. An image without a shell gets an empty volume.
- `container build --quiet` never returns when its output goes to another program. Litebox uses `--progress plain`.
- Files written outside a volume are lost when a container is replaced, and changing a setting replaces the container.

## Projects cutting each other off before macOS 27.3

On macOS older than 27.3, starting project A, stopping it, starting B and then starting A again cuts off B's network. This is a macOS bug, tracked in [apple/container#2051](https://github.com/apple/container/issues/2051) and fixed in macOS 27.3. We reproduced it with Apple's tool alone on macOS 27.0.1.

Apple's image builder can trigger it too, because it uses its own network. Litebox prepares volumes without a network so that step cannot. Restarting B does not help: B comes back and A is cut off instead. Update to macOS 27.3, or run one project at a time.

## Starting, checking and restarting

- A service starts once everything in its `depends_on` is ready. If one fails, only the services that need it are held back.
- Ready means the health check passes. Without one, it means the service listens on its port, read from `/proc/net/tcp` inside the container. A port open only to the container itself does not count.
- A service with no known port, or an image without `cat`, counts as ready after running for two seconds.
- A service gets two minutes to open its port, or the time its health check allows.
- After five stops in a minute Litebox gives up and shows the last 20 log lines.
- `restart` works only while Litebox is open. With `restart: always`, a container stopped from outside Litebox is started again. One stopped by another Litebox window or command is not: each stop is written to a small `stopped` file next to the project's hosts file, for crashed services too, and the next start removes it before anything else, so a start that fails is not mistaken for a stop.
- A job that exits with code 0 counts as finished, and services that need it can start. The `service_completed_successfully` condition is not supported yet.

## Ports that are taken

Before each start Litebox checks every port the service opens on the Mac. If one is taken, the service is blocked and nothing is built or replaced.

- Apple's tool says only that the address is in use. It also opens a port on `127.0.0.1` without an error when another program, such as AirPlay on 5000, holds it on every address.
- `lsof` names the program. If another container holds the port, its service and folder are named instead.
- `lsof` hides programs of other users, such as a Postgres installed for the whole Mac. Litebox finds those by connecting to the port, and cannot name them. This does not work for UDP, where Apple's error is shown.
- `netstat` names every program, but macOS leaves out the TCP ports when an app such as Litebox runs it. It works only from a terminal.
- Apple's tool cannot open ports below 1024 on `127.0.0.1`. Instead of port 80 Litebox offers 8080.

The chosen port is saved in the label `litebox.port-choices`, such as `5432:5433` or `5432:closed`. The first number is the port in the Compose file, so changing it there drops the choice. Removing the container drops it too. The port between services never changes.

## Rebuilding the state

Labels on the containers are the record: project, folder, service, chosen ports and a hash of the settings. The only other note is which services Litebox stopped on purpose.

- When Litebox opens, a service counts as running if its container runs and is ready. One that is not ready yet is waited for, as in a normal start.
- A container made with other settings than the Compose file has now asks for a restart.
- A stopped container counts as finished only if it exited with code 0 and belongs to this start. A running service needs it, or it started after the first running one. If every running service was restarted since, the job counts as off and *Start the Rest* runs it again, as each normal start does.
- Everything else counts as off. A project with some services running offers to start the rest or stop.
- Cancelling a start lets a `container run` or `container start` that has begun finish first, so the stop that follows finds its container. Any other command is asked to end, waited for, and forced to end after five seconds.
- The test containers of `litebox doctor` have no folder label, so the app does not list them as a project.
- A volume being filled is removed if the start is cancelled. If Litebox itself is killed in that moment, the volume can stay half filled.

Each project has a lock file, held while it is started, restarted, stopped or deleted. A second window or command gets a clear error. macOS frees the lock if Litebox crashes.

## Keeping the app in step

The app shows a change made by the `litebox` command, or with Apple's tool, within two seconds. It asks for nothing while nothing changes.

- macOS tells Litebox when a file changes in its own support folder or in the tool's `containers` folder. Starting, stopping and removing a container, and a crash, each change a file there. Writing to the log or a volume does not. Apple’s file events report only to a dispatch queue, so `FolderEvents` is the one place that uses one instead of async and await.
- After each change the app looks twice, a second apart, and goes on looking once a second while a service is starting, or while a crashed one waits for a command that holds the project’s lock. It also looks after sleep and after a network change.
- The app only watches a start it did not make. It takes the project's lock only to restart a service that crashed.
- `litebox up` holds a `keeper` file while it stays open. As long as one is held, the command restarts crashed services and the app does not. The command also looks after services that something else started once they are ready.
- A restart after a crash starts the same container again, even if its settings differ from the ones the command read when it opened. Such a container counts as ready after two seconds, because its port and health check are not known.
- If the Compose file was edited, the app reads it again at the next change. If it now has settings Litebox does not support, the app keeps the old version until the project is started. It also keeps the old version while a start, stop or restart is under way, and when the project’s `name` changed while its containers may still run, because they carry the old name. Stop the project, then start it to use the new name.
- Variables from the shell that `litebox up` runs in are unknown to the app. If the Compose file uses one, the app can say that a service runs with older settings.
- `container stats` takes two seconds to answer, so memory appears after the state, with one question for the whole project.

## The Terminal button

The button opens the Terminal app with a small script, because Terminal has no other way to run a command without asking for permission to control it. The core writes the script with every word in single quotes and refuses control characters. Only the user can read it, and it deletes itself when it starts.

## Same project, same name

A project's containers and volumes are named after its folder, so the app and the command must agree on the path. Links in the path are followed first. `/tmp/shop` and `/private/tmp/shop` are the same project.

## The command line tool

- Data goes to standard output. Progress, questions and errors go to standard error, so `--json` output is always valid.
- Every question has a flag that answers yes. Without a terminal and without the flag, the command stops or leaves that service out, and exits with code 1.
- Ctrl-C, closing the terminal window and `kill` all stop the project. After that, only a second Ctrl-C leaves without waiting: zsh sends the closing signal twice, so a repeat of the others is ignored. The exit code is 130.
- `litebox shell` replaces itself with `container exec`, so keys, window size and the exit code are the shell's own.
- `litebox down` stops containers and keeps them, like *Stop* in the app. Both also stop a service that is no longer in the Compose file. `--volumes` first removes the containers that hold the volumes.
- The tool counts as off only when it says it is not registered with launchd. If it doesn't answer, `down` and `ps` fail instead of saying nothing runs.

`litebox doctor` starts two small Alpine containers on their own network and lets one look for the other by name. It then removes the containers, the network, its folder, and the image if it was not there before. On macOS older than 27.3 it skips this while any container runs, because the network bug above could cut that container off. Apple's image builder counts too. It keeps running after a build, until `container builder stop`.

## Downloading images

Litebox checks which versions of an image are on the Mac before each new container. If the right one is missing, it downloads only that one: Apple silicon, or what `platform` in the Compose file says.

- If an image or a build has no Apple silicon version and the file names no platform, Litebox uses the Intel one through Rosetta and marks the service as slower.
- If the download fails but an Intel version is already on the Mac, that one runs, so a project still starts offline. The same happens when the disk is nearly full.
- If an image lacks the version that `platform` asks for, the error names that line. If it has neither an Apple silicon nor an Intel version, the error says so.
- Docker Hub answers 401 for a private image and for one that does not exist, so both share one message. A wrong tag answers 404 and gets the same message.
- Apple's tool reports a missing connection as a failed name lookup, a refused connection or a timeout. A misspelled registry looks the same, so the message mentions both.
- With less than 5 GB free, Litebox stops before a download or a build and asks. *Download Anyway* counts for the whole project until it is started from off again.

## Keeping data

- Stopping a project, and removing its containers, keeps its volumes.
- A volume belongs to a project only if it has that project's label. The size is what its file takes up on the Mac, not the 512 GB limit Apple's tool reports.
- Apple's tool refuses to delete a volume while any container holds it, even a stopped one. Litebox first removes the project's own containers that hold the chosen volumes. If another container holds one, nothing is removed.

## Hiding secrets

`Secrets` hides values whose names contain KEY, TOKEN, SECRET or PASSWORD, in any letter case. The engine applies it to logs, last lines and errors before anything else sees them.

- It also knows the project's own secret values, from `environment`, `env_file`, build arguments, `.env`, the variables Litebox was started with and defaults such as `${DB_PASSWORD:-postgres}`. They are hidden wherever they appear, also when written for a URL or JSON.
- On their own, values under four characters, numbers under six digits and words such as `true` stay visible, because hiding them would make logs unreadable. After their name they are always hidden, except `true`, `false` and `null`.
- Names that end in `Error` or `Exception`, such as `KeyError`, don't hide the text after them, because it explains the crash.
- A password such as `postgres` is hidden everywhere in that project's logs, also where it is a program's name.
- For `--json`, hide each text before encoding it, so the result stays valid JSON.

## Compose files

Litebox reads `image`, `build`, `command`, `ports`, `environment`, `env_file`, `volumes`, `depends_on`, `healthcheck`, `restart` and `platform`, and fills in variables from `.env`. `litebox up` names each variable that has no value and is left empty. Every other key is listed with its line. Ports open only on this Mac, never to the network.

The reader handled all 39 projects in Docker's [awesome-compose](https://github.com/docker/awesome-compose) collection. The keys they use most that Litebox does not support are `networks`, `secrets`, `container_name` and `expose`.

## Services tried

Redis, nginx, Postgres, MySQL, MongoDB, RabbitMQ, Kafka, MinIO, Keycloak, HAProxy and Mailpit all started and answered. An Intel image ran through Rosetta.

The three projects in `Examples` built, started, answered and kept their data after `litebox down` and `litebox up`, on macOS 27.0.1. They have not been tried on a clean Mac.
