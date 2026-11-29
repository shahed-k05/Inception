# Base image that defines the starting point for build process.
# Dockerfile create additional layers on top of the base image
FROM debian:bookworm

# execute a command while building the image, each RUN creates a new layer on top of the current image, so using && will reduce layers.
RUN apt-get update \
	&& apt-get install -y mariadb-server \
	&& rm -rf /var/lib/apt/lists/* \
	&& rm -rf /var/lib/mysql/*

# chown: change owner, chown USER:GROUP PATH
RUN mkdir -p /run/mysqld && chown mysql:mysql /run/mysqld

# port
EXPOSE 3306

# image metadata
LABEL version="1.0"
LABEL description="MariaDB Server"

# config/option file
# conf/50-server.cnf source vm
# direction to /etc/mysql/mariadb.conf.d/50-server.cnf inside the image
COPY conf/50-server.cnf /etc/mysql/mariadb.conf.d/50-server.cnf

# script
COPY tools/init.sh /usr/local/bin/init.sh

RUN chmod +x /usr/local/bin/init.sh

# inside the image
ENTRYPOINT ["/usr/local/bin/init.sh"]
