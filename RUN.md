# Run ScapyNetworks locally

## One-command start

```bash
cd /home/qsbrp2022/dployments/scapynetworks
./run.sh
```

The script checks Docker, creates `.env` if needed, generates the private local session key, builds the image, starts the container, waits for health, and prints the browser URL.

Useful commands:

```bash
./run.sh status
./run.sh logs
./run.sh restart
./run.sh stop
./run.sh help
```

You only need the manual procedure below if you want to understand or control each Docker step.

## Manual procedure

This is the shortest reproducible reviewer procedure.

## 1. Confirm Docker

```bash
docker --version
docker compose version
```

Both commands must succeed. Local Python, Conda, SciPy, Scanpy, and CellOracle are not required.

## 2. Configure

```bash
cd /home/qsbrp2022/dployments/scapynetworks
cp -n .env.example .env
SECRET=$(openssl rand -hex 32)
sed -i "s/replace-with-a-long-random-value/$SECRET/" .env
unset SECRET
```

Do not overwrite an existing `.env`. Ensure `SECRET_KEY` is not the example value.

## 3. Build and start

```bash
docker compose config --quiet
docker compose build
docker compose up -d
```

The first build can take several minutes because it compiles scientific dependencies.

## 4. Check readiness

```bash
docker compose ps
curl --fail http://127.0.0.1:8050/healthz
curl --fail --output /dev/null --write-out 'ScapyNetworks HTTP %{http_code}\n' \
  http://127.0.0.1:8050/scapynetworks/
```

Expected output:

```text
{"status":"ok"}
ScapyNetworks HTTP 200
```

Open <http://localhost:8050/scapynetworks/>.

If 8050 is occupied:

```bash
SCAPPYNETWORKS_PORT=8051 docker compose up -d --force-recreate
```

Then open <http://localhost:8051/scapynetworks/>.

## 5. Real reviewer test

The included example is mounted automatically at `/app/data/sc_test1`. Upload these together if using the browser uploader:

```text
data_folder/matrix.mtx.gz
data_folder/features.tsv.gz
data_folder/barcodes.tsv.gz
```

Run the single-cell workflow first. Test the more intensive GRN inference after preprocessing succeeds.

```bash
docker compose logs -f scappynetworks
```

`Ctrl+C` stops following logs, not the application.

## 6. Stop

```bash
docker compose down
```

Inputs and results remain in `data/`, `uploaded_data/`, `output/`, and `celloracle_cache/`.

## Quick diagnostic

```bash
docker compose ps
docker inspect --format '{{json .State.Health}}' scappynetworks
curl -I --max-time 5 http://127.0.0.1:8050/scapynetworks/
docker compose logs --tail=100 scappynetworks
```
