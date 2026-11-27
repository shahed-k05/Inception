<h2>Description</h2>
This activity consists of having you set up a small infrastructure composed of different services under specific rules. The whole project done in a virtual machine.

<h3>Docker</h3>
open source standalone app which works as an engine used to run containerized apps.<br>

<h4>The project architecture:</h4>

```text
     Browser
        ↓
      NGINX
        ↓
 WordPress + PHP-FPM
        ↓
     MariaDB
```

### Docker Architecture

Docker uses a client-server architecture made up of a client, a daemon, images, containers, and registries.

### Core Concepts

### Image
A read-only template with instructions for creating a Docker container. You can build an image based on another image, such as Ubuntu or SQL Server.

### Container
A runnable instance of an image. You can create, start, stop, move, or delete a container using the Docker API or CLI.

### Containers vs Virtual Machines

Like VMs, containers are cost-effectively scalable, operate in isolation, and easy to dispose of. The additional abstraction layer at the OS-level, however, adds more benefits. These are:

* Better Developer Productivity: Containers are easier and quicker to deploy, provision, and restart than VMs. As such, they are a better option for using CI (continuous integration) and CD (continuous delivery) pipelines. They are also a better pick for Agile- and DevOps-based processes.

* More Lightweight: Containers only include the processes and their concerned dependencies. On the other hand, VMs have an additional OS instance. Therefore, for the same application process, a container is lighter than that of its virtual machine counterpart.

* Superior Resource Utilization: Like VMs, containers allow running multiple copies of an application process on the same hardware many times. They, however, are more resource-efficient.

#### Registry
A service that stores Docker images.
- **Docker Hub** is a public registry that anyone can use, and Docker looks for images there by default.
- You can also run your own private registry.

#### Client
The primary way users interact with Docker. When you run a command such as `docker run`, the client sends it to `dockerd`, which carries it out. The `docker` command uses the Docker API.

#### Docker Daemon (`dockerd`)
Listens for Docker API requests and manages Docker objects such as images, containers, networks, and volumes.

### How the Pieces Fit Together

| Command | What happens |
|---|---|
| `docker build` | The client tells the daemon to build an image from instructions (e.g. a Dockerfile) |
| `docker pull` | The daemon downloads an image from a registry (e.g. Docker Hub) |
| `docker run` | The daemon creates and starts a container from an image (pulling it first if it isn't available locally) |

## Architecture Diagram (Flow)

Client → Docker Daemon (inside `DOCKER_HOST`) → manages Images & Containers ↔ Registry
## Nginx

**What is nginx?**<br>
NGINX is an open-source web server software known for its high performance and low resource usage.<br>
It excels in serving static content and is widely used as a load balancer and as a reverse proxy.<br>
NGINX is compatible with various operating systems and transcends the traditional role of a mere web server.

```
                  Browser
                     |
                     | HTTPS (Port 443)
                     v
              +-------------+
              |    NGINX    |
              | Web Server  |
              +-------------+
                     |
                     | FastCGI
                     v
              +-------------+
              |  PHP-FPM    |
              |  WordPress  |
              +-------------+
                     |
                     | SQL Queries
                     v
              +-------------+
              |   MariaDB   |
              |  Database   |
              +-------------+
```
**What is the difference between web server and reverse proxy?**

 web server directly processes HTTP requests and delivers web pages or content to clients,<br>
 while a reverse proxy sits in front of backend servers, intercepts client requests, and forwards them to the appropriate internal server.

**Can NGINX execute PHP code?**

No. NGINX does not execute PHP code itself. It can pass PHP requests to PHP-FPM using FastCGI.

### Design choice: NGINX vs Apache

Both NGINX and Apache are web servers, but they differ in how they work.
We chose NGINX for this project.

| | Apache | NGINX |
|---|---|---|
| Request handling | Process/thread-based (a worker per connection in classic setups) | Event-driven (a few workers handle thousands of connections) |
| Memory under load | Higher | Lower |
| PHP handling | Can run PHP inside the server (`mod_php`) | Cannot run PHP; forwards requests to php-fpm via FastCGI |
| Per-directory config | Supported (`.htaccess`) | Not supported; central config files only |
| Typical strengths | Flexibility, large module ecosystem | Performance, reverse proxy, TLS termination |

**Why NGINX fits this project:**
- It matches the "one service per container" rule: NGINX only serves and
  proxies, while WordPress + php-fpm run in their own container
  (communicating over port 9000).
- It is lightweight, which suits containers.
- It works well as the single entry point of the infrastructure,
  handling TLSv1.2/TLSv1.3 on port 443.
<h2>Resources</h2>

* https://youtube.com/playlist?list=PLX1bW_GeBRhDkTf_jbdvBbkHs2LCWVeXZ&si=UwRUTUamTK8M9kSV Docker for beginners

* https://www.hostinger.com/tutorials/what-is-nginx/ What is nginx?

* https://medium.com/@ngza5tqf/mariadb-docker-setup-running-mariadb-in-docker-containers-complete-guide-998d3d7b1547 MariaDB Docker setup
