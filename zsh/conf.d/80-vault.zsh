export VAULT_CACERT="$HOME/.config/vault/ca.pem"
mkdir -p "$HOME/.config/vault/tokens"

_vault_token_file() {
  local region="${1:-${VAULT_REGION:-default}}"
  echo "$HOME/.config/vault/tokens/${region}.token"
}

vsw() {
  local region="$1"
  case "$region" in
    use1)  export VAULT_ADDR="https://v-guse1.pidp.reports.mn:8200" ;;
    usw1)  export VAULT_ADDR="https://v-gusw1.pidp.reports.mn:8200" ;;
    euw1)  export VAULT_ADDR="https://v-geuw1.pidp.reports.mn:8200" ;;
    ase1) export VAULT_ADDR="https://v-gase1.pidp.reports.mn:8200" ;;
    *)
      echo "Usage: vsw {use1|usw1|euw1|ase1}"
      return 1
      ;;
  esac

  export VAULT_REGION="$region"
  local token_file
  token_file="$(_vault_token_file "$region")"

  if [[ -s "$token_file" ]]; then
    export VAULT_TOKEN="$(cat "$token_file")"
    echo "Switched to $region ($VAULT_ADDR) with saved token"
  else
    unset VAULT_TOKEN
    echo "Switched to $region ($VAULT_ADDR) — run: vlogin"
  fi
}

vlogin() {
  local region="${1:-${VAULT_REGION:-usw1}}"
  vsw "$region" || return 1

  local token_file token
  token_file="$(_vault_token_file "$region")"
  token="$(vault login -token-only)" || return 1

  printf '%s\n' "$token" > "$token_file"
  chmod 600 "$token_file"
  export VAULT_TOKEN="$token"
  echo "Logged into $region and saved token to $token_file"
}

_vsw_complete() {
  _values 'vault region' use1 usw1 euw1 ase1
}
compdef _vsw_complete vsw vlogin
