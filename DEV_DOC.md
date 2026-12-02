# Developer Documentation

This guide explains how to set up, build, run and debug the Inception stack from scratch.

## 1. Set up the environment from scratch

### Prerequisites

- A Linux virtual machine (the project must run in a VM).
- Docker Engine and the Docker Compose plugin (`docker compose version` must work).
- `make` and `sudo`.
- Your user must be allowed to run `docker` (member of the `docker` group), otherwise prefix commands with `sudo`.
### Repository layout

```text
.
├── Makefile
├── README.md / USER_DOC.md / DEV_DOC.md
├── secrets/                      # confidential files, NOT in git
│   ├── db_password.txt
│   ├── db_root_password.txt
│   ├── wp_admin_password.txt
│   └── wp_user_password.txt
└── srcs/
    ├── docker-compose.yml
    ├── .env                      # non-confidential variables
    └── requirements/
        ├── mariadb/   Dockerfile, .dockerignore, conf/50-server.cnf, tools/init.sh
        ├── wordpress/ Dockerfile, .dockerignore, conf/www.conf,      tools/init.sh
        └── nginx/     Dockerfile, .dockerignore, conf/nginx.conf
```

### Domain name

The site is served on `syasin.42.fr`. Make it point to the VM:

```bash
grep syasin /etc/hosts || echo "127.0.0.1 syasin.42.fr" | sudo tee -a /etc/hosts
```

### Configuration file: `srcs/.env`

Non-confidential values only:

```text
MYSQL_USER=wp_user
MYSQL_DATABASE=wpdb
DOMAIN_NAME=syasin.42.fr

WP_TITLE=inception
WP_ADMIN_USER=inception_user      # must not contain "admin" / "administrator"
WP_ADMIN_EMAIL=...@...            # must be a valid e-mail (contain "@")
WP_USER=anonymous
WP_USER_EMAIL=...@...             # must be a valid e-mail (contain "@")
```

> The domain is also written in `srcs/requirements/nginx/conf/nginx.conf` (`server_name`) and in the certificate subject in the nginx Dockerfile (`CN=`). If you change the domain, change it in all three places and rebuild.

### Secrets

Create one file per secret in `secrets/`. Each file contains only the password:

```bash
mkdir -p secrets
openssl rand -base64 18 > secrets/db_password.txt
openssl rand -base64 18 > secrets/db_root_password.txt
openssl rand -base64 18 > secrets/wp_admin_password.txt
openssl rand -base64 18 > secrets/wp_user_password.txt
```

Rules:

