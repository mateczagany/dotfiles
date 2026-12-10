# Maven here reads your Mac's ~/.m2/settings.xml. smv keeps a copy of it in
# ~/.config/smv-m2 on the Mac, mounted read-only at /opt/smv-m2, and this links it into
# ~/.m2, which otherwise stays on the machine's disk. Runs at every Claude start.
src=${SMV_M2_DIR:-/opt/smv-m2}/settings.xml
dst=$HOME/.m2/settings.xml

if [ ! -f "$src" ]; then
  # Not mounted yet, or the Mac has no settings.xml (any more): drop our own link.
  [ "$(readlink "$dst" 2>/dev/null)" = "$src" ] && rm -f "$dst"
  exit 0
fi
[ "$(readlink "$dst" 2>/dev/null)" = "$src" ] && exit 0

mkdir -p "$HOME/.m2"
if [ -e "$dst" ] || [ -L "$dst" ]; then
  # A settings.xml made in this machine: the Mac's replaces it, and it is kept.
  mv "$dst" "$dst.machine" || exit 1
  echo "maven.sh: Maven now reads the Mac's settings.xml; this machine's own is kept as $dst.machine" >&2
fi
ln -s "$src" "$dst"
