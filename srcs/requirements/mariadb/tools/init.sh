#!/bin/sh

# stops the script in the first failure
set -e
MYSQL_PASSWORD=$(cat /run/secrets/db_password)
MYSQL_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)
# mariadb-install-db works by
# starting MariaDB server's mariadbd process in --bootstrap mode and sending commands to create the system database.
# mariadb-install-db initializes the system database inside  /var/lib/mysql.
if [ ! -d "/var/lib/mysql/mysql" ]; then
	echo "Initializing data directory..."
	chown -R mysql:mysql /var/lib/mysql
	mariadb-install-db --user=mysql --datadir=/var/lib/mysql > /dev/null

	# Start temporary server
	echo "Starting temporary MariaDB server for setup..."
	mariadbd --user=mysql --datadir=/var/lib/mysql --skip-networking &
	pid=$! # last process in the background, which it is MariaDB
	# what is the purpose of know last process ID? to stop temporary server when setup done.

	# check whether the temp server is running and ready to receive SQL commands
	for i in $(seq 1 30); do # 30 seconds time limit for MariaDB to run
		if mariadb-admin --socket=/run/mysqld/mysqld.sock ping --silent; then
			echo "MariaDB is ready!"
			break
		fi
		sleep 1
	done
	if ! mariadb-admin --socket=/run/mysqld/mysqld.sock ping --silent; then
		echo "MariaDB failed to start!" >&2
		exit 1
	fi

	# Execute SQL setup commands
	echo "Running setup SQL, create database and users..."
	# MYSQL_DATABASE and MYSQL_USER enviroment variables
	mariadb --socket=/run/mysqld/mysqld.sock -u root <<EOF
DROP USER IF EXISTS ''@'localhost';
DROP USER IF EXISTS ''@'$(hostname)';
DROP DATABASE IF EXISTS test;
ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
CREATE DATABASE IF NOT EXISTS ${MYSQL_DATABASE};
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
GRANT ALL PRIVILEGES ON ${MYSQL_DATABASE}.* TO '${MYSQL_USER}'@'%';
EOF

	# stop temp server
	kill "$pid" # send a signal(SIGTERM) to stop process
	wait "$pid" || true # waiting until the process end then continue
	# without wait, execution will shift to mariadbd server while the temp server still in the process of shutting down.

fi

# initialization done, start MariaDB with networking
echo "Starting MariaDB..."
exec mariadbd
