# ---------- Étape 1 : compilation ----------
FROM maven:3.9-eclipse-temurin-25 AS build

WORKDIR /build

# Dépendances d'abord : couche en cache tant que pom.xml ne change pas
COPY pom.xml .
RUN mvn -B dependency:go-offline

# Code source ensuite, puis compilation du jar
COPY src ./src
RUN mvn -B package

# ---------- Étape 2 : exécution ----------
FROM eclipse-temurin:25-jre

# Utilisateur système sans privilèges, sans dossier personnel ni shell
RUN useradd --system --no-create-home --shell /usr/sbin/nologin worker

COPY --chmod=755 secrets-entrypoint.sh /usr/local/bin/secrets-entrypoint.sh

WORKDIR /app

# On ne récupère QUE le jar de l'étape de compilation
COPY --from=build /build/target/worker-jar-with-dependencies.jar ./worker.jar

USER worker

EXPOSE 80
ENTRYPOINT ["/usr/local/bin/secrets-entrypoint.sh"] 
CMD ["java", "-jar", "worker.jar"]