# Homelab

Base configuration from [Dreams of Autonomy - homelab](https://github.com/dreamsofautonomy/homelab).

But realized, for now I don't need a k8s cluster.

This project is split into different directories depending on each service used.

## Requirements

To use this, you'll need the following installed on your sysetm

- nix
- git

Additionally, you'll also want to make changes to the user information found in the `nixos/configuration.nix`

Provided by devcontainers if used.

## nixos

This directory contains the nixos configuration for setting
up each node with k3s.

The configuration makes use of nix flakes under the hood, with each node configuration being:

```
hugin
munin
```

To set up a node from fresh, you can use [nixos-anywhere](https://github.com/nix-community/nixos-anywhere). This requires loading the nixos installer and then booting the node into it. You can then install remotely once you've set the nodes password using the `passwd` command.

The command I use is as follows:

```shell
# Show all available configurations
./nix-helper.sh flake show

# Build a specific machine configuration
./nix-helper.sh build .#nixosConfigurations.hugin.config.system.build.toplevel
./nix-helper.sh build .#nixosConfigurations.munin.config.system.build.toplevel

# Check flake for errors
./nix-helper.sh flake check

# Update flake inputs (nixpkgs, disko, etc.)
./nix-helper.sh flake update

# Deploy to a machine (when you're on the target machine)
sudo nixos-rebuild switch --flake .#hugin
sudo nixos-rebuild switch --flake .#munin

# Build installation ISO (if needed)
./nix-helper.sh build .#nixosConfigurations.hugin.config.system.build.isoImage

# Deploy configuration
./deploy.sh hugin root@192.168.50.210

```

## Secrets

Secrets are encrypted with SOPS and deployed at activation by `sops-nix`. The
encrypted files under `secrets/` and the public recipients in `.sops.yaml` are
safe to commit, the private Age identities are not. Keep each machine's
identity at the path configured for that host under `/var/lib/sops-nix/`, with
permissions restricted to root.

The Minecraft RCON password is read from the encrypted Munin secret at runtime.
It is not embedded in the Nix store. The account password hash is also stored
encrypted. Keep the two host secrets independent.

The dev workspace has a separate admin identity at
`$HOME/.config/sops/age/keys.txt`, outside the repository. Keep it private and
back it up securely. A devcontainer rebuild will remove it, if just copied.
Each encrypted host file must first be rewrapped to include this admin recipient.
Since the targets do not have a repository checkout, [update-sops-ages.sh](./update-sops-ages.sh)
copies only the SOPS config and encrypted file to a temporary directory on the
target, runs `sops updatekeys` there using that host's key, then copies the
encrypted file back. Do this separately for each host; never copy a private
identity off its host.

From the repository root, run the script with the machine name and SSH target:

```shell
./update-sops-ages.sh munin root@munin
./update-sops-ages.sh hugin root@hugin
```

After rewrapping, edit from the dev workspace with the admin identity.

```shell
nix --extra-experimental-features "nix-command flakes" shell nixpkgs#sops \
  -c env SOPS_AGE_KEY_FILE="$HOME/.config/sops/age/keys.txt" \
  sops --config "$PWD/.sops.yaml" secrets/munin.yaml
```

Use `secrets/<machine>.yaml` to edit the corresponding secrets.

# Quick Workflow Tips

Before deploying: Always run <br>
.[nix-helper.sh](http://_vscodecontentref_/2) flake check <br>
to catch configuration errors

Testing changes: Use<br>
.[nix-helper.sh](http://_vscodecontentref_/3) build .#nixosConfigurations.<machine>.config.system.build.toplevel<br>
to test without deploying

Keep updated: Periodically run<br>
.[nix-helper.sh](http://_vscodecontentref_/4) flake update<br>
to get the latest packages

# k8s stuff

<details>

## helm

This directory is used to store the helm configuration of the node and is managed using [helmfile](https://github.com/helmfile/helmfile), which is a declarative spec for defining helm charts.

To install this on your cluster, you can simply use the following command.

```
helmfile apply
```


## kustomize

Kustomize allows you to manage multiple manifest files in a `Kustomize.yaml`, which also allows you to override values if you need to.

I don't use Kustomize that much in the video, but it's a tool I do often use and is available in `kubectl`.

</details>