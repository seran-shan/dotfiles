#!/usr/bin/env bash
#
# Create this Mac's SSH key inside the Secure Enclave and register it with
# GitHub for authentication AND commit signing. Run by hand: `just ssh-key`.
#
# Why a Secure Enclave key:
#   - The private key is generated inside the chip and can never be read or
#     copied out (`-ne` = non-exportable). Malware cannot steal it; a stolen
#     backup does not contain it.
#   - `-t bio`: every use needs Touch ID. A process running as you cannot sign
#     a commit or open an SSH session without your finger, including agents.
#   - One key per Mac, by design. A new Mac runs this script again and gets
#     its own key; nothing to migrate or back up.
#
# Shows up to ssh as `sk-ecdsa-sha2-nistp256@openssh.com` (P-256: the only
# curve the Secure Enclave offers). GitHub accepts it for auth and signing.

set -euo pipefail

KEY="${HOME}/.ssh/id_ecdsa_sk_se"         # the stub ssh-keygen writes; not secret
LABEL="ssh-$(scutil --get LocalHostName 2>/dev/null || hostname -s)"
PROVIDER=/usr/lib/ssh-keychain.dylib
SIGNERS="${HOME}/.config/git/allowed_signers"

[[ -r "$PROVIDER" ]] || { echo "error: $PROVIDER missing; needs a recent macOS" >&2; exit 1; }

if [[ -f "${KEY}.pub" ]]; then
  echo "Key already exists: ${KEY}.pub (delete it and its CTK identity to recreate)."
else
  echo "1/4  Creating Secure Enclave identity '${LABEL}' (Touch ID required per use)"
  sc_auth create-ctk-identity -l "$LABEL" -k p-256-ne -t bio

  echo "2/4  Writing the ssh key stub"
  # ssh-keygen asks every FIDO-style provider for a PIN. The Secure Enclave has
  # none (Touch ID is the check), so the answer is empty, piped in rather than
  # typed: a keypress in the wrong terminal tab left the prompt waiting forever.
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  # -K downloads resident keys from the provider into the current directory.
  (cd "$tmp" && printf '\n' | ssh-keygen -w "$PROVIDER" -K -N "")
  # The temp dir is fresh, so the provider's resident key is the only one.
  pubs=("$tmp"/*.pub)
  pub="${pubs[0]}"
  install -m 600 "${pub%.pub}" "$KEY"
  install -m 644 "$pub" "${KEY}.pub"
fi

echo "3/4  Trusting it for local signature checks (${SIGNERS})"
# --includes: identity lives in ~/.gitconfig.local, which --global alone ignores.
email="$(git config --global --includes --get user.email || true)"
[[ -n "$email" ]] || { echo "error: set user.email in ~/.gitconfig.local first" >&2; exit 1; }
# The work email (~/.gitconfig.work, applied by folder) signs with the same
# key, so trust it too. allowed_signers takes a comma-separated principal list.
work_email="$(git config --file "${HOME}/.gitconfig.work" --get user.email 2>/dev/null || true)"
principals="$email${work_email:+,$work_email}"
mkdir -p "$(dirname "$SIGNERS")"
touch "$SIGNERS"
keybody="$(cut -d' ' -f2 "${KEY}.pub")"
# Replace this key's line rather than skipping it, so re-running after adding
# a work email updates the principals.
grep -vF "$keybody" "$SIGNERS" > "${SIGNERS}.tmp" || true
printf '%s namespaces="git" %s\n' "$principals" "$(cut -d' ' -f1,2 "${KEY}.pub")" >> "${SIGNERS}.tmp"
mv "${SIGNERS}.tmp" "$SIGNERS"

echo "4/4  Uploading to GitHub as an authentication key and a signing key, and pinning its host keys"
gh auth refresh -h github.com -s admin:public_key,admin:ssh_signing_key
gh ssh-key add "${KEY}.pub" --type authentication --title "$LABEL"
gh ssh-key add "${KEY}.pub" --type signing --title "$LABEL"

# GitHub's host keys, from its authenticated API rather than trust-on-first-use:
# the first `ssh git@github.com` then has nothing to ask and nothing to spoof.
known="${HOME}/.ssh/known_hosts"
touch "$known" && chmod 600 "$known"
grep -q '^github\.com ' "$known" || gh api meta --jq '.ssh_keys[]' | sed 's/^/github.com /' >> "$known"

cat <<EOF

Done. Turn signing on in ~/.gitconfig.local:

  [user]
      signingkey = ${KEY}.pub
  [commit]
      gpgsign = true
  [tag]
      gpgsign = true

Then check:  git commit --allow-empty -m "test: signing" && git log --show-signature -1
EOF
