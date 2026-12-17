*This project has been created as part of the 42 curriculum by rceschel*

  
<p align="center">
  <img src="https://img.shields.io/badge/42_Project-Inception-000000?style=for-the-badge&logo=42&logoColor=white" alt="42 Project: Inception">
  <img src="https://img.shields.io/badge/Linux-FCC624?style=for-the-badge&logo=linux&logoColor=black" alt="Linux">
  <img src="https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white" alt="Docker">
</p>

# Table of Contents

- [Table of Contents](#table-of-contents)
- [Description](#description)
    - [Stack managing overview](#stack-managing-overview)
    - [Secrets and variables overview](#secrets-and-variables-overview)
- [Instructions](#instructions)
    - [Dependencies:](#dependencies)
    - [Clone the project, set up environment and start the services:](#clone-the-project-set-up-environment-and-start-the-services)
- [Project Description](#project-description)
  - [Virtual Machine vs Docker](#virtual-machine-vs-docker)
  - [Secrets vs Environment Variables](#secrets-vs-environment-variables)
      - [Environment variables](#environment-variables)
      - [Docker secrets](#docker-secrets)
      - [Docker context](#docker-context)
  - [Docker Network vs Host Network](#docker-network-vs-host-network)
    - [Docker network](#docker-network)
    - [Host network](#host-network)
  - [Docker Volumes vs Bind Mounts](#docker-volumes-vs-bind-mounts)
    - [Docker volumes](#docker-volumes)
    - [Bind mounts](#bind-mounts)
- [Resources](#resources)
  - [General](#general)
  - [Nginx](#nginx)
  - [Mariadb](#mariadb)
  - [Wordpress](#wordpress)
  - [Docs references](#docs-references)
  - [non-linkable resources](#non-linkable-resources)

# Description

Wordpress with MariaDB and nignx, reproducile, containerized.

This is the first docker-related project of the 42 school, it aims to explore the containers world building up a fully functional Wordpress istance, using nginx as a web server and MariaDB as backend.

The learning aims of the project are:
  - Write production level docker images
  - Write production level docker entrypoints
  - Coordinate the deploy with Docker Compose
  - Properly manage data persistence
  - Properly manage sensitive information with environment variables and secrets
  - Docker networking

The following collateral knowledge is also acquired:
  - Configuring nginx, mariadb and wordpress from scratch
  - Write production level, strong and fail proofed bash script in strict-mode

### Stack managing overview

Every service of the stack has its own image and runs in a separated container, and communicate with the other on a docker network.

The services deploy is coordinated with Docker Compose.

Every image starts from scratch, with debian bookworm base image, installing only the necessary packages.

### Secrets and variables overview

In this projects, the environment variables are used only to set up some configurable behavior, like che data home on the host machine for persistemt data and the domain for nginx.

Sensitive information, like tls certificates and database passwords, are properly managed as secrets.

You can find more detailed informations in `USER_DOC.md` and `DEV_DOC.md`

# Instructions

### Dependencies:
- `Docker v. 29+`
- `Make v. 4+`
- `Docker BuildKit`

### Clone the project, set up environment and start the services:
```bash
git clone git@github.com:ceskelito/42_inception inception
cd inception

# Minimal environment config
cp srcs/env.example srcs/.env
sed -i "s/yourlogin/$USER/" srcs/.env

# Setting up secrets (db/admin passwords and tls certs)
mkdir -p secrets
openssl rand -base64 32 > secrets/wp_db_password
openssl rand -base64 32 > secrets/wp_admin_password
./make_certs.sh

# Start the project
make up
```

More detailed instructions can be found in `USER_DOC.md` and `DEV_DOC.md`

# Project Description

## Virtual Machine vs Docker

Virtual Machines provide virtualization of an entire machine. A virtual machine emulates the hardware components of a physical machine, such as the CPU, memory, network interface card, USB controllers, and sound cards. You can run a guest operating system and multiple applications in the virtual environment.

This leads to a large expenditure of resources, both computational and memory and storage related.

Virtual machines are majorly used as virtual servers.

On the other side, Docker Containers doesn't provide hardware virtualization: they only virtualize the operating system, and uses the underlying host operating system kernel resources directly. In this way the resource consumption is reduced to the minimum, since the container emulates only the necessary OS components.

Anyway Docker Containers also have their own file system, dependency structure, processes, and network capabilities, etc. all isolated from the host system.
The Docker application has everything it requires inside the container and can run anywhere.

Docker container technology is widely used to run application or services inside a prehexistent server.

## Secrets vs Environment Variables

Environment variables and secrets are both used to store sensitive information in a secure manner. However, they have key differences regarding security and privacy, which makes the two mechanisms suitable for different roles in the construction of an application's architecture.

#### Environment variables
*compose file example*
```yaml
services:
  myapp:
    image: myapp:latest
    environment:
      DB_NAME: my_db
      DB_USER: my_db_user
      DB_HOST: ${DB_HOST} # Interpolated from .env file
secrets:
  my_secret:
    file: ./my_secret.txt
```

**Environment variables** are variables that are part of the environment in which a process runs (the container in this case), so they are typically visible and can be easily accessed to anyone who has access to the system where the application is running, making them not suitable for storing sensitive information.
Environment variables are instead typically used to store configuration settings that are not considered highly sensitive, such as API keys or database connection strings.

#### Docker secrets
*compose file example*
```yaml
services:
  myapp:
    image: myapp:latest
    secrets:
      - my_secret # This will be mounted in /run/secrets/my_secret
secrets:
  my_secret:
    file: ./my_secret.txt
```
On the other hand, **secrets** are sensitive pieces of information that should not be exposed in configuration files or passed as arguments, such as passwords or encryption keys. They are usually managed separately from the code and require additional security measures to protect them.

#### Docker context
In the docker context, ***secrets** are mounted as files* that only specific services can access, while ***environment variables** can be visible to all processes in a container and may end up in logs*. This reduces the risk of accidental exposure of sensitive information.

## Docker Network vs Host Network


> Container networking refers to the ability for containers to connect to and communicate with each other, and with non-Docker network services.  
> — [Docker Networking overview](https://docs.docker.com/engine/network/)

A container has no information about what kind of network it's attached to, or whether its network peers are also Docker containers. A container only sees a network interface with an IP address, a gateway, a routing table, DNS services, and other networking details.

However, running a container, we can decide how to set the networking model using the `driver` attribute in the `network` section of our cmopose file.

### Docker network

Docker Network is a built-in networking feature in Docker that allows containers to communicate with each other and with external networks. When you create a Docker Network, Docker automatically creates a virtual network that is isolated from the host network. This isolation provides security and prevents containers from interfering with each other.

The most common network mode for Docker Networking is the `bridge` mode.  
In terms of Docker, a bridge network uses a software bridge which lets containers connected to the same bridge network communicate, while providing isolation from containers that aren't connected to that bridge network.  
Bridge networks are commonly used when your application runs in a container that needs to communicate with other containers on the same host.

### Host network 
If you use the `host` network mode for a container, that container's network stack isn't isolated from the Docker host (the container shares the host's networking namespace), and the container doesn't get its own IP-address allocated. For instance, if you run a container which binds to port 80 and you use host networking, the container's application is available on port 80 on the host's IP address.

This can provide better performance in some cases, but can also introduce security risks, as containers have direct access to the host network interface. This can potentially expose the host machine to security vulnerabilities if proper precautions are not taken.

## Docker Volumes vs Bind Mounts

Docker volumes and bind mounts are two ways to persist and share data between containers and the host system. Both store data outside the container's writable layer, but they differ in where the data is managed and how it is accessed.

### Docker volumes
Docker Volumes are managed by Docker, making them more portable, easier to back up, and suitable for sharing data between multiple containers.

Docker Volumes are therefore the recommended way to store and persist data generated by containers, like aplication data and databases. Beacause they're managed from Docker itself they are easier to backup and manage.

### Bind mounts
On the other hand, a Bind Mount maps a specific file or directory from the host machine directly into a Docker container. Unlike volumes, bind mounts depend on the host's filesystem and require an absolute path.

Bind mounts are suitable for things l.ke local development or configuration sharing, since the changes made to files on the host are immediatly refelcted inside the container.

# Resources

## General
[Install wordpress with nginx on debian](https://linuxcapable.com/how-to-install-wordpress-with-nginx-on-debian-linux/#install-wordpress-with-nginx-on-debian)

[What is CGI](https://it.wikipedia.org/wiki/Common_Gateway_Interface)

[What is FastCGI](https://it.wikipedia.org/wiki/FastCGI)

[Docker - compose-file reference](https://docs.docker.com/reference/compose-file)

[Docker - Dockerfile reference](https://docs.docker.com/reference/dockerfile)

[Health Checks in Docker Compose: A Practical Guide](https://www.tvaidyan.com/2025/02/13/health-checks-in-docker-compose-a-practical-guide/)

[Bash - The Set Builtin](https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html)

[Bash Strict Mode: set -euo pipefail Explained](https://linuxize.com/post/bash-strict-mode)

## Nginx
[Docker Library Ningx Official Image](https://github.com/nginx/docker-nginx/tree/master/stable/debian) from which i took the scripts in [..]/nginx/tools/

[Nginx configuration for wordpress](https://developer.wordpress.org/advanced-administration/server/web-server/nginx/)

[TLS Configurator for nginx](https://configurator.tlsref.org/)

[What are .crt and .key Files](https://sslinsights.com/what-are-crt-and-key-files/)

[Creating a Self-Signed SSL Certificate (even without prompt)](https://linuxize.com/post/creating-a-self-signed-ssl-certificate/)

## Mariadb
[Docker Library MariaDB Official Image](https://github.com/MariaDB/mariadb-docker/tree/master/main)

[Guide to MariaDB's healtcheck](https://runebook.dev/en/docs/mariadb/using-healthcheck-sh-script/index)

## Wordpress
[Docker Library Wordpress Official Image](https://github.com/docker-library/wordpress/tree/master/latest/php8.2/fpm)

[Wordpress releases](https://wordpress.org/download/releases/)

[Reccomended php.ini settings (opcache)](https://www.php.net/manual/en/opcache.installation.php)

[List of required PHP extension](https://make.wordpress.org/hosting/handbook/server-environment/#php-extensions)

[PHP Extensions for WP - Required VS Reccomended](https://webaloha.co/php-extensions-for-wordpress/)

[List of PHP extensions for WP](https://wilbrown.com/required-php-extensions-for-wordpress-wpquickies/)

[Bash /dev/tcp script to wait a container](https://github.com/taiidani/docker-wait-for-it)

[Bash Network Programming: TCP Connections with /dev/tcp](https://www.commandinline.com/bash-network-programming-dev-tcp-connections/)

## Docs references
[Difference between docker and vm](https://aws.amazon.com/compare/the-difference-between-docker-vm/)

[Environment variables vs secrets](https://thisvsthat.io/environment-variables-vs-secrets)

[Docker Network Drivers](https://docs.docker.com/engine/network/drivers/)

[Docker Network vs Host Network](https://thisvsthat.io/docker-network-vs-host-network)

[Docker Volumes vs Bind Mounts](https://www.geeksforgeeks.org/devops/docker-volume-vs-bind-mount/)

## non-linkable resources
Of course, I also used ChatBots (specifically Claude and Mistral) during the study and code writing, mainly to quickly find study resources, explain script snippets found online, help me with some technical choices, and propose quick solutions to use as references for searching for targeted study material.

Other valuable non-linkable resources are my study colleagues at 42Roma school, with whom I discussed technical choices and asked for advice where I didn't know some things.

And obviously I also consulted some 42_inception repositories on github to have an idea of how to build up the things in the starting.
