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
- `Docker BuildKit`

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
Una macchina virtuale emula l'intero sistema operativo, oltre che tutti i componenti fisici della macchina emulata. Questo porta a un grande dispendio di risorse, sia computazionali, che di memoria e archiviazione.

Al contrario un container, come quelli prodotti e gestiti da Docker, non emulano l'hardware ma si appoggiano a quello della macchina host, e quindi ne condividono anche il kernel.

In questa maniera il consumo di risorse è ridotto al minimo, perchè il container virtualizza solo le componenti OS necessarie al suo funzionamento, non ostante si riesca comunque a ottenere un isolamento dal filesystem ospitante.

La natura dei container, però, è effimera.

Allora devo rifare tutto d'accapo ogni volta? No! Parti da una immagine!

Una *immagine* consiste in una rappresentazione *immutabile* dello stato iniziale di un *container* che parta da quella immagine, un po' come un programma compilato.
Quindi nell'immagine saranno presenti tutti i pacchetti e le istruzioni necessari(e) al corretto funzionamento del container da avviare.

Le modifiche che effettuiamo all'interno del container, invece, vivono solo durante l'esecuzione del container stesso. Per questo i container sono definiti *effimeri*.

Per garantire la persistenza dei dati Docker dispone del meccanismo dei Named Volumes e dei Bind Volumes, che esporrò in seguito.

## Secrets o variabili ambientali?
All'avvio di uno o più container Docker si potrebbe desiderare di passare dati dall'esterno, per sovrascrivere i valori di default.

I due principali modi per farlo sono: **Variabili Ambientali** e **Docker Secrets**

Le variabili d'ambiente sono idonee per la maggior parte delle situazioni, si passano come singole variabili o come file contenente più variabili all'avvio del container da cli o nel compose file.

Diventano a tutti gli effetti variabili ambientali all'interno della shell del container, e di conseguenza possono esserne letti i valori dal suo ambiente, questo può essere problematico nel caso di valori sensibili come password di database o dati personali.

```bash
docker compose run -e DEBUG=1 web python console.py
```

oppure

```bash
docker compose run --env-file .env web python console.py
```

Per ovviare a queste limitazioni Docker dispone del meccanismo dei *secrets*.

Invece di passare il valore come variabile ambientale, docker monta un file testuale in Read Only percorso /run/secrets/, il quale contiene il dato da passare.

Usando un compose file esiste la sezione `secrets`:

```yaml
services:
  myapp:
    image: myapp:latest
    secrets:
      - my_secret
secrets:
  my_secret:
    file: ./my_secret.txt
```

Se invece si vuole lanciare il container da CLI, basterà fare un bind mount:

```bash
docker run -v ./my_secret.txt:/run/secrets/my_secret:ro myapp
```

## Cos'è una Docker Network
Una Docker Network è una rete virtuale, locale al sistema host, gestita da Docker, usata per mettere in comunicazione due o più container Docker tramite i protocolli tcp/ip.

## Docker Volumes vs Bind Mounts

I Named Volumes (o Docker Volumes) sono volumi di dati gestiti da Docker, che ne salva un DB interno, montati nel sistema host sotto i permessi dell'utente Docker.

Invece i Bind Mounts seguono il percorso inverso: nascono come cartelle o volumi sul sistema host, che all'avvio del container vengono montati come volumi al suo interno, sovrascrivendo eventuali file preesistenti.

Entrambi i metodi vengono utilizzati per garantire la persistenza dei dati, e permettere la modifica di file e cartelle presenti nel container direttamente dal sistema host.

Le differenze risiedono nel modo in cui nascono e vengono gestiti i dati, e spesso è preferibile usare i Docker Volumes, perché possono essere gestiti naturalmente tramite la cli di docker per ispezionarli, listarli, fare backup e tanto altro, giàcché Docker ne conserva un database. Invece docker non è a conoscenza dei bind mounts, quindi sono meno gestibili.

// Nota: approfondisci pro e contro , magari fai una tabella - guarda [questo](https://www.geeksforgeeks.org/devops/docker-volume-vs-bind-mount/)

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

## non-linkable resources
Of course, I also used ChatBots (specifically Claude and Mistral) during the study and code writing, mainly to quickly find study resources, explain script snippets found online, help me with some technical choices, and propose quick solutions to use as references for searching for targeted study material.

Other valuable non-linkable resources are my study colleagues at 42Roma school, with whom I discussed technical choices and asked for advice where I didn't know some things.

And obviously I also consulted some 42_inception repositories on github to have an idea of how to build up the things in the starting.
