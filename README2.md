## container
Docker API or CLI is responsible for managing Docker containers.<br>

## Image

A Docker container image packs executable application program source code along with all the dependencies, such as tools and libraries that are mandatory for running the “contained” application program. It is a read-only entity.<br>
As soon as a Docker image starts running, it becomes an instance of the container. There can be one or many instances of the same Docker container running at the same time.<br>
Usually, a Docker image stuffs several layers. Each layer corresponds to a time when the developer makes changes. The top layer corresponds, therefore, to the latest changes made to a Docker container image.<br>
When a Docker image runs i.e., a Docker container is formed, the topmost layer formed is dubbed the container layer.<br>

## DockerFile

The core idea of dockerfile is: A DockerFile is a plain text file that contains the instructions for building a Docker container image. Each Docker container has a DockerFile.<br>
A Dockerfile is a text-based document that's used to create a container image. It provides instructions to the image builder on the commands to run, files to copy, startup command, and more.
### Docker Image Layers

Docker images are built using a series of layers. Each `RUN`, `COPY`, and `ADD` instruction typically creates a new filesystem layer, while instructions such as `CMD`, `ENTRYPOINT`, and `LABEL` modify image metadata without creating filesystem layers.

Layers help Docker reuse existing build steps through caching, reducing build time and avoiding unnecessary work. They also make it easier to inspect how an image was built and identify steps that contribute to its size.

In this project, `docker history mariadb:1.0` can be used to inspect the image's build history, including the Debian base image, MariaDB installation, configuration files, and initialization script. Keeping related operations, such as installing packages and cleaning up package lists, in the same `RUN` instruction helps avoid retaining unnecessary files in earlier layers.

Understanding Docker layers is useful for optimizing image size, improving build efficiency, and debugging image configuration issues.
```bash
docker history --no-trunc mariadb:1.0
docker image inspect mariadb:1.0
```

## Docker Hub

Docker Hub is a cloud-based container registry service where developers can store, share, and manage Docker container images. Users are free to pull or push images whenever they feel like.<br>
The repositories for Docker images are called Docker registries. These can be either public (accessible by everyone) or private (accessible only by only those who are authorized). Docker Hub, the default registry, and Docker Cloud are the two leading public Docker registries.<br>

## Docker services

Allows scaling of Docker containers across several Docker daemons. A group of collaborating Docker daemons that communicate via the Docker API is termed a swarm.<br>

### Docker Container vs Docker Engine vs Docker Deamon vs Docker Swarm

The primary difference lies in their scope and architecture:
Docker Engine is the complete client-server product suite, while the Docker Daemon is the specific background process acting as its "brain". A Docker Container is the actual isolated environment running an application, and Docker Swarm is an optional built-in orchestrator used to connect and manage multiple Docker Engines across a network of machines.<br>

```
Docker Engine
├── Docker CLI (client)
├── Docker API
├── Docker Daemon (dockerd)
│   └── Manages Containers
│       ├── Nginx
│       ├── WordPress
│       └── MariaDB
│
└── Docker Swarm
    └── Coordinates multiple Docker Engines
```

## Docker Compose

### What is Docker Compose?

Docker Compose is a tool used to define and manage multi-container applications. It allows multiple services to be configured in a single YAML file and managed using a single command.

For example, a web application may consist of:
- **Nginx:** Web server and reverse proxy.
- **WordPress:** Content management system.
- **MariaDB:** Database management system.

Docker Compose makes it easier to configure, start, stop, and manage these services together.

### The Compose File

The configuration file is usually named `compose.yaml` or `docker-compose.yml`. It defines the application's services and their configuration.

Common configuration options include:
- `services`: Defines the containers and services required by the application.
- `image`: Specifies the Docker image to use.
- `build`: Defines how to build an image from a Dockerfile.
- `ports`: Maps ports between the host and a container.
- `volumes`: Provides persistent storage for data.
- `networks`: Defines how services communicate with each other.
- `depends_on`: Specifies service startup dependencies.

### Main Features