- Avoid the characters `'` and `\` in passwords: the MariaDB setup script writes them inside SQL statements.
- `secrets/` must be in `.gitignore`. A password in the repository means the project fails.
- Docker mounts each file as `/run/secrets/<name>` in the services that declare it in `docker-compose.yml`. The init scripts read them with `cat /run/secrets/...`.
| Secret | Used by |
|---|---|
| `db_password` | mariadb (creates the user), wordpress (connects) |
| `db_root_password` | mariadb (sets the root password) |
| `wp_admin_password` | wordpress (administrator account) |
| `wp_user_password` | wordpress (author account) |

## 2. Build and launch

### With the Makefile (normal way)

| Command | What it runs |
|---|---|
| `make` | `mkdir -p /home/syasin/data/{mariadb,wordpress}` then `docker compose -f srcs/docker-compose.yml up --build -d` |
| `make down` | `docker compose ... down` (containers and network removed, data kept) |
| `make stop` / `make start` | stop / start the existing containers |
| `make clean` | `docker compose ... down -v` (removes the volume definitions, host data stays) |
| `make fclean` | `clean` + deletes `/home/syasin/data/*` and the built images |
| `make re` | `fclean` then `make` |

The host folders must exist before the volumes are created, which is why `make` runs `mkdir -p` first.

### With Docker Compose directly

```bash
docker compose -f srcs/docker-compose.yml up --build -d     # build and start in background
docker compose -f srcs/docker-compose.yml build nginx       # rebuild only one service
docker compose -f srcs/docker-compose.yml up -d --build wordpress
```

### Startup order

`depends_on` only controls the start order, not readiness. Readiness is handled in the scripts:

1. **mariadb** initializes the data directory (first run only), then runs `exec mariadbd`.
2. **wordpress** waits for the database with `mariadb-admin ping --wait=30`, checks the credentials, installs WordPress with WP-CLI (first run only), then runs `exec php-fpm8.2 -F`.
3. **nginx** starts and forwards PHP requests to `wordpress:9000`.
All services use `restart: always`.

## 3. Manage containers and volumes

Run from the repository root. `dc` below stands for `docker compose -f srcs/docker-compose.yml`.

### Containers

```bash
dc ps                              # status
dc logs -f wordpress               # follow logs of one service
dc exec wordpress sh               # shell inside a container
dc restart nginx                   # restart one service
dc exec nginx nginx -t             # check the nginx configuration
docker top srcs-nginx-1            # processes (PID 1 must be the service itself)
```

### Database

```bash
dc exec mariadb mariadb -u root -p"$(cat secrets/db_root_password.txt)" -e "SHOW DATABASES; SELECT user,host FROM mysql.user;"
dc exec mariadb mariadb -u root -p"$(cat secrets/db_root_password.txt)" wpdb -e "SHOW TABLES;"
```

### WordPress (WP-CLI)

```bash
dc exec wordpress wp user list --allow-root
dc exec wordpress wp option get siteurl --allow-root
```

### Volumes and network

```bash
docker volume ls
docker volume inspect srcs_wordpress_data     # shows device: /home/syasin/data/wordpress
docker network ls
docker network inspect srcs_inception-network
docker image ls                               # mariadb:1.0, wordpress:1.0, nginx:1.0
```

### Tests

```bash
curl -k -I https://syasin.42.fr
openssl s_client -connect syasin.42.fr:443 -tls1_2 </dev/null    # must work
openssl s_client -connect syasin.42.fr:443 -tls1_3 </dev/null    # must work
curl -I http://syasin.42.fr                                      # must fail (port 80 closed)
```

## 4. Where the data is stored and how it persists

| Data | In the container | Docker volume | On the host |
|---|---|---|---|
| Database | `/var/lib/mysql` | `srcs_mariadb_data` | `/home/syasin/data/mariadb` |
| WordPress files | `/var/www/html` (wordpress and nginx) | `srcs_wordpress_data` | `/home/syasin/data/wordpress` |

Both are **Docker named volumes** declared with the `local` driver and `driver_opts` (`type: none`, `o: bind`, `device: <host path>`). Docker manages them by name, but the files physically live in `/home/syasin/data`.

How persistence works:

- `make down` removes containers and the network, but the files in `/home/syasin/data` stay. The next `make` reuses them.
- MariaDB initializes only if `/var/lib/mysql/mysql` does not exist. WordPress installs only if `wp-config.php` does not exist. So a restart never recreates the database or reinstalls the site.
- `docker compose down -v` removes the volume **definitions** but not the host files, because the device is a host path. To reset completely, delete the host files too: `make fclean`.
> If the first start fails halfway (for example an invalid e-mail makes `wp core install` fail after `wp-config.php` was created), the next start skips the installation. Run `make fclean` and start again.

## 5. Useful rules of the project (for debugging and review)

- Each service runs one daemon in the foreground as PID 1 (`exec`). No `tail -f`, `sleep infinity`, `while true`.
- Images are built from `debian:bookworm`, tagged `1.0` (never `latest`). Nothing is pulled from Docker Hub except the Debian base.
- No password in Dockerfiles. Secrets are mounted from files, settings come from `.env`.
- NGINX is the only published port (443) and accepts only TLS 1.2 and 1.3.
- Forbidden in the compose file: `network: host`, `links`, `--link`. The `networks:` section must be present.
- Each `.dockerignore` keeps `.git`, `.env`, secrets and documentation out of the build context.
