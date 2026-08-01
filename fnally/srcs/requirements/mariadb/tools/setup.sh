#!/bin/sh
set -eu

DATA_DIR="/var/lib/mysql"
SOCKET="/run/mysqld/mysqld.sock"

MYSQL_ROOT_PASSWORD="${MYSQL_ROOT_PASSWORD:?missing MYSQL_ROOT_PASSWORD}"
MYSQL_DATABASE="${MYSQL_DATABASE:?missing MYSQL_DATABASE}"
MYSQL_USER="${MYSQL_USER:?missing MYSQL_USER}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:?missing MYSQL_PASSWORD}"

mkdir -p /run/mysqld
chown -R mysql:mysql /run/mysqld "$DATA_DIR"

reset_datadir() {
    find "$DATA_DIR" -mindepth 1 -maxdepth 1 -exec rm -rf {} +
    mariadb-install-db \
        --user=mysql \
        --datadir="$DATA_DIR" \
        --basedir=/usr \
        --force
}

start_temp_server() {
    mariadbd \
        --user=mysql \
        --datadir="$DATA_DIR" \
        --socket="$SOCKET" \
        --skip-networking &

    server_pid="$!"
}

wait_for_temp_server() {
    while ! mariadb-admin --socket="$SOCKET" ping >/dev/null 2>&1; do
        if ! kill -0 "$server_pid" >/dev/null 2>&1; then
            return 1
        fi
        sleep 1
    done

    return 0
}

# Initialize database only on first run
if [ ! -d "$DATA_DIR/mysql" ]; then
    reset_datadir
fi

# Start temporary MariaDB server
start_temp_server

# Wait until MariaDB is ready; if the server exits during startup, rebuild the
# datadir once so a stale or incompatible volume does not block the stack.
if ! wait_for_temp_server; then
    echo "MariaDB startup failed, reinitializing datadir..."
    reset_datadir
    start_temp_server
    wait_for_temp_server
fi

# Configure database and users
if [ ! -f "$DATA_DIR/.initialized" ]; then

    mariadb --socket="$SOCKET" -uroot <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';

CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;

CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';

GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';

FLUSH PRIVILEGES;
EOF

    touch "$DATA_DIR/.initialized"

else

    mariadb --socket="$SOCKET" -uroot -p"$MYSQL_ROOT_PASSWORD" <<EOF
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;

CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';

GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';

FLUSH PRIVILEGES;

FLUSH PRIVILEGES;
EOF

fi

# Stop temporary server
mariadb-admin \
    --socket="$SOCKET" \
    -uroot \
    -p"$MYSQL_ROOT_PASSWORD" \
    shutdown

wait "$server_pid" || true

# Start MariaDB normally
exec mariadbd \
    --user=mysql \
    --datadir="$DATA_DIR" \
    --socket="$SOCKET" \
    --bind-address=0.0.0.0 \
    --port=3306