- **Multi-container management:** Manages several services as one application.
- **Persistent storage:** Uses volumes to preserve data beyond a container's lifecycle.
- **Service dependencies:** Defines relationships and startup order between services.
- **Networking:** Allows containers to communicate through shared networks.
- **Simplified commands:** Starts and manages the application using a single CLI interface.

### Common Commands

| Command | Description |
|---|---|
| `docker compose up` | Creates and starts the application's services. |
| `docker compose up -d` | Starts services in detached mode (background). |
| `docker compose down` | Stops and removes the project's containers and networks. |
| `docker compose ps` | Lists the project's containers and their status. |
| `docker compose logs` | Displays service logs. |
| `docker compose build` | Builds or rebuilds service images. |
| `docker compose stop` | Stops services without removing their containers. |

**Note:** `docker compose down` preserves named volumes by default. Use care with `docker compose down -v`, which removes the project's declared named volumes and can delete persistent data.

### Docker vs. Docker Compose

- **Docker Engine:** The platform responsible for creating and managing containers, images, networks, and volumes.
- **Docker Compose:** The tool used to define and manage multiple related services through a single configuration file.

### Docker Compose in the Inception Project

In the Inception project, Docker Compose is used to define and manage services such as Nginx, WordPress, and MariaDB. It helps configure their networks, volumes, dependencies, and startup behavior in one place.

The goal is to make the application's infrastructure reproducible, organized, and easier to manage.

## Why use `exec` in Docker?

When Docker stops a container, it sends a `SIGTERM` signal to the main process (PID 1) to request a graceful shutdown.

If we start MariaDB using a shell command such as:

```dockerfile
CMD ["sh", "-c", "mariadbd"]
```

the shell (`sh`) becomes PID 1, while `mariadbd` runs as a child process. The shell does not automatically forward signals to its child processes, so MariaDB might not receive the termination signal and shut down gracefully.

### The solution: `exec`

Using `exec` in a shell script replaces the shell process with the MariaDB process:

```sh
exec mariadbd
```

`exec` does not create another process. It replaces the current process with `mariadbd`, preserving its PID.

As a result:
- `mariadbd` becomes PID 1.
- Docker sends termination signals directly to MariaDB.
- MariaDB can handle the signal and perform a graceful shutdown.

**Key takeaway:** `exec` is useful when the main application should run as PID 1 inside a container. It avoids relying on the shell to forward signals to a child process.

## what is the difference between MariaDB and MySQL?
MariaDB is fork from MySQL

## why add rm -rf /var/lib/mysql in Dockerfile?
“On Debian, installing mariadb-server auto-initializes /var/lib/mysql during the image build, with Debian’s default setup (no WordPress database, default root authentication). My init.sh decides whether to initialize by checking if /var/lib/mysql/mysql exists, so a pre-initialized image would make it skip the setup. I remove the content in the same RUN layer so the image ships with an empty data directory and carries no state. The data lives only in the volume, and initialization happens at first run with my own credentials. This also makes the behavior independent of how Docker handles the volume mount.”
“Installing mariadb-server on Debian pre-initializes the data directory. I empty it in the same layer so the image carries no data and init.sh only has one case to handle: an empty directory on first run. Data lives in the volume only.”

## Why do we need so many PHP extensions?
PHP uses a modular architecture where core PHP only handles basic language execution, while extensions act as plugins to connect PHP to external systems like databases, image processors, and encryption libraries.<br>
Keeping these features separate keeps the base runtime lightweight and prevents you from installing heavy third-party dependencies you do not actually use.
## WP-CLI
WP-CLI is the Command Line Interface for WordPress, used to do administrative and development tasks in a programmatic way.<br>
WP-CLI is a command line interface for WordPress. It lets you manage your WordPress website by typing commands in the terminal, instead of clicking through the WordPress admin dashboard.

## Nginx
NGINX must be the  only entrypoint. this is mean that the only way to connect to the infrastructure is Nginx via HTTPS at port 443. the user should not connect to WordPress or MariaDB in a direct way.
```
Internet ----HTTPS----> NGINX ----port:443----> WordPress/PHP-FPM
```

## Resources

* https://docs.docker.com/reference/glossary main concepts
* https://make.wordpress.org/cli/handbook/guides/beginners-guide/#basic-terminal-navigation WP-CLI







