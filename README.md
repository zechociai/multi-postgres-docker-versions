# Multiple Postgres-Docker versions

1. Copy and paste the **aliases** file content into your **.bashrc**, you can change **$DOCKER_POSTGRES_VERSION** if needed;
2. Reload your shell context;

## Configuration

Defaults live in **dpg.conf.template** (versioned). The first time you run any `dpg_*` command it is copied to **dpg.conf**, which is git-ignored: edit that one to customize each machine. Variables missing from an older **dpg.conf** fall back to the template. Variables already exported in your shell win over both:

```sh
DPG_DATA_MODE=volume dpg_start
```

| Variable | Default | Description |
|---|---|---|
| `DPG_DATA_MODE` | `bind` | `bind`: folder on the host, `$DPG_DATA_DIR/postgres-<version>-<port>`. `volume`: Docker named volume inside the VM (recommended on macOS with Colima, set it in `dpg.conf`) |
| `DPG_DATA_DIR` | `~/docker/postgres/data` | Parent folder used when `DPG_DATA_MODE=bind` |
| `DPG_DUMPS_DIR` | `~/docker/postgres/dumps` | Dumps folder, mounted at the same path inside the container |
| `DPG_BIND_ADDRESS` | `127.0.0.1` | Host address the port is published on. The container trusts every connection (no password), so by default only this machine can connect. Set `0.0.0.0` to expose it to the network |
| `DPG_RESTART_POLICY` | `unless-stopped` | Docker restart policy (`no`, `on-failure`, `always`, `unless-stopped`). With `unless-stopped` the container comes back after a Colima/Mac restart; `dpg_stop` removes it, so it stays gone |
| `DPG_PGVECTOR` | `false` | Build the image with the pgvector extension (same as `dpg_build <version> --pgvector`) |
| `DPG_POSTGIS` | `false` | Build the image with PostGIS (same as `dpg_build <version> --postgis`) |

On Linux/WSL2 keep the project (and `DPG_DATA_DIR`) inside the Linux filesystem, e.g. `~/docker/postgres`, not under `/mnt/c`. The folder used to be named `postgres-<version>` (no port): rename it to `postgres-<version>-<port>` to keep existing data.

Switching `DPG_DATA_MODE` does **not** migrate data: the new location starts empty. Use `pg_dump`/`pg_restore` to move databases between modes.

The `commands/` scripts (psql, pg_dump, ...) do not create **dpg.conf**; they only use the running container.

## dpg_build

The command dpg_build will build a new docker image based on postgres official dockerhub image with **"$version-alpine"** tag:

```sh
dpg_build $version
```
Will build the image **postgres-docker-17**;

```sh
dpg_build 17 
```

Add **--pgvector** to build a custom image with the [pgvector](https://github.com/pgvector/pgvector) extension (off by default; needed e.g. by sousmile-ai):

```sh
dpg_build 17 --pgvector
# or, for dpg_set_version (which runs dpg_build for you)
DPG_PGVECTOR=true dpg_set_version 17 5432
```

To always build with pgvector on a machine, set `DPG_PGVECTOR=true` in **dpg.conf**.

The pgvector version is pinned in the Dockerfile (**PGVECTOR_VERSION**) and can be overridden with `--build-arg`. Note that the image tag is the same with or without the flag, so a plain `dpg_build 17` replaces a pgvector image by one without it.

Add **--postgis** to build with [PostGIS](https://postgis.net) (off by default; needed e.g. by platform-api, whose dumps have `geometry` columns but no `CREATE EXTENSION`). It is compiled against the image's Postgres, without raster/GDAL support (`postgis_raster` is not available), and adds ~30s to the build and ~100MB to the image:

```sh
dpg_build 18 --postgis
# both extensions
dpg_build 18 --pgvector --postgis
```

To always build with PostGIS on a machine, set `DPG_POSTGIS=true` in **dpg.conf**. The version is pinned in the Dockerfile (**POSTGIS_VERSION**). As with pgvector, the image tag does not change, so a plain `dpg_build 18` replaces a PostGIS image by one without it.

Having it in the image does not enable it: create the extension in each database **before** restoring a dump that uses it:

```sh
createdb mydb
psql -d mydb -c 'CREATE EXTENSION IF NOT EXISTS postgis'
pg_restore -d mydb /path/to/dumps/mydb.dump
```

An existing container keeps its old image: after rebuilding, `dpg_stop` + `dpg_start` (data is kept) to use the new one.

## dpg_start

The command dpg_start starts a new docker container based on the ENV variables **$DOCKER_POSTGRES_VERSION** and **$DOCKER_POSTGRES_PORT**:

```sh
  dpg_start
```

If the container already exists, dpg_start does not create a new one: it does nothing when it is running and runs `docker start` when it is stopped (extra `-e` options are then ignored; `dpg_stop` first to apply them).

Postgres always listens on 5432 inside the container; **$DOCKER_POSTGRES_PORT** is the port published on the host. Containers created before this change listened on **$DOCKER_POSTGRES_PORT** inside too: recreate them (`dpg_stop` + `dpg_start`, data is kept) so the `psql`/`pg_dump` wrappers work on ports other than 5432.

For Postgres 18+, the data volume/folder is mounted at `/var/lib/postgresql` (the official images moved PGDATA to `/var/lib/postgresql/<major>/docker`).

Will run the container **postgres-docker-17-5432**:

```sh
DOCKER_POSTGRES_VERSION=17
DOCKER_POSTGRES_PORT=5432
dpg_start 
# adding env variable
dpg_start -e ENV_VARIABLE="1234" 
```

## dpg_stop

The command dpg_stop stops a docker container based on the parameters **$version** and **$port**:

```sh
dpg_stop $version $port
```
Will stop the container **postgres-docker-17-5432**:

```sh
dpg_stop 17 5432 

```

## dpg_stop_all

The command dpg_stop_all will stop all docker **postgres-docker-** containers:

```sh
dpg_stop_all
```

## dpg_set_version

The command dpg_set_version sets the ENV variables **$DOCKER_POSTGRES_VERSION** and **$DOCKER_POSTGRES_PORT** for the current context, then runs **dpg_build** and **dpg_start** based on the parameters **$version** and **$port**:

```sh
dpg_set_version $version $port
# adding env variable
dpg_set_version $version $port -e ENV_VARIABLE="1234" 
```
Will build the image **postgres-docker-17** and run the container **postgres-docker-17-5432**:

```sh
dpg_set_version 17 5432 

```

## dpg_versions

The command dpg_versions shows all postgres-docker-* images:

```sh
dpg_versions
```

## dpg_running

The command dpg_running shows all postgres-docker-* containers:

```sh
dpg_running
```
# createdb, createuser, pg_dump, pg_restore, psql and etc

These commands will work based on the ENV variables **$DOCKER_POSTGRES_VERSION** and **$DOCKER_POSTGRES_PORT**.

`PGPASSWORD` and `PGSSLMODE`, when set in your shell, are forwarded to the command inside the container (docker reads the value from the calling process, so the password is not exposed in the command line). Useful to dump a remote database without recreating the container:

```sh
PGPASSWORD="..." PGSSLMODE=require pg_dump -h remote-host -U user -d database -Fc -f /path/to/dumps/db.dump
```
