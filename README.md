# Inception

## Description

This project consists of setting up a small infrastructure composed of different services under specific rules. The whole infrastructure runs inside a virtual machine using Docker Compose.

The project is composed of three main services:

```text
                         Browser
                            |
                       HTTPS :443
                            |
                            v
                       +---------+
                       |  NGINX  |
                       +---------+
                            |
                         FastCGI
                            |
                            v
                +---------------------+
                | WordPress + PHP-FPM |
                +---------------------+
                            |
                        SQL queries
                            |
                            v
                       +---------+
                       | MariaDB |
                       +---------+
```

NGINX is the only entry point into the infrastructure. WordPress/PHP-FPM and MariaDB are not directly exposed to the host.

---

# Docker

Docker is an open-source platform used to build, run, and manage containerized applications.

## Docker Architecture

Docker uses a client-server architecture made up of:

- Docker Client
- Docker Daemon
- Images
- Containers
- Registries

### Docker Client

The Docker CLI is the main way users interact with Docker.

For example:

```bash
docker run
docker build
docker ps
```

The client sends requests to the Docker daemon through the Docker API.

### Docker Daemon

The Docker daemon (`dockerd`) is the background process responsible for managing Docker objects such as:

- Containers
- Images
- Networks
- Volumes

### Docker Image

A Docker image is a read-only template used to create containers.

An image contains the application and the dependencies required to run it.

### Docker Container

A container is a runnable instance of an image.

Containers can be:

- Created
- Started
- Stopped
- Restarted
- Removed

### Registry

A registry is a service that stores Docker images.

Docker Hub is a public registry commonly used to store and distribute images.

### How the main Docker commands fit together

| Command | What happens |
|---|---|
| `docker build` | Builds an image from a Dockerfile |
| `docker pull` | Downloads an image from a registry |
| `docker run` | Creates and starts a container from an image |

---

# Containers vs Virtual Machines

Containers and virtual machines both provide isolation, but they work differently.

| | Virtual Machine | Docker Container |
|---|---|---|
| Isolation | Full hardware virtualization | Process-level isolation |
| Kernel | Has its own kernel | Shares the host kernel |
| Size | Usually larger | Usually smaller |
| Startup | Slower | Faster |
| Resource usage | Higher | Lower |

In this project, the whole infrastructure runs inside one VM, as required by the subject. Docker is then used inside that VM to run the individual services.

---

# NGINX

## What is NGINX?

NGINX is an open-source web server known for high performance and low resource usage.

It can:

- Serve static files
- Act as a reverse proxy
- Handle HTTPS/TLS
- Forward application requests to backend services

**NOTE**

HTTP sends data in plain text—usually on port 80—without TLS, whereas HTTPS wraps HTTP in TLS to encrypt traffic (typically on port 443), verify the server's identity via certificates, and protect against tampering.

## Web Server vs Reverse Proxy

A web server directly handles HTTP requests and serves content.

A reverse proxy sits in front of backend services and forwards requests to the appropriate internal service.

In this project, NGINX performs both roles.

## Can NGINX execute PHP?

No.

NGINX does not execute PHP code itself.

Instead, NGINX forwards PHP requests to PHP-FPM using FastCGI.

```text
Browser
   |
   | HTTPS :443
   v
 NGINX
   |
   | FastCGI
   v
PHP-FPM + WordPress
   |
   | SQL
   v
MariaDB
```

---

# Why NGINX instead of Apache?

Both NGINX and Apache are web servers, but they have different architectures.

| | Apache | NGINX |
|---|---|---|
| Request handling | Process/thread based | Event driven |
| Memory usage | Generally higher under load | Generally lower |
| PHP handling | Can use `mod_php` | Uses PHP-FPM/FastCGI |
| Configuration | Supports `.htaccess` | Central configuration |
| Typical strengths | Flexibility and modules | Performance, reverse proxy, TLS |

NGINX fits this project because:

- It works well with the one-service-per-container architecture.
- It is lightweight.
- It can act as the single entry point.
- It handles TLS on port 443.
- It forwards PHP requests to the separate WordPress/PHP-FPM container.

---

