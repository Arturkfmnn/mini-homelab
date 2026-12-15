#!/usr/bin/env bash

# Rewrap a host's SOPS file with the recipients in .sops.yaml
# Usage: ./update-sops-ages.sh <machine> <target-host>
# Example: ./update-sops-ages.sh munin root@192.168.1.101

set -euo pipefail

MACHINE=${1:-}
TARGET_HOST=${2:-}

if [[ -z "$MACHINE" || -z "$TARGET_HOST" || $# -ne 2 ]]; then
    echo "Usage: $0 <machine> <target-host>"
    echo "Available machines: hugin, munin"
    echo "Example: $0 munin root@192.168.1.101"
    exit 1
fi

case "$MACHINE" in
    hugin|munin)
        ;;
    *)
        echo "❌ Unknown machine: $MACHINE"
        echo "Available machines: hugin, munin"
        exit 1
        ;;
esac

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SOPS_CONFIG="$SCRIPT_DIR/.sops.yaml"
SECRET_FILE="$SCRIPT_DIR/secrets/$MACHINE.yaml"
KEY_FILE="/var/lib/sops-nix/$MACHINE-key.txt"
REMOTE_SECRET_FILE="secrets/$MACHINE.yaml"

if [[ ! -f "$SOPS_CONFIG" || ! -f "$SECRET_FILE" ]]; then
    echo "❌ SOPS config or encrypted secret file is missing"
    exit 1
fi

echo "Testing SSH connection to $TARGET_HOST..."
if ! ssh -o ConnectTimeout=10 -o BatchMode=yes "$TARGET_HOST" "echo 'SSH connection successful'"; then
    echo "❌ Cannot connect to $TARGET_HOST via SSH"
    echo "Please ensure SSH key authentication is set up and the target is reachable."
    exit 1
fi

REMOTE_DIR=""
LOCAL_TEMP_FILE=""
REMOTE_REWRAPPED=0
UPDATED_FILE_SAVED=0

cleanup() {
    if [[ -n "$LOCAL_TEMP_FILE" ]]; then
        rm -f -- "$LOCAL_TEMP_FILE" || echo "⚠️ Could not remove local temporary file: $LOCAL_TEMP_FILE"
    fi

    if [[ -n "$REMOTE_DIR" ]]; then
        if [[ "$REMOTE_REWRAPPED" -eq 1 && "$UPDATED_FILE_SAVED" -eq 0 ]]; then
            echo "⚠️ Updated ciphertext was not saved locally; it remains at $TARGET_HOST:$REMOTE_DIR/$REMOTE_SECRET_FILE"
        else
            if ! ssh "$TARGET_HOST" \
                "rm -f -- '$REMOTE_DIR/.sops.yaml' '$REMOTE_DIR/$REMOTE_SECRET_FILE' && { rmdir '$REMOTE_DIR/secrets' 2>/dev/null || true; rmdir '$REMOTE_DIR'; }" \
                >/dev/null 2>&1; then
                echo "⚠️ Could not remove temporary files from $TARGET_HOST:$REMOTE_DIR"
            fi
        fi
    fi
}
trap cleanup EXIT

echo "Creating temporary directory on $TARGET_HOST..."
REMOTE_DIR_CANDIDATE=$(ssh "$TARGET_HOST" "mktemp -d '/tmp/sops-rekey-$MACHINE.XXXXXX'")
if [[ ! "$REMOTE_DIR_CANDIDATE" =~ ^/tmp/sops-rekey-${MACHINE}\.[[:alnum:]]{6}$ ]]; then
    echo "❌ Unexpected temporary directory returned by $TARGET_HOST"
    exit 1
fi
REMOTE_DIR="$REMOTE_DIR_CANDIDATE"
ssh "$TARGET_HOST" "mkdir -m 0700 '$REMOTE_DIR/secrets'"

echo "Copying SOPS config and encrypted secret to $TARGET_HOST..."
scp "$SOPS_CONFIG" "$TARGET_HOST:$REMOTE_DIR/.sops.yaml"
scp "$SECRET_FILE" "$TARGET_HOST:$REMOTE_DIR/$REMOTE_SECRET_FILE"

echo "Rewrapping $MACHINE secrets on $TARGET_HOST..."
ssh "$TARGET_HOST" \
    "cd '$REMOTE_DIR' && if [ ! -r '$KEY_FILE' ]; then echo 'Age identity is missing or unreadable: $KEY_FILE' >&2; exit 1; fi && nix --extra-experimental-features 'nix-command flakes' shell nixpkgs#sops -c env SOPS_AGE_KEY_FILE='$KEY_FILE' sops --config \"\$PWD/.sops.yaml\" updatekeys --yes '$REMOTE_SECRET_FILE'"
REMOTE_REWRAPPED=1

LOCAL_TEMP_FILE=$(mktemp "$SECRET_FILE.XXXXXX")
chmod 600 "$LOCAL_TEMP_FILE"
echo "Copying updated encrypted secret back to the repository..."
scp "$TARGET_HOST:$REMOTE_DIR/$REMOTE_SECRET_FILE" "$LOCAL_TEMP_FILE"
mv -- "$LOCAL_TEMP_FILE" "$SECRET_FILE"
LOCAL_TEMP_FILE=""
UPDATED_FILE_SAVED=1

echo "✅ SOPS recipients updated for $MACHINE."
