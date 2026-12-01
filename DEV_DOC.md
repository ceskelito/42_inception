This document describes how a developer can:
    - Set up the environment from scratch (prerequisites, configuration files, secrets).
    - Build and launch the project using the Makefile and Docker Compose.
    - Use relevant commands to manage the containers and volumes.
    - Identify where the project data is stored and how it persists.

# Set up the environment from scratch
## Prerequisites
## Configuration file
## Secrets

# Build and launch the project
## Using Makefile
## Using Docker Compose

# Relevant commands to manage containers and volumes
// Note: i could use the makefile commands when possible
## Manage containers
## Manage volumes

# Persisent project data
## Identify where is stored
## How the data persist


///////////////////


## Data persistence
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