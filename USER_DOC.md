# Table of Contents

- [Table of Contents](#table-of-contents)
- [Understand what services are provided by the stack](#understand-what-services-are-provided-by-the-stack)
- [Start and stop the project](#start-and-stop-the-project)
  - [Preparing the project for the first start](#preparing-the-project-for-the-first-start)
  - [Starting the project with Make](#starting-the-project-with-make)
  - [Complete Makefile command list](#complete-makefile-command-list)
- [Access the website and the administration panel](#access-the-website-and-the-administration-panel)
  - [Configure local domain resolution](#configure-local-domain-resolution)
  - [Open the website](#open-the-website)
  - [Open the WordPress administration panel](#open-the-wordpress-administration-panel)
- [Locate and manage credentials](#locate-and-manage-credentials)
  - [Credential types](#credential-types)
  - [Manage credentials before starting the project](#manage-credentials-before-starting-the-project)
  - [Locate credentials inside running containers](#locate-credentials-inside-running-containers)
- [Check that the services are running correctly](#check-that-the-services-are-running-correctly)
  - [Container status](#container-status)
  - [Container logs](#container-logs)
  - [HTTP and TLS check](#http-and-tls-check)
  - [Database check](#database-check)
  - [Troubleshooting](#troubleshooting)
    - [`make up` reports missing `.env`](#make-up-reports-missing-env)
    - [`make up` reports missing TLS files](#make-up-reports-missing-tls-files)
    - [The domain cannot be reached](#the-domain-cannot-be-reached)
    - [A container is restarting repeatedly](#a-container-is-restarting-repeatedly)

This document explains, in clear and simple terms, how an end user or administrator can:

- Understand what services are provided by the stack.
- Start and stop the project.
- Access the website and the administration panel.
- Locate and manage credentials.
- Check that the services are running correctly.

# Understand what services are provided by the stack

The project provides a complete **WordPress** environment with three containers:

| Service | Container name | Responsibility |
|---|---|---|
| `nginx` | `nginx` | Public HTTPS web server, TLS termination, and forwarding of PHP requests |
| `wordpress` | `wordpress` | WordPress application and PHP-FPM process |
| `mariadb` | `mariadb` by default | MariaDB database used by WordPress |

To list the services actually declared in this project’s Compose file, run:

```bash
docker compose -f srcs/docker-compose.yml config --services
```

The containers communicate over the internal Docker network named `inception`. Only Nginx publishes a host port: **HTTPS on port `443`**.

The database name and database user have defaults of `wp_db` and `wp_user`, unless customized in `srcs/.env`. MariaDB is connected to WordPress through the internal container name `mariadb` on port `3306`.

The default host URL is:

```text
https://<NGINX_WP_DOMAIN_NAME>:443
```

For example, if `NGINX_WP_DOMAIN_NAME=yourlogin.42.fr`, open:

```text
https://yourlogin.42.fr:443
```

# Start and stop the project

## Preparing the project for the first start

Before starting the stack, create and configure `srcs/.env`:

```bash
cp srcs/env.example srcs/.env
```

Set at least:

- `INCEPTION_USER` to the host login name.
- `INCEPTION_DATA_HOME` to an absolute path where persistent data will be stored.
- `NGINX_WP_DOMAIN_NAME` to the local domain used to access WordPress.
- `WORDPRESS_ADMIN` and `WORDPRESS_ADMIN_EMAIL` to the initial WordPress administrator account.

`WORDPRESS_TITLE` is optional and defaults to `Inception WordPress`.

Generate the database password:

```bash
mkdir -p secrets
openssl rand -base64 32 > secrets/wp_db_password
openssl rand -base64 32 > secrets/wp_admin_password
chmod 600 secrets/wp_db_password
chmod 600 secrets/wp_admin_password
```

Generate the TLS certificate and key:

```bash
make certs
```

The first complete startup is:

```bash
make up
```

To regenerate an existing certificate, use:

```bash
FORCE=1 make certs
```

## Starting the project with Make

Start or rebuild and start the complete stack:

```bash
make up
```

The `up` target checks `srcs/.env`, creates the host data directories, verifies that both TLS files exist, and then runs Docker Compose in detached mode.

Stop and remove the containers while preserving project data:

```bash
make down
```

This is the recommended command for normal shutdown. It removes the containers but leaves data under `INCEPTION_DATA_HOME`.

Stop without removing containers:

```bash
make stop
```

Start existing containers again:

```bash
make start
```

Restart the complete stack:

```bash
make restart
```

Stop and remove containers, volumes, and project local images:

```bash
make fclean
```

This command is destructive and may remove Docker-managed volume resources. It does **not** automatically delete the host directories under `INCEPTION_DATA_HOME`; however, resetting or deleting those directories is also destructive and permanently removes MariaDB and WordPress data.

Run a full cleanup followed by a complete rebuild:

```bash
make re
```

Before using `make fclean` or `make re`, back up:

- `${INCEPTION_DATA_HOME}/wp-database`
- `${INCEPTION_DATA_HOME}/wp-websites`

## Complete Makefile command list

| Command | Description |
|---|---|
| `make all` | Alias for `make up` and default target |
| `make up` | Check configuration, create data directories, verify TLS, build, and start |
| `make down` | Stop and remove containers while preserving host data |
| `make start` | Start existing containers |
| `make stop` | Stop running containers |
| `make logs` | Follow all container logs |
| `make ps` | Show container status |
| `make restart` | Stop, then start the complete stack |
| `make clean` | Alias for `make down` |
| `make fclean` | Remove containers, volumes, and project local images |
| `make re` | Run `make fclean`, then `make all` |
| `make certs` | Generate or reuse the local TLS certificate and key |
| `make help` | Display all available Makefile targets |

# Access the website and the administration panel

## Configure local domain resolution

The Nginx container serves both `<domain>` and `www.<domain>`, but the browser must know how to resolve the domain. For local testing, add an entry to `/etc/hosts`, replacing `yourlogin.42.fr` with the value of `NGINX_WP_DOMAIN_NAME`:

```text
127.0.0.1 yourlogin.42.fr
```

Open `/etc/hosts` with administrator privileges and add the line if it does not already exist:

```bash
sudo nano /etc/hosts
```

## Open the website

After `make up`, open:

```text
https://<NGINX_WP_DOMAIN_NAME>:443
```

For example:

```text
https://yourlogin.42.fr:443
```

Because the certificate is self-signed, the browser may show a security warning. This is expected in a local development environment. Accept or add the local certificate to the browser trust store only if you control the local domain and understand the security implications.

The certificate covers both:

- `NGINX_WP_DOMAIN_NAME`
- `www.${NGINX_WP_DOMAIN_NAME}`

## Open the WordPress administration panel

After the initial WordPress installation, open:

```text
https://<NGINX_WP_DOMAIN_NAME>:443/wp-admin
```

Log in with the `WORDPRESS_ADMIN` username from `srcs/.env` and the password stored in `secrets/wp_admin_password`. These are **not** the MariaDB credentials. The account and password are used only during the initial WordPress installation; changing the secret later does not change an already-installed WordPress account password.

# Locate and manage credentials

## Credential types

| Credential | Storage location | Used by |
|---|---|---|
| Database password | `secrets/wp_db_password` | MariaDB and WordPress |
| WordPress administrator password | `secrets/wp_admin_password` | WordPress initial installation |
| Database name | `srcs/.env` or `wp_db` default | MariaDB and WordPress |
| Database user | `srcs/.env` or `wp_user` default | MariaDB and WordPress |
| WordPress administrator username and email | `WORDPRESS_ADMIN` and `WORDPRESS_ADMIN_EMAIL` in `srcs/.env` | WordPress initial installation |
| TLS certificate | `secrets/tls_crt` | Nginx |
| TLS private key | `secrets/tls_key` | Nginx |

Keep all files in `secrets/` private and never commit them to Git. The private key should normally have mode `600`, and the certificate should normally have mode `644`.

## Manage credentials before starting the project

Database settings can be configured in `srcs/.env`:

```dotenv
WORDPRESS_DB_NAME=wp_db
WORDPRESS_DB_USER=wp_user
WORDPRESS_DB_HOST=mariadb
```

`WORDPRESS_DB_HOST` also determines the MariaDB container name. Do not change the database port: it is internally fixed to `3306`.

Change the database password by replacing `secrets/wp_db_password`:

```bash
openssl rand -base64 32 > secrets/wp_db_password
chmod 600 secrets/wp_db_password
```

Then recreate the containers so all services receive the new secret:

```bash
make down
make up
```

Changing the database password after WordPress or MariaDB has already initialized the database may require database-side maintenance. The password change alone does not automatically update an existing MariaDB user.

The WordPress administrator account is managed from the WordPress administration panel. A user with administrator privileges can add users, reset passwords, and change roles under:

```text
Users -> Add New
```

or:

```text
Users -> Profile
```

## Locate credentials inside running containers

The database password is mounted in MariaDB and WordPress as `/run/secrets/wp_db_password`:

```bash
docker compose -f srcs/docker-compose.yml exec mariadb sh
docker compose -f srcs/docker-compose.yml exec wordpress sh
```

From inside either container, verify that the secret file exists:

```bash
ls -l /run/secrets/wp_db_password
cat /run/secrets/wp_db_password
```

Do not print or share the secret unnecessarily. Database environment variables are also visible in the container environment:

```bash
docker compose -f srcs/docker-compose.yml exec mariadb env | grep '^WORDPRESS_DB_'
docker compose -f srcs/docker-compose.yml exec wordpress env | grep '^WORDPRESS_DB_'
```

The TLS secret targets inside Nginx are derived from `NGINX_WP_DOMAIN_NAME`:

```text
/run/secrets/<domain>.crt
/run/secrets/<domain>.key
```

You can inspect mounted secret names without exposing their private key contents:

```bash
docker compose -f srcs/docker-compose.yml exec nginx ls -l /run/secrets
```

# Check that the services are running correctly

## Container status

Show the status of the complete stack:

```bash
make ps
```

The expected services are:

- `nginx`
- `mariadb`
- `wordpress`

MariaDB uses a health check that executes `SELECT 1`. WordPress is started only after MariaDB is healthy. Nginx depends on WordPress.

You can also inspect Compose directly:

```bash
docker compose -f srcs/docker-compose.yml ps
```

## Container logs

Follow logs for every service:

```bash
make logs
```

Follow logs for one service only:

```bash
docker compose -f srcs/docker-compose.yml logs -f nginx
docker compose -f srcs/docker-compose.yml logs -f wordpress
docker compose -f srcs/docker-compose.yml logs -f mariadb
```

Stop log following by pressing `Ctrl+C`.

## HTTP and TLS check

Test the HTTPS endpoint from the host with certificate verification disabled for the self-signed certificate:

```bash
curl -kI "https://<NGINX_WP_DOMAIN_NAME>:443"
```

For example:

```bash
curl -kI "https://yourlogin.42.fr:443"
```

A successful test normally returns an HTTP status response rather than a connection error.

## Database check

Check the MariaDB health status:

```bash
docker compose -f srcs/docker-compose.yml ps mariadb
```

Then run the database health query manually:

```bash
docker compose -f srcs/docker-compose.yml exec mariadb sh -c \
  'mariadb -h localhost -u"$WORDPRESS_DB_USER" "$WORDPRESS_DB_NAME" -p"$(cat /run/secrets/wp_db_password)" -N -B -e "SELECT 1"'
```

If the query prints `1`, MariaDB is reachable and the configured database credentials work.

## Troubleshooting

### `make up` reports missing `.env`

Create the local environment file:

```bash
cp srcs/env.example srcs/.env
```

### `make up` reports missing TLS files

Generate the certificate:

```bash
make certs
```

### The domain cannot be reached

- Verify `NGINX_WP_DOMAIN_NAME` in `srcs/.env`.
- Verify the matching line exists in `/etc/hosts`.
- Verify port `443` is available and not used by another process.
- Verify Docker is running.

### A container is restarting repeatedly

Inspect its logs:

```bash
docker compose -f srcs/docker-compose.yml logs --tail=100 nginx
docker compose -f srcs/docker-compose.yml logs --tail=100 wordpress
docker compose -f srcs/docker-compose.yml logs --tail=100 mariadb
```

Common causes include missing secrets, invalid database settings, permission problems on `INCEPTION_DATA_HOME`, or unavailable host data directories.