# Docker Images and Dockerfiles

## Dockerfile

A Dockerfile is a text file containing instructions used to build a Docker image.

It can define:

- The base image
- Packages to install
- Files to copy
- Configuration
- Environment
- The command used to start the service

Each service in this project has its own Dockerfile.

The images are built from:

```text
debian:bookworm
```

No ready-made application images are used for NGINX, WordPress, or MariaDB.

The `latest` tag is not used.

Images are tagged with version `1.0`.

---

# Docker Image Layers

Docker images are built from layers.

Instructions such as:

```dockerfile
RUN
COPY
ADD
```

normally create filesystem layers.

Docker can reuse unchanged layers during a build, which improves build performance.

For example:

```bash
docker history mariadb:1.0
docker image inspect mariadb:1.0
```

These commands can be used to inspect an image and its build history.

Keeping related installation and cleanup operations in the same `RUN` instruction can also help avoid unnecessary data remaining in previous layers.

---

# Docker Compose

## What is Docker Compose?

Docker Compose is a tool used to define and manage multi-container applications.

Instead of configuring every container separately, services can be defined in one YAML file:

```text
srcs/docker-compose.yml
```

In this project, Docker Compose manages:

- NGINX
- WordPress/PHP-FPM
- MariaDB
- The Docker network
- Persistent volumes
- Service configuration
- Startup dependencies

## Main Compose concepts

| Option | Purpose |
|---|---|
| `services` | Defines the application services |
| `build` | Defines how an image is built |
| `image` | Defines the image name |
| `ports` | Publishes container ports |
| `volumes` | Provides persistent storage |
| `networks` | Defines service communication |
| `depends_on` | Defines service dependencies |
| `secrets` | Provides confidential data to containers |

### Docker Compose vs Docker Engine

**Docker Engine** is responsible for creating and managing Docker objects.

**Docker Compose** is used to define and manage multiple related services as one application.

---

# Docker Services and Swarm

Docker services can be used to manage and scale containers across multiple Docker daemons.

A group of Docker daemons working together can form a Docker Swarm.

Docker Swarm is not required for this project, but it is useful to understand the difference between:

```text
Docker Engine
├── Docker CLI
├── Docker API
├── Docker Daemon
│   └── Containers
└── Docker Swarm
```

---
# Server vs. Process

Server: The software installed on the system that provides a specific service.

Process: An instance of a program currently running under the operating system.

For example, installing mariadb-server provides the MariaDB server software, but it does not necessarily start it. Executing mariadbd starts the MariaDB process, allowing the server to operate and handle database requests.

---
# PID 1 and `exec`

A container should have its main application running as PID 1.

When Docker stops a container, it sends a termination signal to PID 1.

If a shell remains PID 1 while the actual application runs as its child, signal handling may not behave as expected.

For example:

```dockerfile
CMD ["sh", "-c", "mariadbd"]
```

Here, the shell can become PID 1.

Using:

```sh
exec mariadbd
```

replaces the shell process with MariaDB.

As a result:

- `mariadbd` becomes PID 1.
- Docker sends signals directly to MariaDB.
- MariaDB can shut down gracefully.

The same principle is used for the other services.

The project does not use hacks such as:

```text
tail -f
sleep infinity
while true
```

to keep containers running.

---

# MariaDB
## MariaDB vs MySQL

MariaDB is a fork of MySQL.

Both are relational database management systems and use SQL.

MariaDB is used in this project as the database backend for WordPress.

## MariaDB Server, Client, and Administration Tools

MariaDB provides different tools that work together to run, access, and manage databases. Each tool has a specific role.

### 1. MariaDB Server (`mariadbd`)

`mariadbd` is the MariaDB database server daemon. It is responsible for:

- Managing databases and tables.
- Processing SQL queries.
- Handling database connections.
- Reading and writing database files.
- Managing database users and permissions.

In this project, `mariadbd` runs inside the MariaDB container and listens for database connections on port `3306`.

### 2. MariaDB Client Package (`mariadb-client`)

`mariadb-client` is a package that provides command-line utilities for connecting to and interacting with a MariaDB server.

