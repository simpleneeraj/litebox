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
- A mounted file hides the entry Apple's tool adds for the container's own hostname, so Litebox adds it back.

## Differences that affect Litebox

- There is no health check or restart option, and a stopped container does not report its exit code.
- Every service has a 1 GB memory limit unless told otherwise.
- Postgres cannot use a Mac folder for its data, because it is not allowed to change the folder's owner. Use a named volume.
- A new named volume contains `lost+found` and none of the image's files. Litebox removes the first and copies the second when it creates a volume, as Docker does. An image without a shell gets an empty volume.
- `container build --quiet` never returns when its output goes to another program. Litebox uses `--progress plain`.
- Files written outside a volume are lost when a container is replaced, and changing a setting replaces the container.

## Projects cutting each other off before macOS 27.3

On macOS older than 27.3, starting project A, stopping it, starting B and then starting A again cuts off B's network. This is a macOS bug, tracked in [apple/container#2051](https://github.com/apple/container/issues/2051) and fixed in macOS 27.3. We reproduced it with Apple's tool alone on macOS 27.0.1.

Apple's image builder can trigger it too, because it uses its own network. Litebox prepares volumes without a network so that step cannot. Restarting B does not help: B comes back and A is cut off instead. Update to macOS 27.3, or run one project at a time.

## Compose files

Litebox reads `image`, `build`, `command`, `ports`, `environment`, `env_file`, `volumes`, `depends_on`, `healthcheck` and `restart`, and fills in variables from `.env`. Every other key is listed with its line. Ports open only on this Mac, never to the network.

The reader handled all 39 projects in Docker's [awesome-compose](https://github.com/docker/awesome-compose) collection. The keys they use most that Litebox does not support are `networks`, `secrets`, `container_name` and `expose`.

## Services tried

Redis, nginx, Postgres, MySQL, MongoDB, RabbitMQ, Kafka, MinIO, Keycloak, HAProxy and Mailpit all started and answered. An Intel image ran through Rosetta.
