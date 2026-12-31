GG - Git Groups
===============

Manage multiple git repositories quicker and easier.  Extremely similar to [repo](https://source.android.com/source/using-repo.html) that is used to manage the Android open source project.  The main difference is that this one is not specially geared to work with Gerrit, it's a lighter download, and it only requires Bash, which basically comes with any installation of git.

This is essentially a bootstrapper for [gg-core], which is automatically installed within an initialized directory. `gg init` clones [gg-core] and your [manifest] into a `.gg/` folder; every other command is provided by [gg-core], which `gg sync` and `gg pull` keep up to date.

[![Test](https://github.com/fidian/gg/actions/workflows/test.yml/badge.svg)](https://github.com/fidian/gg/actions/workflows/test.yml)


Requirements
------------

* bash (version 3.2 or newer)
* git


Installation
------------

`gg` is a single file.  Install it with a package manager or download it.

With [bpm](https://github.com/bpm-rocks/bpm), the Bash package manager:

    bpm install gg

This installs `gg` into `~/.bpm/.bin/` (outside a bpm project), so add that folder to your `PATH`.  Use `bpm install -g gg` to install it for every user.

With [bpkg](https://github.com/bpkg/bpkg):

    bpkg install -g fidian/gg

This installs `gg` into `~/.local/bin/` (or `/usr/local/bin/` as root).  Set `PREFIX` to install somewhere else, such as `PREFIX=$HOME bpkg install -g fidian/gg` for `~/bin/`.  Without `-g`, `bpkg install fidian/gg` installs `gg` into `deps/bin/` of the current folder.

Or download it with curl:

    # Step 1:  Download with curl ...
    curl -fsSL https://raw.githubusercontent.com/fidian/gg/master/gg -o gg
    # or wget.
    wget https://raw.githubusercontent.com/fidian/gg/master/gg

    # To get a specific release instead of the latest code, use the tag
    # in place of "master", such as .../fidian/gg/1.1.0/gg

    # Step 2:  Make the file executable.
    chmod 755 gg

    # Step 3:  Move gg somewhere to be in your path.
    # This is for a system-wide installation:
    sudo mv gg /usr/local/bin

    # A bit safer would be to put executables in ~/bin and make sure it
    # is in your path.
    mv gg ~/bin

There is also a [getting started] guide available.


Command Reference
-----------------

The `help` and `init` commands can be used anywhere.  All others can be executed from anywhere within an initialized folder, including inside any subdirectory.

It is important to note that there are environment variables and config files that alter the behavior of these commands. Read more about [configuration].

`gg COMMAND --help` shows the help for one command, except for `gg run`, whose arguments are the command to run.  `pull`, `status` and `sync` take no arguments and refuse them.

Commands that work on every repository (`checkout`, `pull`, `run`, `status`, `sync`) run in parallel and exit with the number of repositories that failed (0 when all of them worked, at most 254), so they can be used in scripts.


### `gg checkout [BRANCH]`

Checks out the given branch in all repositories listed in the [manifest]. When `BRANCH` is not specified, the default branch from the [manifest] is used. The manifest and [gg-core] repositories in `.gg/` are left on their current branches.  `BRANCH` is never read as a file name, so this does not discard changes in files.  A repository where a merge, rebase, cherry-pick, revert or `git am` is in progress is not changed, and counts as failed.

Examples:

    # Check out the default branch in each repository
    gg checkout

    # Check out the develop-testing branch in each repository. Repositories
    # without that branch stay as they are, and count as failed.
    gg checkout develop-testing


### `gg help`

Shows a help message, the same as `gg --help` and `gg -h`.  When used in an initialized directory, the help message will list many more commands.

Examples:

    gg help


### `gg --version`

Shows the version of `gg` itself, such as `gg 1.1.0`.  It works everywhere, inside or outside an initialized folder.


### `gg init REMOTE [DEST]`

Create and initialize a group folder.  `REMOTE` is the URL to a git repository that has a [manifest].  Downloads the [manifest] and [gg-core] into a `.gg/` folder inside `DEST`.

* REMOTE - This is the git repository URL.  It's the same as what you'd use for "git clone".
* DEST - Destination for the gg-initialized directory.  It must not exist or be empty; missing parent folders are created.  When omitted, the name is taken from `REMOTE` the same way `git clone` does it (`https://example.com/team/manifest.git` becomes `manifest`).

When `gg init` fails or is interrupted, it removes the folder and the `.gg/` that it created, so you can try again.  Parent folders stay: after `gg init REMOTE a/b/c` fails, there may still be an empty `a/b`.

Set the `GG_CORE_REPO` environment variable to clone [gg-core] from somewhere else, such as your own fork or a local copy.

Once a folder is initialized, additional commands show up in `gg help`.

Examples:

    # Sets up a gg directory in ./your-manifest
    cd ~
    gg init https://github.com/example/your-manifest.git
    cd your-manifest
    gg sync

    # Specify a directory
    cd ~
    gg init https://github.com/example/another.git the-destination
    cd the-destination
    gg sync


### `gg pull`

Issues a `git pull` on the [manifest], [gg-core], and every repository listed in the [manifest].  Repositories that are not checked out yet are cloned.  The [manifest] and [gg-core] are pulled first and loaded again, so new repositories and changed commands are used right away.

Examples:

    gg pull


### `gg run COMMAND [ARGS]`

Runs a command in all of the repositories, including `.gg/gg-core` and `.gg/manifest`. The command is executed at the root of each of the repositories. Repositories that are not checked out count as failed. Arguments are passed as they are; use `sh -c '...'` when you need pipes or other shell features.

Examples:

    # Shows the root of each directory
    gg run ls -l

    # Shows the last commit of each repository
    gg run git log -1 --oneline

    # Use a shell for pipes and variables
    gg run sh -c 'git status --short | wc -l'


### `gg status`

Shows the status of your repositories.  If a repository is clean, this only shows a short message.  When the branch and its upstream branch are different, the message also has the number of commits to push (to where `git push` would push, such as your fork) and to pull.  This compares with the last fetch and does not use the network, so run `gg sync`, `gg pull` or `gg run git fetch` to know about newer commits.  If it is dirty it shows the entire `git status` message.  When the `remote` in the [manifest] is not the address of any remote of the checkout, it shows both and how to change it; `gg` does not change it.  Folders that are not git repositories and errors from git count as failed; changes do not.

Examples:

    gg status

Result:

    *** .gg/gg-core: clean
    *** .gg/manifest: clean
    *** projects/starlight-mandible: dirty
    On branch gg
    Your branch is up-to-date with 'origin/gg'.
    Changes not staged for commit:
      (use "git add <file>..." to update what will be committed)
      (use "git checkout -- <file>..." to discard changes in working directory)

        modified:   Makefile
        modified:   client.cpp
        modified:   app-engine.cpp

    no changes added to commit (use "git add" and/or "git commit -a")
    *** protected: clean, 2 commits to push, 1 to pull
    *** tsunami/project: clean
    *** tsunami/configs: clean


### `gg sync`

Synchronize the [manifest], [gg-core], and every repository listed in the [manifest].  Repositories that are not checked out yet are cloned.  This is what happens in each repository:

1. `git fetch` gets the remote's history.
2. Without local commits, the branch is fast-forwarded.  Local commits are rebased onto the remote's new commits.  If the rebase fails, or when there are local merge commits (a rebase would flatten them), the remote's commits are merged instead.
3. Your commits are pushed to the remote.
4. Submodules are updated to the commits that the repository asks for (`git submodule update --init --recursive`).

When a merge has conflicts, resolve them by hand, commit, and sync again.  When you push to a fork, a rebase changes commits that the fork already has, so it refuses the push; if nobody else works on that branch of your fork, use `git push --force-with-lease` there.  A repository counts as failed when any step fails.  It is also left alone, and counts as failed, while a merge, rebase, cherry-pick, revert or `git am` is in progress or when no branch is checked out.  Submodules are not moved when one of them has commits that are on no branch, because these would be hard to find again.

The [manifest] and [gg-core] are synchronized first, also when a tag filter is set, and loaded again, so new repositories in the [manifest] are cloned by the same `gg sync`.

Examples:

    gg sync


Security
--------

`gg` runs the code in [gg-core], so only use a `GG_CORE_REPO` you trust.  It only uses a `.gg/` folder that was made by `gg init` and that belongs to you: a `.gg/` folder that a project has committed is ignored, and `gg` stops at one that belongs to another user, also for a group folder that several users share.  Symbolic links in place of `.gg/` or `.gg/gg-core/` are not used, so put the real folders there.  A `.gg/` folder that you unpack from an archive has everything that `gg init` makes, so `gg` runs its code: like any program in the archive, only use it when you trust where it came from.

A [manifest] is treated as data: section names and values are never run as code, and `gg` refuses manifest paths that leave the group folder (absolute paths, `..`), paths inside `.git` or `.gg` or through symbolic links, and remotes or branches that start with `-` (git would read them as options).  Git's `ext::` remote helper, which runs commands, is always turned off for the repositories in the [manifest] and their submodules.  Commands only run in a folder that is the top of its own git repository, never in a repository around it.  See the [manifest] documentation for details.


Development
-----------

The tests are plain Bash scripts that use throwaway git repositories in a temporary folder (also used as `HOME`), so they never use the network or touch your settings.  They need a [gg-core] checkout next to this one.

    git clone https://github.com/fidian/gg-core.git ../gg-core
    test/run

Set `GG_CORE_DIR` to use a [gg-core] checkout somewhere else.  GitHub Actions runs the tests on Bash 3.2 and the latest Bash, along with [ShellCheck](https://www.shellcheck.net/).


License
-------

This project is licensed under the [MIT License](LICENSE.md).


[configuration]: https://github.com/fidian/gg-core/blob/master/doc/config.md
[getting started]: https://github.com/fidian/gg-core/blob/master/doc/getting-started.md
[gg-core]: https://github.com/fidian/gg-core
[manifest]: https://github.com/fidian/gg-core/blob/master/doc/manifest.md
