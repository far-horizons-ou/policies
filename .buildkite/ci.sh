#!/usr/bin/env bash
# One job of policies CI (pipeline.yml), as the fh-ci user on shipyard-runner: site or database-change-gate. A branch
# build tests its merge with main, as GitHub's pull_request checkout did.
set -euo pipefail
job=${1:?usage: ci.sh <job>}
# Jekyll reads the pages as UTF-8 only under a UTF-8 locale.
export CI=true LANG=C.UTF-8 LC_ALL=C.UTF-8
mkdir -p "$HOME/tools"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

if [ "${BUILDKITE_BRANCH:-}" != main ]; then
  head=$(git rev-parse HEAD)
  git fetch --quiet origin main
  git checkout --quiet --detach FETCH_HEAD
  git -c user.name="policies ci" -c user.email=ci@policies.invalid merge --quiet --no-ff --no-edit "$head" ||
    { echo "This branch conflicts with main: rebase it on main and push again." >&2; exit 1; }
fi

# Ruby 3.2 and Bundler 2.4.22, as the old setup-ruby step asked. The host's Ruby 3.2 has no headers, and the lockfile's
# native gems compile against them, so Ruby is built once from its checked release tarball. The build runs outside the
# tools lock (it takes minutes); only the move into place takes it.
ruby_setup() {
  local dir="$HOME/tools/ruby-3.2.11"
  if [ ! -x "$dir/bin/ruby" ]; then
    curl -fsSL -o "$TMP/ruby.tar.gz" https://cache.ruby-lang.org/pub/ruby/3.2/ruby-3.2.11.tar.gz
    echo "b3eeabd6636f334531db3ffdc3229eb05e524740e6c84fdc043720573cf2f8b2  $TMP/ruby.tar.gz" | sha256sum -c -
    tar -xzf "$TMP/ruby.tar.gz" -C "$TMP"
    (cd "$TMP/ruby-3.2.11" && ./configure --prefix="$dir" --disable-install-doc && make -j4 &&
      make install DESTDIR="$TMP/stage") >"$TMP/ruby-build.log" 2>&1 || { tail -n 60 "$TMP/ruby-build.log"; exit 1; }
    # shellcheck disable=SC2016 # the locked program is single-quoted on purpose
    flock "$HOME/tools/.lock" bash -c '[ -x "$1/bin/ruby" ] || mv "$2$1" "$1"' _ "$dir" "$TMP/stage"
  fi
  export PATH="$dir/bin:$PATH" BUNDLER_VERSION=2.4.22 BUNDLE_FROZEN=true BUNDLE_PATH="$HOME/tools/bundle-ruby-3.2.11"
  gem list -i bundler -v 2.4.22 >/dev/null || flock "$HOME/tools/.lock" gem install --no-document bundler -v 2.4.22
  bundle check >/dev/null || flock "$HOME/tools/.lock" bundle install
}

case $job in
  site)
    python3 .github/tests/test_database_change_gate.py -v
    ruby_setup
    bundle exec jekyll build --strict_front_matter
    bundle exec jekyll doctor
    ;;
  database-change-gate)
    # The gate classifies this branch's change against main: HEAD is the merge above, HEAD^1 main and HEAD^2 the
    # branch. It fetches both from a throwaway bare copy, as its tests do, so it needs no token.
    if ! git rev-parse -q --verify HEAD^2 >/dev/null; then
      echo "This branch has nothing that main doesn't: nothing to classify"
      exit 0
    fi
    # The gate runs main's copy of itself, so a branch can't change the verdict on its own change. Main has none until
    # the change that adds it lands; that one runs its own.
    gate=.buildkite/database-change-gate.py
    if git cat-file -e "HEAD^1:$gate" 2>/dev/null; then git show "HEAD^1:$gate" >"$TMP/gate.py"; gate=$TMP/gate.py; fi
    git init --quiet --bare "$TMP/origin.git"
    git push --quiet "$TMP/origin.git" "$(git rev-parse HEAD^1):refs/heads/main" "HEAD:refs/heads/ci-merge"
    printf '[url "%s"]\n\tinsteadOf = https://github.com/far-horizons-ou/policies.git\n' "$TMP/origin.git" >"$TMP/gitconfig"
    printf '{"pull_request": {"base": {"sha": "%s", "ref": "main"}, "head": {"sha": "%s"}}}\n' \
      "$(git rev-parse HEAD^1)" "$(git rev-parse HEAD^2)" >"$TMP/event.json"
    GIT_CONFIG_GLOBAL="$TMP/gitconfig" GITHUB_EVENT_PATH="$TMP/event.json" GITHUB_EVENT_NAME=pull_request \
      GITHUB_REPOSITORY=far-horizons-ou/policies GITHUB_SHA="$(git rev-parse HEAD)" READ_TOKEN=none \
      python3 -I "$gate"
    ;;
  *) echo "unknown job $job" >&2; exit 2 ;;
esac
