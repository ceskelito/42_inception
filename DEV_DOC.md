# Table of Contents

- [Set up the environment from scratch](#set-up-the-environment-from-scratch)
  - [Categorization of environment variables](#categorization-of-environment-variables)
    - [Mandatory, with no sane defaults](#mandatory-with-no-sane-defaults)
    - [Internal build constants](#internal-build-constants)
    - [Configurable parameters](#configurable-parameters)
  - [Prerequisites](#prerequisites)
  - [Configuration files](#configuration-files)
  - [Secrets](#secrets)
- [Build and launch the project](#build-and-launch-the-project)
  - [Using Makefile](#using-makefile)
  - [Using Docker Compose](#using-docker-compose)
- [Relevant commands to manage containers and volumes](#relevant-commands-to-manage-containers-and-volumes)
  - [Manage containers](#manage-containers)
  - [Manage volumes](#manage-volumes)
- [Persistent project data](#persistent-project-data)
  - [Identify where it is stored](#identify-where-it-is-stored)
  - [How the data persists](#how-the-data-persists)

This document describes how a developer can:

- Set up the environment from scratch, including prerequisites, configuration files, and secrets.
- Build and launch the project using the **Makefile** and **Docker Compose**.
- Use relevant commands to manage containers and volumes.
- Identify where project data is stored and how it persists.

# Set up the environment from scratch

## Categorization of environment variables

This project receives configuration from `srcs/.env` and from Docker Compose interpolation. Variables belong to one of three groups:

- **Mandatory variables** have no practical fallback and must be defined.
- **Internal build constants** are fixed in Compose, Dockerfiles, or entrypoints.
- **Configurable parameters** are optional and have safe fallback values.

Missing values are handled differently depending on their purpose. Compose uses `${VARIABLE:?MESSAGE}` for hard failures and `${VARIABLE:-default}` for optional defaults. The Bash entrypoints use shell parameter checks to stop startup when a required database secret or setting is unavailable.

| Category | Expected source | Missing-value behavior |
|---|---|---|
| Mandatory | `srcs/.env` | Compose or an entrypoint reports an error and stops |
| Internal constant | `srcs/docker-compose.yml`, Dockerfile, or entrypoint | The value is fixed and is not read from `.env` |
| Configurable | `srcs/.env`, with a Compose or entrypoint fallback | The default value is used |

### Mandatory, with no sane defaults

| Variable | Required for | Missing-value behavior |
|---|---|---|
| `INCEPTION_USER` | Certificate generation and `.env`-derived values | `make_certs.sh` exits with `INCEPTION_USER not defined` |
| `INCEPTION_DATA_HOME` | MariaDB and WordPress bind-mount paths | Compose fails with `DATA_HOME_NOT_SET` |
| `NGINX_WP_DOMAIN_NAME` | Nginx server name and TLS secret names | Compose fails with `NGINX_WP_DOMAIN_NAME_NOT_SET`; certificate generation also exits |
| `WORDPRESS_ADMIN` | Initial WordPress administrator username | Compose fails with `WORDPRESS_ADMIN_NOT_SET` |
| `WORDPRESS_ADMIN_EMAIL` | Initial WordPress administrator email | Compose fails with `WORDPRESS_ADMIN_EMAIL_NOT_SET` |

**`INCEPTION_USER`** must identify the host user and is used when interpolating default values in `srcs/.env`. It is also included in the generated certificate subject and in the certificate common name.

**`INCEPTION_DATA_HOME`** is the absolute host path that contains the persistent application directories. Docker Compose requires it for both `wp-database` and `wp-websites`. The Makefile also uses it to create the directories, with `$HOME/data` as a Makefile fallback; however, Compose itself still requires `INCEPTION_DATA_HOME` to be resolved.

**`NGINX_WP_DOMAIN_NAME`** is used as the Nginx server name and to construct the TLS secret target names. Both `NGINX_WP_DOMAIN_NAME` and `www.${NGINX_WP_DOMAIN_NAME}` are covered by the generated self-signed certificate.

### Internal build constants

Internal constants define stable service wiring and container behavior. They are intentionally placed in code or in `docker-compose.yml`, so they should not be added to `srcs/.env` unless the implementation is deliberately changed.

| Constant | Current value | Where it is defined |
|---|---|---|
| Database port | `3306` | `docker-compose.yml` and WordPress entrypoint fallback |
| Database secret path | `/run/secrets/wp_db_password` | `docker-compose.yml` and entrypoint scripts |
| WordPress administrator secret path | `/run/secrets/wp_admin_password` | `docker-compose.yml` and WordPress entrypoint |
| Nginx HTTPS mapping | `443:443` | `docker-compose.yml` |
| WordPress FastCGI port | `9000` | `docker-compose.yml` |
| MariaDB mount destination | `/var/lib/mysql` | `docker-compose.yml` |
| WordPress mount destination | `/var/www/html/wordpress/` | `docker-compose.yml` |

If one of these values must change, update the relevant source file—normally `srcs/docker-compose.yml` or a service entrypoint—and rebuild the affected containers. Changing only `srcs/.env` will not override a hardcoded value.

### Configurable parameters

The following parameters are optional. Their definitions may be uncommented and customized in `srcs/.env`.

| Variable | Default | Purpose |
|---|---|---|
| `WORDPRESS_DB_NAME` | `wp_db` | WordPress and MariaDB database name |
| `WORDPRESS_DB_USER` | `wp_user` | MariaDB and WordPress database user |
| `WORDPRESS_DB_HOST` | `mariadb` | MariaDB hostname; it also determines the MariaDB container name |
| `WORDPRESS_DB_PORT` | `3306` | WordPress database connection port |
| `WORDPRESS_TITLE` | `Inception WordPress` | Initial WordPress site title |

If an optional variable is not defined, Compose uses its `:-` fallback. The database entrypoint also requires the database name, database user, and password secret to be available before it initializes MariaDB.

## Prerequisites

The environment requires the following tools:

- **Docker Engine** and the **Docker Compose v2 plugin**, with `docker compose` available.
- **GNU Make** `4+`.
- **Bash** for the entrypoints and certificate script.
- **OpenSSL** for generating a self-signed TLS certificate.
- **Docker BuildKit-capable** builds.

The project also requires permission to run Docker commands. If Docker requires elevated privileges, add the local user to the `docker` group and create a new login session before running `make up`:

```bash
sudo usermod -aG docker "$USER"
```

Before the first startup, verify that:

- The host user can write under `INCEPTION_DATA_HOME`.
- The Nginx domain resolves locally, if the domain is being tested on the same machine.
- The Docker daemon is running.
- Port `443` is available on the host.

For local browser access, an entry such as the following can be added to `/etc/hosts`:

```text
127.0.0.1 yourlogin.42.fr
```

## Configuration files

| File | Status | Purpose |
|---|---|---|
| `srcs/env.example` | Versioned template | Documents the supported environment variables and example values |
| `srcs/.env` | Local-only configuration | Defines host-specific values required by Compose and scripts |
| `srcs/docker-compose.yml` | Versioned configuration | Defines services, network, volumes, secrets, ports, and health checks |
| `Makefile` | Versioned automation | Provides the standard setup and lifecycle commands |
| `make_certs.sh` | Versioned script | Generates local TLS key and certificate files |

Create the local environment file from the template:

```bash
cp srcs/env.example srcs/.env
```

Then set at least `INCEPTION_USER`, `INCEPTION_DATA_HOME`, and `NGINX_WP_DOMAIN_NAME`. `srcs/.env` is the project-local source of runtime configuration, while `srcs/docker-compose.yml` and the `Makefile` contain the orchestration logic.

If `srcs/.env` is missing, targets that require it stop with a clear error and a hint to copy `srcs/env.example`.

## Secrets

All sensitive files are stored locally under `secrets/` and must **not** be committed to Git.

| Secret file | Mounted target | Consumers |
|---|---|---|
| `secrets/wp_db_password` | `/run/secrets/wp_db_password` | MariaDB and WordPress |
| `secrets/wp_admin_password` | `/run/secrets/wp_admin_password` | WordPress initial installation |
| `secrets/tls_crt` | `/run/secrets/<domain>.crt` | Nginx |
| `secrets/tls_key` | `/run/secrets/<domain>.key` | Nginx |

A database password can be generated locally with:

```bash
mkdir -p secrets
openssl rand -base64 32 > secrets/wp_db_password
openssl rand -base64 32 > secrets/wp_admin_password
chmod 600 secrets/wp_db_password
chmod 600 secrets/wp_admin_password
```

The TLS files can be generated through the Makefile:

```bash
make certs
```

The certificate script generates `secrets/tls_crt` and `secrets/tls_key`, validates `INCEPTION_USER` and `NGINX_WP_DOMAIN_NAME`, and assigns restrictive permissions to the private key. Certificates are idempotent unless `FORCE=1` is used:

```bash
FORCE=1 make certs
```

The Makefile rejects startup if either `secrets/tls_crt` or `secrets/tls_key` is missing.

# Build and launch the project

## Using Makefile

The Makefile is the recommended interface for normal development.

| Command | Action | Data impact |
|---|---|---|
| `make up` / `make all` | Check `.env`, create data directories, verify TLS, and start the stack | Preserves existing bind-mount data |
| `make down` / `make clean` | Stop and remove containers with `--remove-orphans` | Preserves bind-mount data |
| `make stop` | Stop running containers | Preserves bind-mount data |
| `make start` | Start existing containers | Preserves bind-mount data |
| `make restart` | Stop, then start the complete stack | Preserves bind-mount data |
| `make ps` | Show container status | None |
| `make logs` | Follow container logs | None |
| `make certs` | Generate local TLS certificate and key files | Creates or reuses secret files |
| `make fclean` | Remove containers, volumes, and project local images | Removes persistent named-volume bindings; back up host data first |
| `make re` | Run `make fclean`, then `make all` | Destructive full rebuild |

The first startup is typically:

```bash
cp srcs/env.example srcs/.env
openssl rand -base64 32 > secrets/wp_db_password
make certs
make up
```

The `make up` target performs `docker compose up -d --build --remove-orphans` after its preflight checks. The containers are then available according to the port and domain configured in `docker-compose.yml`.

## Using Docker Compose

Direct Compose commands can be used when service-specific control is needed:

```bash
docker compose -f srcs/docker-compose.yml up -d --build --remove-orphans
docker compose -f srcs/docker-compose.yml down --remove-orphans
docker compose -f srcs/docker-compose.yml start
docker compose -f srcs/docker-compose.yml stop
docker compose -f srcs/docker-compose.yml ps
docker compose -f srcs/docker-compose.yml logs -f
```

Use `docker compose down -v --rmi local` only for a destructive reset. Direct Compose usage does **not** replace the Makefile preflight checks: `srcs/.env` and all required files under `secrets/` must still exist and be valid.

# Relevant commands to manage containers and volumes

## Manage containers

Use Makefile targets for routine stack operations:

```bash
make ps
make logs
make stop
make start
make restart
```

Use Compose for a single service:

```bash
docker compose -f srcs/docker-compose.yml ps
docker compose -f srcs/docker-compose.yml restart nginx
docker compose -f srcs/docker-compose.yml logs -f wordpress
docker compose -f srcs/docker-compose.yml exec mariadb sh
docker compose -f srcs/docker-compose.yml exec wordpress sh
```

| Operation | Recommended command | Example |
|---|---|---|
| Show all services | Makefile or Compose | `make ps` |
| Follow logs | Makefile or Compose | `make logs` |
| Restart one service | Compose | `docker compose -f srcs/docker-compose.yml restart nginx` |
| Open a shell | Compose | `docker compose -f srcs/docker-compose.yml exec wordpress sh` |
| Rebuild one service | Compose | `docker compose -f srcs/docker-compose.yml up -d --build wordpress` |

A full rebuild is normally unnecessary for a small source change. Rebuild only the affected service unless the shared network, volume, or configuration changed.

## Manage volumes

Docker Compose declares `wp-database` and `wp-websites` as named volumes. Both volumes use Docker's local driver with a bind-mount `device`, because the Compose file binds each volume to a host directory under `INCEPTION_DATA_HOME`.

| Volume | Container path | Host path |
|---|---|---|
| `wp-database` | `/var/lib/mysql` | `${INCEPTION_DATA_HOME}/wp-database` |
| `wp-websites` | `/var/www/html/wordpress/` | `${INCEPTION_DATA_HOME}/wp-websites` |

Useful volume inspections include:

```bash
docker volume ls
docker volume inspect inception_wp-database
docker volume inspect inception_wp-websites
```

Stopping or removing containers does not delete host data. The data remains until the bind-mount directories are deleted or the stack is removed with `down -v`/`make fclean`. Since Docker volume names can include the Compose project name, use `docker volume ls` to confirm the exact names.

# Persistent project data

## Identify where it is stored

Persistent data is stored outside the containers on the host filesystem under `INCEPTION_DATA_HOME`.

- `wp-database` contains MariaDB database files, stored by the container in `/var/lib/mysql`.
- `wp-websites` contains WordPress application files and persistent content, stored by the container in `/var/www/html/wordpress/`.

If `INCEPTION_DATA_HOME=/home/yourlogin/data`, the effective layout is:

```text
/home/yourlogin/data/
├── wp-database/       # MariaDB data
└── wp-websites/       # WordPress files and content
```

The bind-mounted directories are created by `make up` before Compose starts. Docker Compose may also create them, but the Makefile preflight is the documented setup path and makes the directories available with `mkdir -p`.

## How the data persists

Data persists because MariaDB and WordPress write to host-backed paths instead of only to the container writable layer. Recreating or rebuilding a container preserves the database and WordPress files if the same `INCEPTION_DATA_HOME` and both bind-mount directories remain intact.

| Operation | Containers | Host bind-mount data |
|---|---|---|
| `make stop` / `make start` | Stopped and started again | Preserved |
| `make down` | Removed | Preserved |
| `docker compose up --build` | Recreated if needed | Preserved |
| `make fclean` / `down -v` | Removed | Bind-mount directories are not automatically deleted, but Compose volume resources are removed; manual host cleanup removes all project data |
| Delete `${INCEPTION_DATA_HOME}/wp-database` | Removed manually | MariaDB state is permanently lost |
| Delete `${INCEPTION_DATA_HOME}/wp-websites` | Removed manually | WordPress files and content are permanently lost |

For safe maintenance, treat `make fclean`, `docker compose down -v`, Docker volume pruning, and manual deletion of `wp-database` or `wp-websites` as reset actions. Back up both directories before running one of these operations when data retention matters.
