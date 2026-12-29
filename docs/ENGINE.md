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
- A new named volume contains `lost+found`, so Postgres needs `PGDATA` set to a folder inside the volume.
- Files written outside a volume are lost when a container is replaced, and changing a setting replaces the container.

## Services tried

Redis, nginx, Postgres, MySQL, MongoDB, RabbitMQ, Kafka, MinIO, Keycloak, HAProxy and Mailpit all started and answered. An Intel image ran through Rosetta.
