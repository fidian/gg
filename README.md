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
    # in place of "master", such as .../fidian/gg/1.0.1/gg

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

Commands that work on every repository (`checkout`, `pull`, `run`, `status`, `sync`) run in parallel and exit with the number of repositories that failed (0 when all of them worked, at most 254), so they can be used in scripts.


### `gg checkout [BRANCH]`

Checks out the given branch in all repositories listed in the [manifest]. When `BRANCH` is not specified, the default branch from the [manifest] is used. The manifest and [gg-core] repositories in `.gg/` are left on their current branches.

Examples:

    # Check out the default branch in each repository
    gg checkout

    # Check out the develop-testing branch in repositories that have that branch
    gg checkout develop-testing


### `gg help`

Shows a help message.  When used in an initialized directory, the help message will list many more commands.

Examples:

    gg help


### `gg init REMOTE [DEST]`

Create and initialize a group folder.  `REMOTE` is the URL to a git repository that has a [manifest].  Downloads the [manifest] and [gg-core] into a `.gg/` folder inside `DEST`.

* REMOTE - This is the git repository URL.  It's the same as what you'd use for "git clone".
* DEST - Destination for the gg-initialized directory.  It must not exist or be empty.  When omitted, the name is taken from `REMOTE` the same way `git clone` does it (`https://example.com/team/manifest.git` becomes `manifest`).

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

Runs a command in all of the repositories, including `.gg/gg-core` and `.gg/manifest`. The command is executed at the root of each of the repositories. Arguments are passed as they are; use `sh -c '...'` when you need pipes or other shell features.

Examples:

    # Shows the root of each directory
    gg run ls -l

    # Shows the last commit of each repository
    gg run git log -1 --oneline

    # Use a shell for pipes and variables
    gg run sh -c 'git status --short | wc -l'


### `gg status`

Shows the status of your repositories.  If a repository is clean, this only shows a short message.  If it is dirty it shows the entire `git status` message.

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
    *** protected: clean
    *** tsunami/project: clean
    *** tsunami/configs: clean


### `gg sync`

Synchronize the [manifest], [gg-core], and every repository listed in the [manifest].  Repositories that are not checked out yet are cloned.  First it executes a `git fetch` to pull in the remote's history.  After that, it attempts a rebase.  When successful, your changes are pushed to the remote. If the rebase fails, it falls back to a standard pull and push, possibly creating merge conflicts. There's detection for the merge conflicts, but they must be resolved by hand.

The [manifest] and [gg-core] are synchronized first and loaded again, so new repositories in the [manifest] are cloned by the same `gg sync`.

Examples:

    gg sync


Security
--------

`gg` runs the code in [gg-core], so only use a `GG_CORE_REPO` you trust.  A [manifest] is treated as data: section names and values are never run as code, and `gg` refuses manifest paths that leave the group folder (absolute paths, `..`), paths inside `.git` or `.gg` or through symbolic links, and remotes or branches that start with `-` (git would read them as options).  Git's `ext::` remote helper, which runs commands, is always turned off for clones from the [manifest].  See the [manifest] documentation for details.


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
