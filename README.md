*This project has been created as part of the 42 curriculum by rceschel*

# Description

Wordpress con MariaDB e nginx, riproducibile e containerizzato.

Questo progetto esplora il mondo di Docker impostando un webserver nginx che ospita Wordpress, i quali dati vengono salvati su MariaDB.

Ogni servizio possiede una immagine distinta e gira in un container separato, comunicando con gli altri tramite una rete Docker. Il deploy è coordinato tramite Docker Compose.

Per la costruzione delle immagini si parte sempre da debian bookworm, e si installano solo le dipendenze necessarie.

L'obiettivo didattico del progetto è imparare a creare immagini docker da zero, e coordinarne il deploy tramite Docker Compose, impostando inoltre la persistenza dei dati dove necessario.

L'obiettivo pratico del progetto è impostare in ambiente docker un server web funzionante che ospita Wordpress, creando un ambiente riproducibile e isolato dal sistema host, che non dipenda da immagini esterne (oltre debian)

altre cose che si imparano (da redigere):
- Gestion variabili ambientali e secrets
- Configurazione nginx e mariadb e wordpress
- Scripting in bash avanzato (strict-mode), anche dentro Dockerfile
    - Come scrivere un buon Dockerfile
    - Come impostare un Compose File
    - Come scrivere un entrypoint a prova di errore

# Instruction

## Dipendenze:
- `Docker v. 29+`
- `Make v. 4+`

## Per installare il progetto:
```bash
git clone git@github.com:ceskelito/42_inception
```

## Persistenza dei dati
I database relativi a wordpress e i file di configurazione dei siti di wordpress sono dati persistenti, resi tali dal sistema di Named Volumes di docker.

Questi dati possono essere acceduti dal sistema host, e risiedono nel path indicato dalla variabile ambientale `INC_DATA`, di default impostata come $HOME/data/

Tutto il resto dei dati, come normale negli ambienti effimeri prodotti dai container docker, sono volatili e pertanto vengono persi ad ogni interruzione dei servizi.

## Preparazione dell'ambiente

### Variabili d'ambiente

È presente il file srcs/env.example da copiare come srcs/.env per impostare valori personalizzati alle variabili di ambiente.

### Secrets

Le informazioni più sensibili del progetto, come password dei database o certificati tls, non vengono salvate nelle variabili ambientali, ma sfruttano la dinamica dei docker secrets.

Per impostare ognuno di questi valori bisogna creare un apposito file nella cartella secrets.

Lascio una spiegazione qua sotto, ma è possibile anche copiare la cartella secrets.example/ come secrets/, e modificare il contenuto dei file.

#### Password database di wordpress

Creare il file `wp_db_password` e inserire al suo interno una password forte.
esempio:
```bash
openssl rand -base64 32 > secrets/wp_db_password
```

#### Certificati server web nginx

Il `makefile` genererà automaticamente il certificato TLS autofirmato e lo inserirà nella giusta directory.

Se si desidera utilizzare un certificato preesistente, inserire il file .crt e .key nella cartella secrets/ alla root del progetto rispettivamente come secrets/tls_crt e secrets/tls_key.

## Usare il Makefile per avviare e interrompere il progetto:

avvia il progetto:
`make up`

interrompi il servizio:
`make down`

interrompi il servizio ed elimina i dati:
`make fclean`

Lista completa dei comandi del makefile

```bash
all        Same as up (default target)
up         Build and start containers, after creating data dirs and certs
down       Stop and remove containers
start      Start existing containers
stop       Stop running containers
logs       Follow container logs
ps         Show container status
restart    Restart all containers
clean      Same as down
fclean     Stop and remove containers, volumes and images
re         fclean + all (full rebuild)
data_dirs  Create host directories for persistent data
certs      Generate TLS certificates
help       Show this help message
```


# Project Description

## Principali scelte di design

NOTA
sono solo appunti per ora

### Come ho costruito l'immagine wordpress (?)
(configurazione php, scelta di installare wp nell'immagine...)

### La configurazione di nginx (?)

### Dipendenza dei servizi (?)

## Docker, perchè non è una VM

## Secrets o variabili ambientali?

## Cos'è una Docker Network

## Docker Volumes vs Bind Volumes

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

## non-linkable resources
Of course, I also used ChatBots (specifically Claude and Mistral) during the study and code writing, mainly to quickly find study resources, explain script snippets found online, help me with some technical choices, and propose quick solutions to use as references for searching for targeted study material.

Other valuable non-linkable resources are my study colleagues at 42Roma school, with whom I discussed technical choices and asked for advice where I didn't know some things.

And obviously I also consulted some 42_inception repositories on github to have an idea of how to build up the things in the starting.
