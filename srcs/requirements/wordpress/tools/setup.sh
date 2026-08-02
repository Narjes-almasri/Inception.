#!/bin/sh
set -eu

WP_DIR=/var/www/html

# Database connection variables (from .env via docker compose)
DB_NAME="${MYSQL_DATABASE:-wordpress}"
DB_USER="${MYSQL_USER:-wp_user}"
DB_PASSWORD="${MYSQL_PASSWORD:-wp_pass}"
DB_HOST="${DB_HOST:-mariadb}"

# Domain for WordPress site URL
DOMAIN="${DOMAIN_NAME:-localhost}"

# WordPress admin credentials (must not contain admin/Admin/administrator/Administrator)
WP_ADMIN_USER="${WP_ADMIN_USER:-leenwp}"
WP_ADMIN_PASSWORD="${WP_ADMIN_PASSWORD:-Leenwp2004!}"
WP_ADMIN_EMAIL="${WP_ADMIN_EMAIL:-leenwp@localhost}"

# WordPress second (non-admin) user
WP_USER="${WP_USER:-leenuser}"
WP_USER_PASSWORD="${WP_USER_PASSWORD:-Leenuser2004!}"
WP_USER_EMAIL="${WP_USER_EMAIL:-leenuser@localhost}"

# ──────────────────────────────────────────────────────────────────────────────
# 1. Create wp-config.php from the sample if not already present
# ──────────────────────────────────────────────────────────────────────────────
if [ ! -f "$WP_DIR/wp-config.php" ]; then
    if [ -f "$WP_DIR/wp-config-sample.php" ]; then
        cp "$WP_DIR/wp-config-sample.php" "$WP_DIR/wp-config.php"

        sed -i "s/database_name_here/${DB_NAME}/"   "$WP_DIR/wp-config.php"
        sed -i "s/username_here/${DB_USER}/"         "$WP_DIR/wp-config.php"
        sed -i "s/password_here/${DB_PASSWORD}/"     "$WP_DIR/wp-config.php"
        sed -i "s/localhost/${DB_HOST}/"             "$WP_DIR/wp-config.php"

        # Append fresh authentication keys and salts from the WordPress API
        SALT=$(curl -s https://api.wordpress.org/secret-key/1.1/salt/ 2>/dev/null || true)
        if [ -n "$SALT" ]; then
            printf '%s\n' "$SALT" >> "$WP_DIR/wp-config.php"
        fi
    fi
fi

# ──────────────────────────────────────────────────────────────────────────────
# 2. Set correct ownership and permissions on the WordPress directory
# ──────────────────────────────────────────────────────────────────────────────
chown -R www-data:www-data "$WP_DIR"
find "$WP_DIR" -type d -exec chmod 755 {} \;
find "$WP_DIR" -type f -exec chmod 644 {} \;

# ──────────────────────────────────────────────────────────────────────────────
# 3. Wait for MariaDB to be reachable before running WP-CLI
# ──────────────────────────────────────────────────────────────────────────────
echo "Waiting for MariaDB at ${DB_HOST}..."
until mariadb -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASSWORD" "$DB_NAME" \
      -e "SELECT 1;" >/dev/null 2>&1; do
    sleep 2
done
echo "MariaDB is ready."

# ──────────────────────────────────────────────────────────────────────────────
# 4. Install WordPress core and create the two required users (if not already done)
#    Subject rule: two users in the DB; admin name must not contain admin/Admin/
#    administrator/Administrator.
# ──────────────────────────────────────────────────────────────────────────────
if ! wp core is-installed --allow-root --path="$WP_DIR" 2>/dev/null; then
    echo "Installing WordPress..."
    wp core install \
        --allow-root \
        --path="$WP_DIR" \
        --url="https://${DOMAIN}" \
        --title="Inception" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --skip-email

    echo "Creating second WordPress user..."
    wp user create \
        --allow-root \
        --path="$WP_DIR" \
        "${WP_USER}" \
        "${WP_USER_EMAIL}" \
        --user_pass="${WP_USER_PASSWORD}" \
        --role=author

    echo "WordPress installation complete."
fi

# ──────────────────────────────────────────────────────────────────────────────
# 5. Start PHP-FPM in foreground as PID 1 (no daemon, no infinite-loop hacks)
# ──────────────────────────────────────────────────────────────────────────────
if command -v php-fpm8.2 >/dev/null 2>&1; then
    exec php-fpm8.2 -F
else
    exec php-fpm -F
fi
