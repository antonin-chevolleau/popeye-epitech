# Popeye

A small web poll application, containerized with Docker and orchestrated with Docker Compose: users vote on
one page and watch the results update live on another.

## Architecture

```
poll --(RPUSH votes)--> Redis --(BLPOP votes)--> worker --(UPSERT)--> PostgreSQL <--(SELECT)-- result
```

| Service  | Image                                    | Role                                               | Networks            | Published port   |
| -------- | ---------------------------------------- | -------------------------------------------------- | ------------------- | ---------------- |
| `poll`   | built from `poll/` (Python / Flask)      | Voting page, pushes votes to Redis                 | `queue`             | `127.0.0.1:8080` |
| `redis`  | `redis:8`                                | Queue holding votes until the worker consumes them | `queue`             | —                |
| `worker` | built from `worker/` (Java, multi-stage) | Moves votes from Redis to PostgreSQL               | `queue`, `database` | —                |
| `db`     | `postgres:18`                            | Persistent vote storage (`db-data` volume)         | `database`          | —                |
| `result` | built from `result/` (Node.js / Express) | Results page, updated live                         | `database`          | `127.0.0.1:8081` |

- Services are split across two networks: `poll` cannot reach PostgreSQL, and `result` cannot reach Redis. The
  worker is the only bridge between both.
- Only `poll` and `result` are published, and only on `127.0.0.1` (not reachable from the local network).
- All services run with `restart: unless-stopped`, `init: true`, and a healthcheck. Application services only
  start once Redis and PostgreSQL are healthy.
- `schema.sql` is applied automatically the first time PostgreSQL starts with an empty volume.
- Redis and PostgreSQL are both password-protected.

## Requirements

- Docker Engine with BuildKit (Docker Desktop, OrbStack, or Docker Engine 23+)
- Docker Compose v2 (`docker compose version`)
- `openssl`, to generate the passwords

## Quick start

All commands are run from the root of the repository.

### 1. Create the `.env` file

No password is stored in this repository. All settings, passwords included, are read from a `.env` file, which
is ignored by Git.

```sh
cp .env.example .env
```

Then generate the two passwords directly into the file, without displaying them:

```sh
sed -i.bak "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$(openssl rand -hex 32)/" .env
sed -i.bak "s/^REDIS_PASSWORD=.*/REDIS_PASSWORD=$(openssl rand -hex 32)/" .env
rm .env.bak
chmod 600 .env
```

| Variable            | Required | Example                          | Description       |
| ------------------- | -------- | -------------------------------- | ----------------- |
| `POSTGRES_DB`       | yes      | `votes`                          | Database name     |
| `POSTGRES_USER`     | yes      | `popeye`                         | Database user     |
| `POSTGRES_PASSWORD` | yes      | output of `openssl rand -hex 32` | Database password |
| `REDIS_PASSWORD`    | yes      | output of `openssl rand -hex 32` | Redis password    |

Every variable is mandatory: if one is missing **or empty**, Docker Compose refuses to start and names it.

To check the file structure without displaying the values:

```sh
sed 's/=.*/=***/' .env
```

### 2. Build and start

```sh
docker compose build --no-cache
docker compose up -d
```

Wait until all five services are `healthy` (about 20 seconds):

```sh
docker compose ps
```

### 3. Use the application

| Page                  | URL                   |
| --------------------- | --------------------- |
| Poll (vote)           | http://localhost:8080 |
| Result (live results) | http://localhost:8081 |

Vote on the Poll page: the result appears on the Result page without reloading. You can change your vote at
any time.

### Stop and reset

```sh
docker compose down       # stops and removes containers, keeps the votes
docker compose down -v    # also deletes the database volume (all votes are lost)
```

PostgreSQL only reads its password when the database is first initialized. **After changing
`POSTGRES_PASSWORD`, run `docker compose down -v`** before starting again.

## How passwords are passed

| Service                    | Mechanism                                                                                                                                                                          |
| -------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `db`                       | `POSTGRES_PASSWORD`, read by the official image when the database is initialized                                                                                                   |
| `redis`                    | The service command passes `$REDIS_PASSWORD` to `redis-server --requirepass`. The variable is expanded inside the container, so the value does not appear in the container command |
| `poll`, `worker`, `result` | `REDIS_PASSWORD` and/or `POSTGRES_PASSWORD`, read from their environment                                                                                                           |

Each service only receives the passwords it needs.

> **Known limitation**: passwords provided as environment variables are visible to anyone who can run
> `docker inspect` or `docker compose config` on the host. Use `docker compose config --quiet` to validate the
> configuration without printing the values.

## Environment variables

These are the variables read by each application. `compose.yaml` sets all of them.

### poll

| Env var          | Required | Default        | Set by `compose.yaml` |
| ---------------- | -------- | -------------- | --------------------- |
| `REDIS_HOST`     | yes      | -              | `redis`               |
| `REDIS_PASSWORD` | no       | none (no auth) | from `.env`           |
| `OPTION_A`       | no       | `Ansible`      | -                     |
| `OPTION_B`       | no       | `Chef`         | -                     |
| `OPTION_C`       | no       | `Puppet`       | -                     |
| `OPTION_D`       | no       | `SaltStack`    | -                     |

### worker

| Env var             | Required | Default        | Set by `compose.yaml` |
| ------------------- | -------- | -------------- | --------------------- |
| `REDIS_HOST`        | yes      | -              | `redis`               |
| `REDIS_PASSWORD`    | no       | none (no auth) | from `.env`           |
| `POSTGRES_HOST`     | yes      | -              | `db`                  |
| `POSTGRES_PORT`     | yes      | -              | `5432`                |
| `POSTGRES_DB`       | yes      | -              | from `.env`           |
| `POSTGRES_USER`     | yes      | -              | from `.env`           |
| `POSTGRES_PASSWORD` | yes      | -              | from `.env`           |

### result

| Env var             | Required | Default | Set by `compose.yaml` |
| ------------------- | -------- | ------- | --------------------- |
| `POSTGRES_HOST`     | yes      | -       | `db`                  |
| `POSTGRES_PORT`     | yes      | -       | `5432`                |
| `POSTGRES_DB`       | yes      | -       | from `.env`           |
| `POSTGRES_USER`     | yes      | -       | from `.env`           |
| `POSTGRES_PASSWORD` | yes      | -       | from `.env`           |

## Troubleshooting

| Symptom                                                                                                               | Cause                                                                                   | Fix                                                                                                                         |
| --------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- |
| `required variable ... is missing a value`                                                                            | `.env` is missing, incomplete, or a value is empty                                      | Step 1                                                                                                                      |
| `password authentication failed` in the worker or result logs                                                         | `POSTGRES_PASSWORD` changed after the database was created                              | `docker compose down -v`, then `docker compose up -d`                                                                       |
| `Bind for 127.0.0.1:8080 failed: port is already allocated` (or `8081`)                                               | Another container or program uses the port                                              | `docker ps --filter "publish=8080"` to find it, stop it (or change the host port in `compose.yaml`), then see the next line |
| After a port conflict, `poll`/`result` are `unhealthy`, have no published port, and logs show `getaddrinfo EAI_AGAIN` | The failed start left the containers without network; a plain `up -d` reuses them as-is | `docker compose up -d --force-recreate poll result`                                                                         |
| A service stays `(health: starting)` or `(unhealthy)`                                                                 | A dependency is not reachable                                                           | `docker compose logs <service>`                                                                                             |
