# User Documentation

This document explains how to use the Inception infrastructure after it has been configured.

---

# 1. Services Provided

The infrastructure contains three services:

| Service | Purpose |
|---|---|
| NGINX | Web server, HTTPS/TLS termination and entry point |
| WordPress | Website and PHP-FPM application |
| MariaDB | Database used by WordPress |

The services work together as follows:

```text
Browser
   |
 HTTPS :443
   |
   v
 NGINX
   |
   v
WordPress + PHP-FPM
   |
   v
MariaDB
```

Only NGINX is accessible from outside the Docker network.

---

# 2. Starting the Project

From the project root, run:

```bash
make
```

This builds the required Docker images and starts the infrastructure.

Check that the services are running:

```bash
docker compose -f srcs/docker-compose.yml ps
```

You should see the three services:

```text
nginx
wordpress
mariadb
```

---

# 3. Stopping the Project

To stop the containers:

```bash
make stop
```

To stop and remove the containers and Docker network:

```bash
make down
```

`make down` keeps the persistent application data.

To start stopped containers again:

```bash
make start
```

---

# 4. Accessing the Website

The website is available at:

```text
https://syasin.42.fr
```

The project uses a self-signed certificate.

Therefore, the browser may display a security warning when opening the website.

This is expected for the local development environment.

---

# 5. WordPress Administration Panel

The WordPress administration panel is available at:

```text
https://syasin.42.fr/wp-admin
```

Use the administrator credentials configured for the project.

---

# 6. Credentials

Passwords are stored as Docker secrets.

The secret files are located in:

```text
secrets/
```

The project uses:

```text
secrets/db_password.txt
secrets/db_root_password.txt
secrets/wp_admin_password.txt
secrets/wp_user_password.txt
```

These files contain confidential information and must not be committed to Git.

The `.env` file contains non-confidential configuration such as:

- Domain name
- Database name
- Database username
- WordPress usernames
- WordPress title
- Email addresses

---

# 7. WordPress Users

The WordPress installation contains two users:

- An administrator
- An author

The administrator username is configured through:

```text
WP_ADMIN_USER
```

The regular WordPress user is configured through:

```text
WP_USER
```

The administrator username does not contain `admin` or `administrator`, as required by the project.

---

# 8. Checking Service Status

To check whether the services are running:

```bash
docker compose -f srcs/docker-compose.yml ps
```

A healthy project should have the containers in a running state.

---

# 9. Checking the Website

You can test HTTPS from the terminal:

```bash
curl -k -I https://syasin.42.fr
```

A successful response confirms that NGINX is responding over HTTPS.

You can also open the website directly in a browser:

```text
https://syasin.42.fr
```

---

# 10. Checking HTTPS/TLS

The project supports:

```text
TLSv1.2
TLSv1.3
```

TLS 1.2 can be tested with:

```bash
openssl s_client \
  -connect syasin.42.fr:443 \
  -tls1_2 </dev/null
```

Older TLS versions such as TLS 1.1 are not enabled.

---

# 11. Checking Logs

If something is not working, view the service logs:

```bash
docker compose -f srcs/docker-compose.yml logs
```

To check one service:

```bash
docker compose -f srcs/docker-compose.yml logs nginx
```

```bash
docker compose -f srcs/docker-compose.yml logs wordpress
```

```bash
docker compose -f srcs/docker-compose.yml logs mariadb
```

---

# 12. Persistent Data

The project stores persistent data in:

```text
/home/syasin/data/mariadb
/home/syasin/data/wordpress
```

The data remains available when containers are removed and recreated normally.

Therefore:

```bash
make down
```

does not delete the website and database data.

Be careful with:

```bash
make fclean
```

because it removes the persistent project data according to the Makefile configuration.

---

# 13. Quick Usage Summary

### Start

```bash
make
```

### Check status

```bash
docker compose -f srcs/docker-compose.yml ps
```

### Open website

```text
https://syasin.42.fr
```

### Open WordPress admin

```text
https://syasin.42.fr/wp-admin
```

### Stop containers

```bash
make stop
```

### Stop and remove containers

```bash
make down
```

### Start them again

```bash
make start
```

---

# 14. Important Note

NGINX is the only entry point into the infrastructure.

Users should access the project through:

```text
https://syasin.42.fr
```

They should not connect directly to the WordPress/PHP-FPM or MariaDB containers.
