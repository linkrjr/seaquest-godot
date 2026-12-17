#!/usr/bin/env bash
# Validates the Pages pipeline and the assembled site. Run from anywhere.
# Needs `godot` (or $GODOT_BIN) with Web export templates, and ruby (for YAML).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# Commit the release workflow must still match (AC20).
BASE_COMMIT="3d3e065b58222378d5737aa7c086b698070ad5a1"
PAGES=.github/workflows/pages.yaml
RELEASE=.github/workflows/build.yaml

fail() { echo "CHECK FAILED: $*" >&2; exit 1; }

echo "== workflow YAML"
ruby -ryaml -e '
  pages = YAML.load_file(ARGV[0])
  release = YAML.load_file(ARGV[1])
  fail = ->(m) { abort "CHECK FAILED: #{m}" }
  on = pages["on"] || pages[true]
  fail.("pages: push to main missing") unless on.dig("push", "branches") == ["main"]
  fail.("pages: workflow_dispatch missing") unless on.key?("workflow_dispatch")
  perms = pages["permissions"]
  fail.("pages: permissions") unless perms["pages"] == "write" && perms["id-token"] == "write"
  fail.("pages: concurrency group") unless pages.dig("concurrency", "group") == "pages"
  %w[GODOT_RELEASE GODOT_TEMPLATE_VERSION].each do |k|
    fail.("pages: #{k} differs from release workflow") unless pages["env"][k] == release["env"][k]
  end
  jobs = pages["jobs"]
  fail.("pages: deploy must need build") unless Array(jobs.dig("deploy", "needs")) == ["build"]
  uses = ->(j) { jobs[j]["steps"].map { |s| s["uses"].to_s } }
  fail.("pages: upload-pages-artifact missing") unless uses.("build").any? { |u| u.start_with?("actions/upload-pages-artifact") }
  fail.("pages: deploy-pages missing") unless uses.("deploy").any? { |u| u.start_with?("actions/deploy-pages") }
  fail.("pages: deploy job must not build") if jobs["deploy"]["steps"].any? { |s| s["run"] }
' "$PAGES" "$RELEASE"

echo "== release workflow unchanged"
git diff --quiet "$BASE_COMMIT" -- "$RELEASE" || fail "$RELEASE differs from $BASE_COMMIT"

echo "== docs export removed, build ignored, preset path"
for f in index.html index.js index.pck index.wasm index.png index.icon.png \
         index.apple-touch-icon.png index.audio.worklet.js index.audio.position.worklet.js; do
  [ ! -e "docs/$f" ] || fail "docs/$f still exists"
done
git check-ignore -q build/web/index.html || fail "build/ is not ignored by git"
awk '/^name="Web"/{w=1} w&&/^export_path=/{print; exit}' export_presets.cfg | grep -qx 'export_path="build/web/index.html"' \
  || fail "Web preset export_path is not build/web/index.html"

echo "== landing page source"
bash scripts/check-site.sh

echo "== build site"
bash -n scripts/build-site.sh
bash scripts/build-site.sh

echo "== assembled site"
for f in index.html game/index.html game/index.js game/index.pck game/index.wasm; do
  [ -s "build/site/$f" ] || fail "build/site/$f missing or empty"
done
for img in images/*.png; do
  [ -s "build/site/$img" ] || fail "build/site/$img missing"
done

# Landing page URLs must be relative (site is served under /seaquest-godot/).
if grep -Eq '(src|href)="/[^/]' build/site/index.html; then
  fail "build/site/index.html has root-absolute URLs"
fi

echo "ALL CHECKS PASSED"
