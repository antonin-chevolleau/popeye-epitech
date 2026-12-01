#!/bin/sh
# Pour chaque variable XXX_FILE, lit le fichier indiqué et exporte son contenu dans XXX.
# Exemple : POSTGRES_PASSWORD_FILE=/run/secrets/postgres_password
#        → POSTGRES_PASSWORD=<contenu du fichier>
set -eu

for file_var in $(env | sed -n 's/^\([A-Z_][A-Z0-9_]*_FILE\)=.*/\1/p'); do
    var="${file_var%_FILE}"
    eval "path=\${$file_var}"

    if [ ! -r "$path" ]; then
        echo "ERREUR : $file_var pointe vers '$path' : fichier absent ou illisible" >&2
        exit 1
    fi

    value="$(cat "$path")"
    if [ -z "$value" ]; then
        echo "ERREUR : le secret '$path' ($file_var) est vide" >&2
        exit 1
    fi

    export "$var=$value"
    unset "$file_var"
done

exec "$@"