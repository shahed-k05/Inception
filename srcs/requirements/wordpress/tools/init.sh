#!/bin/sh

set -e
MYSQL_PASS=$(cat /run/secrets/db_password)

# mariadb-admin ping runs without cerdentials, so it connects as root with no pass
# the server rejects the login ("Access denied" in the logs) but it still replies
# and ping treats any repky as "server is alive" (exit code 0)
if ! mariadb-admin ping -h mariadb --wait=30 --silent; then
    echo "Error: Could not connect to MariaDB." >&2
    exit 1
fi
echo "MariaDB server is up. checking the database..."
if ! mariadb -h mariadb -u "$MYSQL_USER" -p"$MYSQL_PASS" -e "SELECT 1;" >/dev/null 2>&1; then
# the server is up, so a failure here means the user, pass or database is wrong
    echo "Error: MariaDB is running but the database information are wrong." >&2
    exit 1
fi
echo "MariaDB is ready! Proceeding with Wordpress setup..."
# wp-config.php is the primary core configuration file for a WordPress website
echo "Check for the core configuration file for a wordpress website..."
if [ ! -f /var/www/html/wp-config.php ]; then
    WP_ADMIN_PASS=$(cat /run/secrets/wp_admin_password)
    WP_USER_PASS=$(cat /run/secrets/wp_user_password)
    echo "Installing WordPress..."

    # download the wordpress core files into the current dir (/var/www/html)
    # --allow-root: WP-CLI refuses to run as root by default, and the contianer runs this script as root.
    wp core download --allow-root

    # generate wp-config.php, which holds the database connection settings
    wp config create --allow-root \
        --dbname="$MYSQL_DATABASE" \
        --dbuser="$MYSQL_USER" --dbpass="$MYSQL_PASS" --dbhost=mariadb:3306

    # runs the actual installation, creats the database tables, sets the site url and it's title
    # create the first user (admin)
    wp core install --allow-root --skip-email \
        --url="https://${DOMAIN_NAME}" --title="${WP_TITLE}" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASS}" \
        --admin_email="${WP_ADMIN_EMAIL}"

    # create the second user (author)
    wp user create --allow-root "${WP_USER}" "${WP_USER_EMAIL}" \
        --user_pass="${WP_USER_PASS}" --role=author
    chown -R www-data:www-data /var/www/html
fi

exec php-fpm8.2 -F
