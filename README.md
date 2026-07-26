# Talos Homelab Cluster

Configuration-as-code for a 5-node bare-metal Kubernetes cluster running on [Talos Linux](https://www.talos.dev/), managed with [talhelper](https://github.com/budimanjojo/talhelper) and encrypted with [sops](https://github.com/getsops/sops) + [age](https://github.com/FiloSottile/age).

Secrets in this repo are encrypted at rest (`talsecret.sops.yaml`). Nothing here grants cluster access on its own — you also need the local `age` private key, which is **not** committed.

## Topology

| Hostname        | IP             | Role          | Hardware              |
|-----------------|----------------|---------------|------------------------|
| talos-o51-ar4   | 192.168.0.100  | control-plane | Intel Nuc i5 (i5-10500T, 16gb)   |
| g1              | 192.168.0.101  | worker        | HP EliteDesk G5 (i5-9500T, 16GB) |
| g2              | 192.168.0.102  | worker        | HP EliteDesk G5 (i5-9500T, 16GB) |
| g3              | 192.168.0.103  | worker        | HP EliteDesk G5 (i5-9500T, 16GB) |
| g4              | 192.168.0.104  | worker        | HP EliteDesk G5 (i5-9500T, 16GB) |

- **Talos version:** v1.13.4
- **Kubernetes version:** v1.36.1
- **CNI:** flannel
- **Cluster endpoint:** `https://192.168.0.100:6443`

## Repo layout

```
.
├── talconfig.yaml         # Cluster + node topology (safe, no secrets)
├── talsecret.sops.yaml    # Cluster secrets, encrypted with sops/age
├── .sops.yaml             # sops encryption rule + public age key (safe, public key only)
├── .gitignore
└── clusterconfig/         # Rendered machine configs — gitignored, generated locally only
```

## Prerequisites (local machine)

- [`talosctl`](https://www.talos.dev/latest/talos-guides/install/talosctl/)
- [`talhelper`](https://budimanjojo.github.io/talhelper/latest/)
- [`sops`](https://github.com/getsops/sops)
- [`age`](https://github.com/FiloSottile/age)
- Your `age` **private** key at `~/.config/talhelper/age.key` (not in this repo — kept locally, backed up separately)

## Regenerating machine configs from scratch

1. Clone this repo.
2. Point sops at your local private key:
   ```bash
   export SOPS_AGE_KEY_FILE=~/.config/talhelper/age.key
   ```
3. Render machine configs:
   ```bash
   talhelper genconfig
   ```
   This decrypts `talsecret.sops.yaml` and writes real per-node configs into `clusterconfig/` (gitignored, local only).
4. Apply to a node in maintenance mode:
   ```bash
   talosctl apply-config --insecure -n <node-ip> -f clusterconfig/<hostname>.yaml
   ```

## Bootstrapping a brand-new cluster (reference only — do not re-run on the live cluster)

```bash
talosctl apply-config --insecure -n <control-plane-ip> -f clusterconfig/talos-o51-ar4.yaml
talosctl bootstrap -n <control-plane-ip>
talosctl kubeconfig -n <control-plane-ip>
```

Workers join automatically once their rendered config is applied — no separate join command needed.

## Rotating the age key

If the local `age.key` is ever lost or compromised:

1. Generate a new age keypair.
2. Re-encrypt `talsecret.sops.yaml` with the new public key (`sops updatekeys`).
3. Update `.sops.yaml` with the new public key.
4. Securely delete the old key.

Note: this does **not** rotate the actual Talos cluster secrets/certs themselves — it only changes who can decrypt this repo's stored copy of them. Rotating live cluster certs is a separate, more involved operation.

## Security notes

- `talsecret.sops.yaml` is encrypted — safe to be in a public repo, but treat the decrypted contents (and your local `age.key`) as fully sensitive.
- `clusterconfig/` and `talosconfig` are **never** committed — they contain plaintext certs and admin credentials.
- Internal IPs shown above are private (RFC1918) and not reachable outside the local network.