# ScapyNetworks

**ScapyNetworks** is an interactive web application for single-cell RNA-seq analysis and gene regulatory network (GRN) inference. It combines Scanpy, CellOracle, Dash, Plotly, and Cytoscape in a reproducible container suitable for manuscript review and research use.

## Try ScapyNetworks

### Option 1 — prebuilt image (recommended)

Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) or Docker Engine, then run:

```bash
docker run -d --name scapynetworks -p 8050:8050 -e SECRET_KEY=local-review-only obilab/scapynetworks:1.0.0
```

Open <http://localhost:8050/scapynetworks/>.

No local Python, Conda, Scanpy, SciPy, or CellOracle installation is required. The fixed key above is intended only for temporary local review.

Check or stop the application:

```bash
docker logs --tail=50 scapynetworks
docker rm -f scapynetworks
```

On an ARM-based computer, add `--platform linux/amd64` if the release does not yet include an ARM64 image.

### Option 2 — run from source

```bash
git clone https://github.com/vpandey-om/scapynetworks.git
cd scapynetworks
./run.sh
```

The launcher checks Docker, creates the local environment, builds the image, starts the application, waits for readiness, and prints the browser URL.

```bash
./run.sh status
./run.sh logs
./run.sh stop
```

See [RUN.md](RUN.md) for the manual procedure and additional diagnostics.

## Reviewer test

The source repository includes a 10x-style example in `data_folder/`:

```text
matrix.mtx.gz
features.tsv.gz
barcodes.tsv.gz
```

When started with `run.sh`, this directory is mounted read-only inside the container at `/app/data/sc_test1`.

Suggested review:

1. Open **Single Cell Analysis** and load the example files.
2. Run quality control, preprocessing, clustering, UMAP, and marker analysis.
3. Open **Gene Regulatory Network** and evaluate GRN inference and visualization.
4. Confirm that tables and figures can be exported.

GRN inference is more computationally intensive than basic preprocessing.

## Verify

For the prebuilt image:

```bash
curl --fail http://127.0.0.1:8050/healthz
```

Expected response:

```json
{"status":"ok"}
```

For a source deployment:

```bash
./run.sh status
```

## System requirements

| Resource | Minimum launch | Recommended analysis |
|---|---:|---:|
| CPU | 2 cores | 4+ cores |
| Memory | 4 GB | 16+ GB |
| Free disk | 4 GB | 10+ GB |
| GPU | Not required | Not required |

Actual requirements depend on dataset size and selected analyses.

## Reproducibility

- Runtime dependencies are pinned in [requirements.txt](requirements.txt).
- The application runs in a Python 3.10 container.
- Docker Hub version tags identify reviewable releases; use `obilab/scapynetworks:1.0.0` rather than `latest` for reproducible work.
- Input data, uploads, outputs, and caches are excluded from published images.
- The application exposes a container health check at `/healthz`.

## Troubleshooting

- **Port 8050 is occupied:** use `-p 8051:8050` and open <http://localhost:8051/scapynetworks/>.
- **Container does not start:** run `docker logs scapynetworks`.
- **Analysis is slow or terminated:** increase Docker's CPU and memory allocation.
- **Apple Silicon platform warning:** add `--platform linux/amd64`.
- **Source permission error:** set `APP_UID` and `APP_GID` in `.env` to the output of `id -u` and `id -g`, then rebuild.

## Citation

If ScapyNetworks supports your research, please cite the associated manuscript. The final citation and DOI will be added upon publication.

## License

Released under the [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0).
