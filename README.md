# dataflow

Large-scale data processing on Kubernetes using Spark and Volcano.

## Step 1: Local kind cluster

A single local [kind](https://kind.sigs.k8s.io/) cluster named `dataflow`. The name is set by `CLUSTER` in `Makefile`. Its nodes are defined in `infra/kind-config.yaml` (see [Changing the node count](#changing-the-node-count)).

### Prerequisites

- Docker Desktop
- [kind](https://kind.sigs.k8s.io/) at the exact version set by `KIND_VERSION` in `Makefile`
- [kubectl](https://kubernetes.io/docs/tasks/tools/)

### Quickstart

```sh
# Create the cluster, check that all nodes are Ready and CoreDNS is Available, then delete it
make test
```

### Keep the cluster running

```sh
# 1. Create the cluster (writes ./dataflow.kubeconfig)
make up

# 2. Check that all nodes are Ready and CoreDNS is Available
make check

# 3. Point kubectl at the cluster
export KUBECONFIG=$PWD/dataflow.kubeconfig
kubectl get nodes

# 4. Tear down
make down
```

### Notes

- `make test` fails and changes nothing if a cluster named `dataflow` already exists (not when run with `-i`, see below). Run `make down` first. `make check` only works for an existing cluster if `make up` created it from this directory, because it reads `./dataflow.kubeconfig`.
- `make test` deletes the cluster when a check fails or the run is interrupted during the checks.
- `make -i` (`--ignore-errors`) is not supported with `make test`. A failed `up` would be ignored, and `test` would then delete a cluster that already existed.
- If you interrupt `make test` during cluster creation or deletion, run `make down`.

### Changing the node count

The node count is set in two places that must change together: `NODES` in `Makefile` and the node entries in `infra/kind-config.yaml`. `make check` (and so `make test`) fails if the cluster's node count does not match `NODES`.

### Continuous integration

`.github/workflows/ci.yaml` runs `make test` on every pull request and on every push to `main`. The `make test` check must pass before a pull request can be merged into `main`.

### Layout

```text
.github/workflows/ci.yaml # runs make test on pull requests and pushes to main
infra/kind-config.yaml    # kind cluster config (node count and node image)
Makefile                  # up, check, test, down
```

### Bumping versions

The Renovate configuration in `renovate.json` is intended to track `KIND_VERSION` in `Makefile` and the node image tag and digest in `infra/kind-config.yaml`. This has not yet been verified.

The kind version and the node image are tracked as separate dependencies, so a kind bump and a node image bump may arrive in the same PR. Before merging a change to either one:

1. Check that every `image:` value in `infra/kind-config.yaml` (both the tag and the `sha256` digest) is listed in the release notes of the pinned kind version.
2. If any image is not listed, update the images in that PR to listed ones before merging.
