## Categorization of environment variables
NOTE: list all the variables for-category
NOTE: say how are managed in case of missing value
### Mandatory, with no sane defaults
All those variables wich have no sane defaults but are mandatory to build and run the project.
This category includes INCEPTION_USER, INCEPTION_DATA_HOME for example.
Those variables haves no fallbacks in the compose file, and must be declared in the env file.
### Internal build constants
ITALIANO: Questo genere di costanti non possono essere trattate come variabili nell'env-file perché devono essere scritte in chiaro nel compose, 
This category is intended for those variables which have effect on the build and do not depends on the host environment.
All those variables are set up directly in the compose file with defaults, and have no place in the env file.
To modify their value, refer to the docker-compose.yml.
### Configurable parameters
Those variables can be set in the env file, but is not relevant, since they can have sane fallbacks in the compose file.
