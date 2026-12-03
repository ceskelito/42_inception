This document describes how a developer can:
    - Set up the environment from scratch (prerequisites, configuration files, secrets).
    - Build and launch the project using the Makefile and Docker Compose.
    - Use relevant commands to manage the containers and volumes.
    - Identify where the project data is stored and how it persists.

# Set up the environment from scratch
## Categorization of environment variables
This project uses environment variables from `srcs/.env` and Compose interpolation. Variables can be split into mandatory variables with no practical default, internal constants that are intentionally fixed in code or Compose, and configurable parameters with safe fallbacks. Missing values are handled in three different ways depending on the variable: hard failure at Compose interpolation time with `:?`, shell-entrypoint failure with parameter expansion checks, or fallback through `:-` defaults.

In practice, Compose enforces required values for `NGINX_WP_DOMAIN_NAME` and `INCEPTION_DATA_HOME` and stops with an explicit error if they are missing. Service entrypoints enforce required database credentials at runtime and stop the container with an error if values are missing. Optional database settings use default values when not provided.

### Mandatory, with no sane defaults
The mandatory variables in this project are `INCEPTION_USER`, `INCEPTION_DATA_HOME`, and `NGINX_WP_DOMAIN_NAME`.

`INCEPTION_USER` is required by the certificate generation script (`make_certs.sh`) and by the `.env` interpolation used to build default paths and domain values. If it is missing, `make_certs.sh` exits with `INCEPTION_USER not defined`.

`INCEPTION_DATA_HOME` is required by `docker-compose.yml` for both persistent volumes (`wp-database` and `wp-websites`) through `${INCEPTION_DATA_HOME:?DATA_HOME_NOT_SET}`. If it is not resolved, Compose fails before container startup. The Makefile has a fallback to `$HOME/data` for directory creation, but the Compose file still requires a valid `INCEPTION_DATA_HOME` value at runtime.

`NGINX_WP_DOMAIN_NAME` is required by the `nginx` service environment block through `${NGINX_WP_DOMAIN_NAME:?NGINX_WP_DOMAIN_NAME_NOT_SET}` and by `make_certs.sh` validation. If missing, Compose or certificate generation fails immediately.

### Internal build constants
Internal constants are values intentionally fixed in `docker-compose.yml`, Dockerfiles, or entrypoint scripts because they define stable service wiring and build behavior. They are not meant to be provided from `srcs/.env`.

Examples are the fixed WordPress database port (`WORDPRESS_DB_PORT: '3306'`), the external HTTPS mapping (`4343:443`), the internal FastCGI port exposure (`9000`), secret mount paths (`/run/secrets/wp_db_password` and generated TLS secret targets), and fixed mount destinations (`/var/lib/mysql` and `/var/www/html/wordpress/`).

If one of these values must change, edit the source of truth directly in `srcs/docker-compose.yml` or in the relevant Docker/entrypoint files, then rebuild the stack.

### Configurable parameters
Configurable parameters are optional and have safe defaults in Compose or entrypoints. In this project they are `WORDPRESS_DB_NAME`, `WORDPRESS_DB_USER`, and `WORDPRESS_DB_HOST` in Compose.

If not set, defaults are used: `WORDPRESS_DB_NAME=wp_db`, `WORDPRESS_DB_USER=wp_user`, and `WORDPRESS_DB_HOST=mariadb`. The host default also drives the MariaDB container name because `container_name` is based on the same variable. In WordPress startup checks, `WORDPRESS_DB_PORT` defaults to `3306`.

## Prerequisites
To run this project from scratch on Linux, you need Docker Engine with Docker Compose v2 plugin, GNU Make, Bash, and OpenSSL. The documented workflow assumes `docker compose` commands are available and that BuildKit-capable builds are supported by your Docker installation.

Your Linux user must be able to run Docker commands without interactive privilege escalation during the workflow. If your system requires it, add your user to the `docker` group and re-login before using `make up`.

Before first startup, ensure you can write inside the target data directory used by `INCEPTION_DATA_HOME`, and ensure your local name resolution can reach the selected domain (for example `yourlogin.42.fr`) by adding the host entry to `/etc/hosts` if needed.

## Configuration files
The required configuration file is `srcs/.env`. The usual setup flow is to copy `srcs/env.example` to `srcs/.env` and then customize values for your machine.

