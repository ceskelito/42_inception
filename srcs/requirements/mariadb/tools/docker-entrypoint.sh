#!/usr/bin/env bash
set -Eeuo pipefail

: "${DATADIR:=/var/lib/mysql}"
: "${WORDPRESS_DB_PASS_FILE:=/run/secrets/wp_db_password}"

if [[ -r "$WORDPRESS_DB_PASS_FILE" ]]; then
    WORDPRESS_DB_PASSWORD="$(<"$WORDPRESS_DB_PASS_FILE")"
fi

: "${WORDPRESS_DB_PASSWORD:?missing password}"
: "${WORDPRESS_DB_USER:?missing user}"
: "${WORDPRESS_DB_NAME:?missing database}"

# Restrict values interpolated into SQL statements.
[[ "$WORDPRESS_DB_NAME" =~ ^[A-Za-z0-9_]+$ ]] || {
    echo "Invalid characters in WORDPRESS_DB_NAME" >&2
    exit 1
}
[[ "$WORDPRESS_DB_USER" =~ ^[A-Za-z0-9_]+$ ]] || {
    echo "Invalid characters in WORDPRESS_DB_USER" >&2
    exit 1
}
[[ "$WORDPRESS_DB_PASSWORD" =~ ^[A-Za-z0-9._~-]+$ ]] || {
    echo "Unsupported characters in WORDPRESS_DB_PASSWORD" >&2
    exit 1
}

install -d -o mysql -g mysql "$DATADIR" /run/mysqld

# Initialize MariaDB system tables only when they are missing.
if [[ ! -d "$DATADIR/mysql" ]]; then
    echo "Initializing MariaDB system tables..."
    mariadb-install-db \
        --user=mysql \
        --datadir="$DATADIR" \
        --skip-test-db
fi

# Start a temporary server that accepts connections only through a Unix socket.
socket=/run/mysqld/mariadb-init.sock
pidfile=/run/mysqld/mariadb-init.pid
logfile=/run/mysqld/mariadb-init.log

rm -f "$socket" "$pidfile"
mariadbd \
    --user=mysql \
    --datadir="$DATADIR" \
    --skip-networking \
    --socket="$socket" \
    --pid-file="$pidfile" \
    >"$logfile" 2>&1 &
tmp_pid=$!

cleanup() {
    mariadb-admin --no-defaults --protocol=socket --socket="$socket" \
        shutdown >/dev/null 2>&1 || true
    wait "$tmp_pid" 2>/dev/null || true
    rm -f "$socket" "$pidfile"
}
trap cleanup EXIT

# Wait for the temporary server to become ready.
ready=false
for _ in {1..30}; do
    if mariadb-admin --no-defaults --protocol=socket --socket="$socket" \
        ping --silent >/dev/null 2>&1; then
        ready=true
        break
    fi

    if ! kill -0 "$tmp_pid" 2>/dev/null; then
        break
    fi
    sleep 1
done

if [[ "$ready" != true ]]; then
    echo "Temporary MariaDB server failed to start:" >&2
    cat "$logfile" >&2
    exit 1
fi

# Create or update the WordPress database and user.
mariadb --no-defaults --protocol=socket --socket="$socket" <<SQL
CREATE DATABASE IF NOT EXISTS \`${WORDPRESS_DB_NAME}\`;
CREATE USER IF NOT EXISTS '${WORDPRESS_DB_USER}'@'%' IDENTIFIED BY '${WORDPRESS_DB_PASSWORD}';
ALTER USER '${WORDPRESS_DB_USER}'@'%' IDENTIFIED BY '${WORDPRESS_DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${WORDPRESS_DB_NAME}\`.* TO '${WORDPRESS_DB_USER}'@'%';
FLUSH PRIVILEGES;
SQL

# Stop the temporary server before starting the main server.
cleanup
trap - EXIT

unset WORDPRESS_DB_PASSWORD
exec "$@"
