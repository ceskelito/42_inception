This file will explain, in clear and simpl terms, how an end user or administrator can:
    - Understand what services are provided by the stack.
    - Start and stop the project.
    - Access the website and the administration panel.
    - Locate and manage credentials.
    - Check that the services are running correctly.
    
# Understand what services are provided by the stack
//NOTE: Understand ALL the services that the stack can provide, not only those there are running

# Start and stop the project
//NOTE: make up, make down, make clean, make fclean...

## Starting project with makefile

avvia il progetto:
`make up`

interrompi il servizio:
`make down`

interrompi il servizio ed elimina i dati:
`make fclean`

Lista completa dei comandi del makefile

```bash
all        Same as up (default target)
up         Build and start containers after checks
down       Stop and remove containers
start      Start existing containers
stop       Stop running containers
logs       Follow container logs
ps         Show container status
restart    Restart all containers
clean      Same as down
fclean     Stop and remove containers, volumes and images
re         fclean + all (full rebuild)
certs      Generate TLS certificates (idempotent)
help       Show this help message
```


# Access the website and the administration panel
//NOTE: Explain how and why set /etc/hosts to your domain

# Locate and manage credentials
## Manage credentials before starting the project
## Locate credentials inside running containers

# Check that the services are running correctly
//NOTE: make logs, make ps
