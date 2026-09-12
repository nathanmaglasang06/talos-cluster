export SOPS_AGE_KEY_FILE ?= $(HOME)/.config/talhelper/age.key

.PHONY: genconfig apply kubeconfig

genconfig:
	talhelper genconfig

# Usage: make apply NODE=192.168.0.100 FILE=homelab_cluster-talos-o51-ar4.yaml
apply:
	talosctl apply-config --insecure -n $(NODE) -f clusterconfig/$(FILE)

kubeconfig:
	talosctl kubeconfig ~/.kube/config
