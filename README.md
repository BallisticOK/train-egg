# Train egg for Pterodactyl

[![Made with Train](https://raw.githubusercontent.com/BallisticOK/trainlink/main/assets/made-with-train.svg)](https://trainlang.xyz)

Runs anything made in [Train](https://trainlang.xyz): websites, bots, programs.
It works like the Node.js and Python eggs: point a server at a Git repository or
upload your files, and press Start. x86-64 machines only.

## Add the egg

In the panel: Admin > Nests > Import Egg, choose `egg-train.json` and a nest.

## Make a server

Give it 512 MB of memory and 1 GB of disk to start with. Then either

- set **Git Repository** (and a username and access token if it is private),
- pick a **Starter**: `website`, `bot` or `hello`, or
- set Starter to `none` and upload a project: `manifest.freight`,
  `freight.lock` and `src`, and not `build`.

At every start the egg fetches Train if needed, pulls from Git, builds, and runs
the program. With nothing changed it skips the build. If a build fails, the last
one that worked runs instead.

**The program is not running until the console says `Departing: ... is running
now`.** The Discord music bot took a minute to build on a busy machine; small
programs take seconds. The console counts along meanwhile.

## Move an existing server to Git

Import the new egg over the old one (Admin > Nests > the Train egg > Egg File),
set **Git Repository** on the server, and press Reinstall in its settings.
Uploaded files move to a `before-git-...` folder; `.env` stays where it is.

## Websites

Listen on `PORT`, which the egg sets to the server's main port, and on every
address, not just `127.0.0.1`. The `website` starter shows how.

## Bots and secrets

Put tokens in a file called `.env` in the main folder, as `NAME=value` lines.
The program finds them in its environment. Keep `.env` out of Git.

## Sir Loco-Motif

1. Set **Git Repository** to `https://github.com/BallisticOK/quiet-carriage`.
2. Put your `.env` in the server's main folder.
3. Stop the copy on your computer, so the bot is not online twice.
4. Press Start. Every restart pulls the newest version.

A Lavalink on `127.0.0.1` in `.env` means the container itself there, so clear
`LAVALINK_HOST` unless it is an address the server can reach.

## Settings

| Setting | |
| --- | --- |
| Git Repository, Branch, Username, Access Token | Where the code comes from |
| Auto Update | Pull from Git at every start |
| Starter | What to create when there is no project yet |
| Project Folder | Where `manifest.freight` is, if not in the main folder |
| Program Arguments | Handed to the program |
| Release Build | Optimised, or a quicker debug build |
| Train Version | `latest`, or one such as `2.2.0` |

## Changing the egg

Edit `start.sh`, `install.sh` or `starters/`, run `train depart` in `workshop/`
and import the new `egg-train.json`. Existing servers take over a new start script when
they are reinstalled.

`official/` holds a simpler egg made by the rules of the
[Pterodactyl egg collection](https://github.com/pterodactyl/generic-eggs).

## Made with Train

The starters and the program that builds the eggs are written in
[Train](https://trainlang.xyz). The shell scripts are what Pterodactyl runs.
