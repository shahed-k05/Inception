all: up

up:
	mkdir -p /home/syasin/data/mariadb /home/syasin/data/wordpress
	docker compose -f srcs/docker-compose.yml up --build -d

down:
	docker compose -f srcs/docker-compose.yml down

stop:
	docker compose -f srcs/docker-compose.yml stop

start:
	docker compose -f srcs/docker-compose.yml start

clean:
	docker compose -f srcs/docker-compose.yml down -v

fclean: clean
	sudo rm -rf /home/syasin/data/mariadb/* /home/syasin/data/wordpress/*
	docker image rm -f mariadb:1.0 wordpress:1.0 nginx:1.0 2>/dev/null || true

re: fclean all

.PHONY: all up down stop start clean fclean re

