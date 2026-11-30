CLUSTER         := dataflow
KIND_VERSION    := v0.33.0
KIND_CONFIG     := infra/kind-config.yaml
KUBECONFIG_FILE := $(CURDIR)/dataflow.kubeconfig
# Must match the number of nodes in $(KIND_CONFIG). Change both together.
NODES           := 3

# An empty value makes kind or kubectl fall back to defaults (e.g. ~/.kube/config
# or another cluster), so refuse to run instead.
_required := $(foreach v,CLUSTER KIND_VERSION KIND_CONFIG KUBECONFIG_FILE NODES,$(if $(strip $($(v))),,$(error $(v) must not be empty)))

.PHONY: up check test down

up:
	@if ! kind version 2>/dev/null | grep -Eq '^kind $(KIND_VERSION) '; then \
	  echo "error: kind $(KIND_VERSION) is required, installed: $$(kind version 2>/dev/null || echo none)"; \
	  exit 1; \
	fi
	kind create cluster --name $(CLUSTER) --config "$(KIND_CONFIG)" --kubeconfig "$(KUBECONFIG_FILE)" --wait 3m

check:
	kubectl --kubeconfig "$(KUBECONFIG_FILE)" wait --for=condition=Ready nodes --all --timeout=180s
	kubectl --kubeconfig "$(KUBECONFIG_FILE)" -n kube-system wait --for=condition=Available deployment/coredns --timeout=180s
	nodes=$$(kubectl --kubeconfig "$(KUBECONFIG_FILE)" get nodes --no-headers) || exit 1; \
	  count=$$(printf '%s\n' "$$nodes" | grep -c . | tr -d '[:space:]'); \
	  [ "$$count" = "$(strip $(NODES))" ] || { echo "expected $(NODES) nodes, got $$count"; exit 1; }

# Create the cluster, check it, then delete it. The delete also runs when a check
# fails or the run gets HUP, INT or TERM during the checks. An interrupt during up
# or down can leave the cluster, so run make down. If a cluster named $(CLUSTER)
# already exists, up fails and that cluster is left alone. Under -i
# (--ignore-errors) the failure is ignored and down deletes that cluster.
test: up
	@trap : HUP INT TERM; status=0; \
	  $(MAKE) --no-print-directory check || status=$$?; \
	  $(MAKE) --no-print-directory down || status=1; \
	  exit $$status

down:
	kind delete cluster --name $(CLUSTER) --kubeconfig "$(KUBECONFIG_FILE)"