`srcs/docker-compose.yml` is versioned and defines services, networks, volumes, defaults, and required variable checks. The root `Makefile` is also versioned and provides the standard lifecycle commands and preflight checks.

From a developer perspective, `.env` is the project-local source of runtime configuration, while Compose and Makefile are the project source of orchestration logic. If `.env` is missing, Makefile targets that depend on it stop early with a clear error and setup hint.

## Secrets
Secrets are file-based and stored under the repository `secrets/` directory. This project expects three files: `secrets/wp_db_password`, `secrets/tls_crt`, and `secrets/tls_key`.

`wp_db_password` is mounted into MariaDB and WordPress as `/run/secrets/wp_db_password`. TLS certificate and key are mounted into Nginx as `/run/secrets/<domain>.crt` and `/run/secrets/<domain>.key` through Compose secret targets.

For bootstrap, use `secrets.example/` as a reference and generate real files locally. The Makefile checks TLS files before startup, and `make certs` can generate self-signed certificates through `make_certs.sh`. Secrets must stay local and must not be committed.

# Build and launch the project
## Using Makefile
The Makefile is the recommended interface for daily development. `make up` performs a full startup flow: it checks for `srcs/.env`, creates required host data directories under `INCEPTION_DATA_HOME`, verifies TLS files in `secrets/`, then runs `docker compose up -d --build --remove-orphans`.

`make all` is an alias of `make up`. `make down` stops and removes containers, `make stop` and `make start` control existing containers, `make logs` follows logs, and `make ps` shows service status.

For cleanup, `make clean` is equivalent to `make down`, while `make fclean` also removes volumes and local images with `down -v --rmi local`. `make re` does a full rebuild by chaining `fclean` then `all`.

## Using Docker Compose
If you prefer direct Compose usage, use `docker compose -f srcs/docker-compose.yml` followed by standard subcommands.

Typical equivalents are `up -d --build --remove-orphans`, `down --remove-orphans`, `start`, `stop`, `ps`, and `logs -f`. Use `down -v --rmi local` only when you intentionally want to delete persistent data and local images created by this project.

When using direct Compose commands, remember that the project still depends on `srcs/.env` and on secret files under `secrets/`, so the same prerequisites and checks still apply even without Make targets.

# Relevant commands to manage containers and volumes
## Manage containers
Container management can be done through Makefile targets or direct Compose commands. For routine operations, `make start`, `make stop`, `make restart`, `make ps`, and `make logs` are the fastest path.

For service-specific operations, use Compose directly, for example restarting only one service, showing logs of one service, or opening a shell inside one container with `docker compose -f srcs/docker-compose.yml exec <service> sh`.

Use full stack rebuild only when required. In many cases, rebuilding a single service with Compose is enough and avoids touching healthy containers.

## Manage volumes
This project declares named volumes `wp-database` and `wp-websites`, but both are backed by bind mounts to host directories under `${INCEPTION_DATA_HOME}`.

Because of that, deleting containers does not remove data. Data is removed only if you delete volumes with `down -v` and/or manually remove host directories under `INCEPTION_DATA_HOME`.

Useful lifecycle commands are `make down` for non-destructive stop/removal, `make fclean` for destructive cleanup, and Docker CLI inspection commands when you want to verify mountpoints and effective bindings.

# Persisent project data
## Identify where is stored
Persistent data is stored on the host filesystem under the path defined by `INCEPTION_DATA_HOME` in `srcs/.env`.

The Compose file binds `wp-database` to `${INCEPTION_DATA_HOME}/wp-database` and `wp-websites` to `${INCEPTION_DATA_HOME}/wp-websites`. MariaDB writes its data under `/var/lib/mysql` inside the container, which maps to the host `wp-database` directory. WordPress application files and content live under `/var/www/html/wordpress/`, mapped to the host `wp-websites` directory.

## How the data persist
Data persists because stateful paths are mapped outside container writable layers. Recreating or updating containers keeps data intact as long as host bind directories remain available and unchanged.

Non-destructive operations such as `make stop`, `make start`, `make down`, and `docker compose up --build` preserve data. Destructive operations such as `make fclean`, `docker compose down -v`, Docker volume pruning, or manual deletion of `${INCEPTION_DATA_HOME}/wp-database` and `${INCEPTION_DATA_HOME}/wp-websites` permanently remove persistent state.

For safe maintenance, treat `fclean` and `down -v` as reset actions and back up data directories before running them when data retention matters.
