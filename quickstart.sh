#!/bin/sh
# One-command quick start: pull the app image and the scoring image for this machine from the GitHub container registry
# (ghcr.io, no login needed), pinned to the digests below, and run the demo (reference calls score 1.0, no call scores 0).
# Needs Docker and about 250 MB of free disk. Image files you already have: RELEASE_DIR=<folder> sh quickstart.sh
set -e
cd "$(dirname "$0")"
VER=3.13.7-sample-3137en
REG=ghcr.io/vencur-ai
APP_DIGEST=sha256:ea503fe3c05263545186f9b5315e68907ec668e2e02aa54d15fd11bcb197380b
SCORING_DIGEST=sha256:9ddf3f4338aea8608e03583f1db8de3d1eed7612e7552f47c7ec20036a5edefd

case "$(uname -m)" in
  x86_64|amd64) ARCH=amd64 ;;
  arm64|aarch64) ARCH=arm64 ;;
  *) echo "Unsupported machine: $(uname -m). Images exist for amd64 and arm64." >&2; exit 1 ;;
esac
command -v docker >/dev/null 2>&1 || { echo "Docker is needed: https://docs.docker.com/get-docker/" >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker is installed but not running. Start it and try again." >&2; exit 1; }

if [ -n "$RELEASE_DIR" ]; then
  expected() {  # SHA-256 of each image file
    case "$1" in
      opsdesk-workforce_${VER}_amd64.tar)         echo 43fae2dc6b99a9d912bfa911b4765166b9415649cfed36eb9cd142f497703169 ;;
      opsdesk-workforce-scoring_${VER}_amd64.tar) echo 44c1bf0e02dae77e0d8be30ac65333314021853308089227bf49fbec84fc730d ;;
      opsdesk-workforce_${VER}_arm64.tar)         echo abbcf12c9443ec5c79ce2b746856ee10709ece4f47310ed03a870f63e0136c35 ;;
      opsdesk-workforce-scoring_${VER}_arm64.tar) echo f3f83705bb67cdc11d943fc84f0432c7440948d80bf426adf10b87f5f03e23c5 ;;
    esac
  }
  sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1; }
  for f in "opsdesk-workforce_${VER}_$ARCH.tar" "opsdesk-workforce-scoring_${VER}_$ARCH.tar"; do
    if [ ! -f "$RELEASE_DIR/$f" ] || [ "$(sha "$RELEASE_DIR/$f")" != "$(expected "$f")" ]; then
      echo "$RELEASE_DIR/$f is missing or does not match its SHA-256." >&2; exit 1
    fi
    echo "$f: SHA-256 OK"
    docker load -i "$RELEASE_DIR/$f"
  done
else
  for img in opsdesk-workforce opsdesk-workforce-scoring; do
    # registry packages: the app image is published as opsdesk-workforce-app, the scoring image as opsdesk-workforce-scoring
    if [ "$img" = opsdesk-workforce ]; then d=$APP_DIGEST; pkg=opsdesk-workforce-app; else d=$SCORING_DIGEST; pkg=$img; fi
    echo "Pulling $REG/$pkg:$VER ($ARCH, digest $d) ..."
    docker pull --platform "linux/$ARCH" "$REG/$pkg@$d"   # Docker checks the content against the digest
    docker tag "$REG/$pkg@$d" "$img:$VER"
    echo "$img:$VER: digest OK"
  done
fi

echo
echo "Demo: the demo request's reference calls (expect reward 1.0), then a run with no call (expect 0)."
sh demo/run_demo.sh
echo
echo "Done. Next: run your own agent on one of the 5 requests (README, \"Step by step\")."
