#!/usr/bin/env bash
# Tests share variables through the helpers ($T, $output, $result) and
# define functions that gg-core calls by name.
# Single-quoted scripts for "sh -c" and "bash -c" are intended (SC2016).
# shellcheck disable=SC2016,SC2034,SC2154,SC2317,SC2329
# Helpers for the tests. Loaded by test/run before each test file.
#
# Every test gets $T, a new temporary folder that is also HOME.

# Sets up the temporary folder, HOME and git config for one test.
#
# $1 - Temporary folder.
testSetup() {
    T=$1
    HOME=$T/home
    export HOME
    mkdir -p "$HOME"
    unset GG_FILTER_TAGS GG_PARALLEL_JOBS GG_CORE_REPO
    # These would lead the tests to other folders, such as when git runs the
    # tests from a hook.
    unset CDPATH GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX
    GIT_CONFIG_NOSYSTEM=1
    export GIT_CONFIG_NOSYSTEM
    git config --global user.name "gg test"
    git config --global user.email "gg-test@example.com"
    git config --global init.defaultBranch master
    git config --global advice.detachedHead false
    git config --global pull.rebase false
    cd "$T" || exit 1
}

# Copies the gg-core under test into a git repository and points the loader
# at it with GG_CORE_REPO.
makeCoreRepo() {
    mkdir -p "$T/core"
    cp -R "$GG_CORE_DIR/lib" "$GG_CORE_DIR/commands" "$T/core/"
    (
        cd "$T/core" &&
            git init -q &&
            git add . &&
            git commit -q -m "gg-core under test"
    ) || fail "could not make the gg-core repository"
    GG_CORE_REPO=$T/core
    export GG_CORE_REPO
}

# Makes a bare repository with one commit at $T/remotes/NAME.git.
#
# $1 - Name.
# $2 - Optional branch to create as well, with an extra commit.
makeRemote() {
    local work

    work=$T/work-$1
    git init -q --bare "$T/remotes/$1.git"
    git init -q "$work"
    (
        cd "$work" &&
            echo "$1" > file &&
            git add file &&
            git commit -q -m "first commit of $1" &&
            git remote add origin "$T/remotes/$1.git" &&
            git push -q origin master 2> /dev/null &&
            if [[ -n "${2-}" ]]; then
                git checkout -q -b "$2" &&
                    echo "$2" > branch-file &&
                    git add branch-file &&
                    git commit -q -m "commit on $2" &&
                    git push -q origin "$2" 2> /dev/null &&
                    git checkout -q master
            fi
    ) || fail "could not make remote $1"
}

# Adds a commit to a clone, without pushing it.
#
# $1 - Path of the clone.
# $2 - File to change.
# $3 - Content.
commitIn() {
    (
        cd "$1" &&
            echo "$3" > "$2" &&
            git add "$2" &&
            git commit -q -m "change $2 locally"
    ) || fail "could not commit in $1"
}

# Makes a group with cloned projects, each with a remote from makeRemote, and
# changes to it.
#
# $@ - Names of the projects.
syncedGroup() {
    local manifest name

    manifest=

    for name in "$@"; do
        makeRemote "$name"
        manifest=$manifest$(manifestEntry "$name")$'\n'
    done

    setManifest "$manifest"
    initGroup
    gg sync > "$T/sync.log" 2>&1 || {
        cat "$T/sync.log"
        fail "gg sync failed"
    }
}

# Adds a commit to a remote made by makeRemote.
#
# $1 - Name.
# $2 - File to change.
# $3 - Content.
pushToRemote() {
    (
        cd "$T/work-$1" &&
            git pull -q origin master 2> /dev/null &&
            echo "$3" > "$2" &&
            git add "$2" &&
            git commit -q -m "change $2" &&
            git push -q origin master 2> /dev/null
    ) || fail "could not push to $1"
}

# Creates or updates the manifest repository at $T/manifest.
#
# $1 - Contents of manifest.ini.
setManifest() {
    if [[ ! -d "$T/manifest-work" ]]; then
        git init -q --bare "$T/manifest.git"
        git init -q "$T/manifest-work"
        (cd "$T/manifest-work" && git remote add origin "$T/manifest.git")
    fi

    (
        cd "$T/manifest-work" &&
            printf '%s\n' "$1" > manifest.ini &&
            git add manifest.ini &&
            git commit -q -m "manifest" &&
            git push -q origin master 2> /dev/null
    ) || fail "could not write the manifest"
}

# Writes a manifest section for a remote made with makeRemote.
#
# $1 - Name.
# $2 - Path, defaults to the name.
manifestEntry() {
    printf '[%s]\nremote=%s\npath=%s\n\n' "$1" "$T/remotes/$1.git" "${2-$1}"
}

# Runs the gg loader under test.
gg() {
    "$GG_LOADER" "$@"
}

# Makes the core repository, runs "gg init" for $T/manifest.git into
# $T/group, and changes to that folder.
initGroup() {
    makeCoreRepo
    gg init "$T/manifest.git" "$T/group" > "$T/init.log" 2>&1 || {
        cat "$T/init.log"
        fail "gg init failed"
    }
    cd "$T/group" || fail "no group folder"
}

# Loads gg-core into this shell for unit tests, like the loader does but
# without a manifest.
loadCoreLibraries() {
    local file

    programName=gg
    programVersion=2

    # Same as the loader's status function.
    status() {
        local IFS=" "

        echo "*** $*"
    }

    for file in "$GG_CORE_DIR/lib/"* "$GG_CORE_DIR/commands/"*; do
        # shellcheck disable=SC1090
        . "$file"
    done
}

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

# $1 - Expected.
# $2 - Actual.
# $3 - Optional message.
assertEquals() {
    if [[ "$1" != "$2" ]]; then
        fail "${3-values differ}"$'\n'"expected: [$1]"$'\n'"actual:   [$2]"
    fi
}

# $1 - Text.
# $2 - Text that must be in $1.
assertContains() {
    if [[ "$1" != *"$2"* ]]; then
        fail "expected to find [$2] in:"$'\n'"$1"
    fi
}

# $1 - Text.
# $2 - Text that must not be in $1.
assertNotContains() {
    if [[ "$1" == *"$2"* ]]; then
        fail "did not expect [$2] in:"$'\n'"$1"
    fi
}

# $1 - Path that must not exist, not even as a broken symbolic link.
assertMissing() {
    if [[ -e "$1" || -L "$1" ]]; then
        fail "should not exist: $1"
    fi
}

# $1 - Path that must exist.
assertExists() {
    if [[ ! -e "$1" ]]; then
        fail "should exist: $1"
    fi
}

# Runs a command, saving its output in $output and status in $result.
run() {
    result=0
    output=$("$@" 2>&1) || result=$?
}