It does not run the database server itself. Instead, it provides client tools such as:

- `mariadb`: Executes SQL statements.
- `mariadb-admin`: Performs administrative operations and checks server status.

### 3. MariaDB Administration Tools

**`mariadb` — SQL Client**

The `mariadb` command connects to a MariaDB server and executes SQL statements. It supports interactive sessions and executing SQL scripts.

Example:

```bash
mariadb -u root -p
```

In this project, it is used by the initialization script to configure the root password, create the WordPress database and user, and grant database privileges.

**`mariadb-admin` — Administration Client**

`mariadb-admin` is used to perform administrative operations and check the server status.

Common commands include:

| Command | Description |
|---|---|
| `ping` | Checks whether the server responds. |
| `status` | Displays server status information. |
| `version` | Displays the server version. |
| `processlist` | Displays active server processes. |
| `variables` | Displays server system variables. |
| `shutdown` | Requests a server shutdown. |

In this project, it checks whether the temporary MariaDB server is ready before the initialization script executes SQL commands.

Example:

```bash
mariadb-admin --socket=/run/mysqld/mysqld.sock --wait=30 ping --silent
```

The `--wait=30` option allows the client to wait up to 30 seconds for the server to become available.

### 4. How They Work Together in Inception

These components have different responsibilities:

- `mariadbd` runs and manages the database server.
- `mariadb-client` provides the command-line utilities.
- `mariadb` executes SQL statements against the server.
- `mariadb-admin` checks and performs administrative operations.

During initialization:

1. The initialization script starts a temporary MariaDB server instance.
2. `mariadb-admin` checks whether the server is ready.
3. `mariadb` connects through the Unix socket and executes the initialization SQL commands.
4. The temporary server is stopped.
5. The final MariaDB server process is started.

This separation allows the database to be initialized before the main server starts accepting application connections.

## Why remove `/var/lib/mysql` during the image build?

Installing `mariadb-server` on Debian can initialize the MariaDB data directory during image creation.

The project's initialization script needs to control the first initialization itself.

Therefore, the pre-created database files are removed during the image build.

This ensures that:

- The image does not contain database state.
- The initialization script can detect a fresh data directory.
- The WordPress database and users are created using the project's configuration.
- Actual database data is stored in the persistent volume.

The database data therefore lives in the volume rather than inside the image.

---

# PHP Extensions

PHP uses a modular architecture.

The PHP core provides the basic runtime, while extensions add functionality such as:

- Database connectivity
- Image processing
- Encryption
- XML support
- Multibyte string handling

The WordPress container installs the extensions required by WordPress and its dependencies.

Keeping functionality in separate extensions makes the PHP runtime modular.

---

# WP-CLI

WP-CLI is the command-line interface for WordPress.

It allows WordPress administration and configuration through terminal commands instead of relying only on the web dashboard.

In this project, WP-CLI is used during the WordPress initialization process to:

- Download WordPress
- Create the WordPress configuration
- Install WordPress
- Create WordPress users
- Configure the site

---

# Project Architecture

The complete infrastructure runs inside a virtual machine using Docker Compose.

Each service has its own container and Dockerfile.

| Service | Role | Port |
|---|---|---|
| `nginx` | Only entry point, TLS termination, static files and FastCGI forwarding | `443` published |
| `wordpress` | WordPress + PHP-FPM | `9000` internal |
| `mariadb` | WordPress database | `3306` internal |

Only NGINX exposes a port to the host.

```text
                         Host / Browser
                              |
                         HTTPS :443
                              |
                              v
                       +--------------+
                       |    NGINX     |
                       | TLS 1.2/1.3  |
                       +--------------+
                              |
                         FastCGI :9000
                              |
                              v
                   +---------------------+
                   | WordPress + PHP-FPM |
                   +---------------------+
                              |
                           SQL :3306
                              |
                              v
                       +--------------+
                       |   MariaDB    |
                       +--------------+
```

---

# Main Design Choices

## One service per container

Each service has its own container:

```text
NGINX
WordPress/PHP-FPM
MariaDB
```

Each main daemon runs in the foreground as PID 1.

Examples:

