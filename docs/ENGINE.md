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
- `restart` works only while Litebox is open. With `restart: always`, a container stopped from outside Litebox is started again.
- A job that exits with code 0 counts as finished, and services that need it can start. The `service_completed_successfully` condition is not supported yet.

## Rebuilding the state

Labels on the containers are the only record: project, folder, service and a hash of the settings.

- When Litebox opens, a service counts as running if its container runs and is ready. One that is not ready yet is waited for, as in a normal start.
- A container made with other settings than the Compose file has now asks for a restart.
- A stopped container counts as finished only if it exited with code 0 and belongs to this start. A running service needs it, or it started after the first running one. If every running service was restarted since, the job counts as off and *Start the Rest* runs it again, as each normal start does.
- Everything else counts as off. A project with some services running offers to start the rest or stop.
- A volume being filled is removed if the start is cancelled. If Litebox itself is killed in that moment, the volume can stay half filled.

Each project has a lock file, held while it is started, restarted, stopped or deleted. A second window or command gets a clear error. macOS frees the lock if Litebox crashes.

## Compose files

Litebox reads `image`, `build`, `command`, `ports`, `environment`, `env_file`, `volumes`, `depends_on`, `healthcheck` and `restart`, and fills in variables from `.env`. Every other key is listed with its line. Ports open only on this Mac, never to the network.

The reader handled all 39 projects in Docker's [awesome-compose](https://github.com/docker/awesome-compose) collection. The keys they use most that Litebox does not support are `networks`, `secrets`, `container_name` and `expose`.

## Services tried

Redis, nginx, Postgres, MySQL, MongoDB, RabbitMQ, Kafka, MinIO, Keycloak, HAProxy and Mailpit all started and answered. An Intel image ran through Rosetta.
