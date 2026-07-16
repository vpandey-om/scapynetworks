# ScapyNetworks

ScapyNetworks is a browser-based workflow for single-cell RNA-seq analysis and gene regulatory network (GRN) inference. It packages Scanpy, CellOracle, Dash, Plotly, and Cytoscape in Docker so reviewers do not need to install the Python scientific stack.

## Reviewer capabilities

- Upload 10x matrix files and H5AD data.
- Run quality control, normalization, clustering, UMAP, and marker analysis.
- Perform GRN inference and inspect interactive networks.
- Export generated tables and figures.
- Test with the included `data_folder/` example.

## Test environment

Only Docker Engine and Docker Compose v2 are required.

| Resource | Basic launch | Practical analysis |
|---|---:|---:|
| CPU | 2 cores | 4+ cores |
| Memory | 4 GB | 16+ GB |
| Free disk | 4 GB | 10+ GB |
| Browser | Current Chrome, Firefox, or Edge | Same |

Large datasets and GRN inference can require considerably more memory and time. A GPU is not required.

## Quick start — one command

ScapyNetworks ships with an executable launcher. Reviewers only need to run:

```bash
cd scapynetworks
./run.sh
```

`run.sh` checks Docker, creates `.env` when needed, generates a private local session key, builds the image, starts the container, waits for readiness, and prints the browser URL.

Useful commands:

```bash
./run.sh status
./run.sh logs
./run.sh restart
./run.sh stop
./run.sh help
```

Open the URL printed by the script. The default is <http://localhost:8050/scapynetworks/>; if that port is occupied, configure another port such as 8051 in `.env`.

For the manual Docker procedure and reviewer workflow, see [RUN.md](RUN.md).

## Verify

```bash
./run.sh status
```

Expected results are a running/healthy container, `{"status":"ok"}`, and the application URL. For detailed output:

```bash
./run.sh logs
```

## Real reviewer test

1. Open **Single Cell Analysis**.
2. The included example is mounted read-only inside Docker at `/app/data/sc_test1`. For browser upload testing, select `data_folder/matrix.mtx.gz`, `features.tsv.gz`, and `barcodes.tsv.gz` together.
3. Configure suitable QC thresholds and run preprocessing, clustering, UMAP, and markers.
4. Open **Gene Regulatory Network** after the basic workflow succeeds.
5. Confirm results appear in `output/` and exports work.

Runtime depends on input size, parameters, CPU, and memory. GRN inference takes longer than basic preprocessing.

## Configuration

Copy `.env.example` to `.env`.

| Variable | Purpose | Default |
|---|---|---|
| `SCAPPYNETWORKS_PORT` | Host HTTP port | `8050` |
| `SCAPPYNETWORKS_IMAGE` | Image tag | `scappynetworks:latest` |
| `SECRET_KEY` | Flask signing secret | must be changed |
| `WEB_WORKERS` / `WEB_THREADS` | Gunicorn concurrency | `1` / `4` |
| `DATA_DIR` | Persistent inputs | `./data` |
| `OUTPUT_DIR` | Persistent results | `./output` |
| `UPLOAD_DIR` | Persistent uploads | `./uploaded_data` |
| `CELLORACLE_CACHE_DIR` | CellOracle cache | `./celloracle_cache` |

Keep one worker unless job and session state are moved to shared external services. If 8050 is occupied, set `SCAPPYNETWORKS_PORT=8051` and open <http://localhost:8051/scapynetworks/>.

## Common operations

```bash
docker compose stop
docker compose start
docker compose restart
docker compose logs -f scappynetworks
docker compose down
```

`docker compose down` preserves bind-mounted research data. Do not use `down -v` unless runtime/session data may be discarded.

## Troubleshooting

- **Port allocated:** change `SCAPPYNETWORKS_PORT`.
- **Permission denied:** set `APP_UID` and `APP_GID` to `id -u` and `id -g`, then rebuild.
- **HTTP 502 behind nginx:** confirm the container is healthy and nginx proxies `/scapynetworks/` to 8050.
- **Slow/terminated analysis:** increase Docker CPU and memory.
- **Slow first build:** compiled bioinformatics packages are being installed.

Useful commands:

```bash
docker compose ps
docker compose logs --tail=100 scappynetworks
ss -tlnp | grep 8050
du -sh data output uploaded_data celloracle_cache
```

## Publishing

For reviewer convenience and reproducibility, publish an immutable versioned image:

```bash
docker login
docker build -t DOCKERHUB_USER/scapynetworks:1.0.0 .
docker push DOCKERHUB_USER/scapynetworks:1.0.0
```

Never include private data, `.env`, uploads, or results in a published image.

## Layout

```text
app.py                  Dash/Flask entry point
scanpy_pipeline.py      single-cell pipeline
run_grn_analysis.py     GRN pipeline
assets/                 browser assets
data_folder/            reviewer example input
Dockerfile              Python 3.10 image
docker-compose.yml      local deployment
.env.example            configuration template
RUN.md                  reviewer runbook
check_qsblab.sh         read-only hosting diagnostics
qsblab.in.conf          future nginx reference
```

## License

Apache License 2.0. See `LICENSE`.