```text
exec mariadbd
exec php-fpm8.2 -F
nginx -g "daemon off;"
```

## Restart policy

The services use:

```yaml
restart: always
```

This allows containers to restart automatically if the service stops unexpectedly.

## MariaDB initialization

MariaDB initialization happens only when the database has not already been initialized.

The initialization process:

1. Detects a fresh data directory.
2. Starts a temporary MariaDB server with networking disabled.
3. Creates the database and users.
4. Performs the required configuration.
5. Stops the temporary server.
6. Starts the final MariaDB process as PID 1.

## WordPress initialization

WordPress installation is designed to be idempotent.

The initialization script checks whether `wp-config.php` already exists.

If it does not exist:

1. It waits for MariaDB.
2. It checks the database credentials.
3. It downloads WordPress.
4. It creates the WordPress configuration.
5. It installs WordPress.
6. It creates the required WordPress users.

If `wp-config.php` already exists, the installation is not repeated.

## WordPress users

The project creates two WordPress users:

- An administrator
- An author

The administrator username does not contain `admin` or `administrator`, as required by the subject.

## NGINX TLS

NGINX is the only entry point.

The project uses:

```text
TLSv1.2
TLSv1.3
```

on:

```text
443
```

The certificate is self-signed, so a browser may display a certificate warning.

The project domain is:

```text
syasin.42.fr
```

and is mapped locally through `/etc/hosts`.

## Secrets

Confidential information such as passwords is stored using Docker secrets.

Secrets are mounted inside containers under:

```text
/run/secrets/
```

The `.env` file contains non-confidential configuration values.

---

# Virtual Machines vs Docker in This Project

The project uses both technologies, but at different levels:

```text
Physical / Host Machine
        |
        v
Virtual Machine
        |
        v
Docker Engine
        |
        +----------------+
        |                |
     NGINX          WordPress/PHP-FPM
        |                |
        +------+---------+
               |
            MariaDB
```

The VM provides the required isolated environment for the project.

Docker provides process isolation for the individual services.

---

# Secrets vs Environment Variables

| | Environment Variables | Docker Secrets |
|---|---|---|
| Purpose | Configuration | Confidential information |
| Example | Domain, database name | Password |
| Where they live | Container environment (visible with `docker inspect`) | Files mounted at `/run/secrets/<name>` |
| Risk of leaking | Higher (logs, inspect output, child processes) | Lower (only read by the process that opens the file) |
| In this project | `.env` | `/run/secrets/` |
| Sensitive | No | Yes |

The project uses `.env` for non-confidential values and Docker secrets for passwords.

---

# Docker Network vs Host Network

The project uses a user-defined Docker bridge network.

Containers communicate using service names such as:

```text
mariadb
wordpress
```

For example:

```text
NGINX
  |
  | wordpress:9000
  v
WordPress

WordPress
  |
  | mariadb:3306
  v
MariaDB
```

Host networking is not used.

Only NGINX publishes port `443`.

| | Docker bridge network | Host network |
|---|---|---|
| Isolation | Own network namespace and private IPs | Shares the host network stack |
| Name resolution | Built-in DNS by service name | None, host addresses are used |
| Exposure | Only published ports are reachable | Every port opened by the service is on the host |
| In this project | `inception-network` | Forbidden by the subject (`network: host`, `links`, `--link`) |

---

# Docker Volumes vs Bind Mounts

The project uses two named volumes:

```text
mariadb_data
wordpress_data
```

They provide persistent storage.

The data is stored on the host under:

```text
/home/syasin/data/mariadb
/home/syasin/data/wordpress
```

The volumes are Docker named volumes using the local driver with `driver_opts`.

This allows the project to keep persistent data while still using Docker-managed named volumes.

| | Docker named volume | Bind mount |
|---|---|---|
| Managed by | Docker (name, `docker volume` commands) | The user, any host path is mapped directly |
| Portability | Independent from the host layout | Depends on the host path existing |
| In this project | `mariadb_data`, `wordpress_data` | Not allowed for these two storages |

### Persistence

Removing a container does not remove the persistent application data.

For example:

```bash
make down
```

