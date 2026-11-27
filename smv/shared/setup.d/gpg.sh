# Commit signing: imports the key exported to ~/.config/smv-gpg on the Mac (mounted at
# /opt/smv-gpg) and points git at its signing subkey. Without a key there, it turns
# signing off again, so commits don't fail for want of one. Runs at every Claude start.
dir=${SMV_GPG_DIR:-/opt/smv-gpg}

unsign() {
  git config --global --unset commit.gpgsign
  git config --global --unset tag.gpgsign
  git config --global --unset user.signingkey
  return 0
}

keys=$(find "$dir" -maxdepth 1 -type f 2>/dev/null)
[ -n "$keys" ] || { unsign; exit 0; }

if ! command -v gpg >/dev/null; then
  sudo env DEBIAN_FRONTEND=noninteractive apt-get install -yqq gnupg >/dev/null || exit 1
fi

# The newest valid subkey that can sign, else the primary key if it can.
# Field 2 is validity (e expired, r revoked), field 12 the key's own capabilities.
fpr=$(cat $keys | gpg --batch --show-keys --with-colons 2>/dev/null | awk -F: '
  $1 == "sec" || $1 == "pub" { t = "p"; ok = ($12 ~ /s/ && $2 !~ /[er]/); next }
  $1 == "ssb" || $1 == "sub" { t = "s"; ok = ($12 ~ /s/ && $2 !~ /[er]/); next }
  $1 == "fpr" && t != "" { if (ok) { if (t == "s") sub_ = $10; else pri = $10 } t = "" }
  END { print (sub_ != "" ? sub_ : pri) }')
if [ -z "$fpr" ]; then
  echo "gpg.sh: no key that can sign in $dir; commit signing is off" >&2
  unsign; exit 1
fi

if ! gpg --batch --list-secret-keys "$fpr!" >/dev/null 2>&1; then
  cat $keys | gpg --batch --quiet --import 2>/dev/null
  gpg --batch --list-secret-keys "$fpr!" >/dev/null 2>&1 || {
    echo "gpg.sh: importing $dir did not give a secret key for $fpr; commit signing is off" >&2
    unsign; exit 1
  }
fi

git config --global user.signingkey "$fpr!"   # "!": this subkey, not whichever gpg picks
git config --global commit.gpgsign true
git config --global tag.gpgsign true