stops and removes the containers while keeping the host data.

---

# Project Structure

```text
.
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── secrets/
│   ├── db_password.txt
│   ├── db_root_password.txt
│   ├── wp_admin_password.txt
│   └── wp_user_password.txt
└── srcs/
    ├── docker-compose.yml
    ├── .env
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── .dockerignore
        │   ├── conf/
        │   │   └── 50-server.cnf
        │   └── tools/
        │       └── init.sh
        ├── wordpress/
        │   ├── Dockerfile
        │   ├── .dockerignore
        │   ├── conf/
        │   │   └── www.conf
        │   └── tools/
        │       └── init.sh
        └── nginx/
            ├── Dockerfile
            ├── .dockerignore
            └── conf/
                └── nginx.conf
```

---

# Instructions

## Prerequisites

- A virtual machine with Docker Engine and the Docker Compose plugin
- `make` and `sudo`

## Configuration

1. Add the domain to the hosts file:
```bash
echo "127.0.0.1 syasin.42.fr" | sudo tee -a /etc/hosts
```
2. Create the secret files in `secrets/` (one password per file, ignored by git):
```text
secrets/db_password.txt
secrets/db_root_password.txt
secrets/wp_admin_password.txt
secrets/wp_user_password.txt
```
3. Check `srcs/.env` (domain, database name, user names, valid e-mail addresses).

## Run

```bash
make          # create the data folders, build the images and start everything
make down     # stop and remove containers and network (data is kept)
make stop     # stop containers without removing them
make start    # start stopped containers again
make clean    # down -v (data on the host is kept)
make fclean   # remove everything: containers, host data and images
make re       # fclean + make
```

## Access

- Website: `https://syasin.42.fr` (the browser warns about the certificate because it is self-signed)
- Administration panel: `https://syasin.42.fr/wp-admin`

## Quick checks

```bash
docker compose -f srcs/docker-compose.yml ps
curl -k -I https://syasin.42.fr
openssl s_client -connect syasin.42.fr:443 -tls1_2 </dev/null    # works
```

More details: see `USER_DOC.md` and `DEV_DOC.md`.

---

# Documentation

This project contains two additional documentation files:

### USER_DOC.md

Explains how an end user or administrator can:

- Understand the services
- Start and stop the project
- Access the website
- Access the WordPress administration panel
- Locate credentials
- Check service status

### DEV_DOC.md

Contains technical information for developers, including:

- Environment setup
- Configuration
- Secrets
- Building
- Running
- Docker Compose commands
- Container management
- Volume management
- Persistence
- Debugging

---

# Resources

- [Docker for beginners (YouTube playlist)](https://youtube.com/playlist?list=PLX1bW_GeBRhDkTf_jbdvBbkHs2LCWVeXZ&si=UwRUTUamTK8M9kSV)
- [What is NGINX? (Hostinger)](https://www.hostinger.com/tutorials/what-is-nginx/)
- [MariaDB Docker setup (Medium)](https://medium.com/@ngza5tqf/mariadb-docker-setup-running-mariadb-in-docker-containers-complete-guide-998d3d7b1547)
- [Docker glossary, main concepts](https://docs.docker.com/reference/glossary)
- [WP-CLI beginner's guide](https://make.wordpress.org/cli/handbook/guides/beginners-guide/#basic-terminal-navigation)

---

## 📝 My Medium Article
I wrote a Medium article covering the architecture,
implementation, and concepts I learned while building
this Docker-based infrastructure.
- [Building a Containerized Web Infrastructure with Docker: NGINX, WordPress & MariaDB](https://medium.com/@yassinshahed12/building-a-containerized-web-infrastructure-with-docker-nginx-wordpress-mariadb-30db7a2d169d?sharedUserId=yassinshahed12)


---

# Use of AI

AI was used as a learning and documentation assistant for:

- Understanding Docker concepts
- Understanding PID 1 and `exec`
- Understanding foreground vs daemon mode
- Understanding TLS and self-signed certificates
- Understanding FastCGI
- Understanding NGINX configuration
- Understanding Docker secrets and environment variables
- Structuring and reviewing documentation
