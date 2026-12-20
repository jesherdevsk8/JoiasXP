# AGENTS.md

Guide for AI coding agents working on this repository, whatever the tool or model. Read it before changing anything. For what the mod does, see [README.md](README.md). For release history and planned work, see [CHANGELOG.md](CHANGELOG.md).

## Project

**Jewelry for XP (Joias por XP)** is a Project Zomboid **Build 42** mod in Lua. Players trade jewelry looted from zombies for XP Pills; each pill carries a rolled skill (lowest skills much more likely) and is bound to the character who traded. It is made for multiplayer, where the server is authoritative. In singleplayer it only runs with the game in `-debug`, for testing (`JXP.isEnabled`).

- Mod ID: `JewelryForXP`. Internal names (folders, Lua files, `JXP_*` keys, the `JoiasXP` network module and sandbox namespace) keep `JoiasXP`.
- Steam Workshop ID: `3858517271`
- This repository **is** the Workshop upload folder. The in-game uploader sends only `Contents/`, `preview.png` and `workshop.txt`. Files such as `.git`, `art/`, `README.md` and `AGENTS.md` are never uploaded.

## Working with the maintainer

- Talk to the maintainer in **Brazilian Portuguese**. Write commits, code identifiers and repository docs in **English**.
- Commit, push, tag or publish only when the maintainer asks.
- Never rewrite history that is already on `origin`. Amending or rebasing local, unpushed commits is fine when the maintainer asks.

## Local setup

- The folder the game reads is `~/Zomboid/Workshop/JoiasXP`. There is only one copy of the mod: never copy mod files to a second place.
- **Never make the folder the game reads a symlink.** PZ loads Lua and translations through a symlink but fails to load `media/scripts/*.txt`. When that happens, the XP Pill item silently disappears and the log shows `FileNotFoundException ... joiasxp.txt`. The real folder must be `~/Zomboid/Workshop/JoiasXP`; `~/github/JoiasXP` is a symlink to it.
- **Do not stay subscribed to the mod on the Workshop while developing.** The downloaded copy (`~/.steam/steam/steamapps/workshop/content/108600/3858517271`) has the same mod ID and can be loaded instead of the local one.
- Game log: `~/Zomboid/console.txt`. Check it first when in-game behavior does not match the code.
- Game install (to look up vanilla items, recipes and Lua): `~/.steam/steam/steamapps/common/ProjectZomboid/projectzomboid/media/`.

## Workflow: small releases, trunk-based

- `main` always matches what is published on the Workshop.
- Do each change on a short-lived branch: `fix/<topic>` for a bug fix, `feat/<topic>` for something new. Merge it to `main` once it is tested.
- **Keep fixes and features in separate releases.** A fix ships alone as a PATCH release. New features go in a MINOR release. If something new comes up in the middle of a fix, park it under **Planned** in `CHANGELOG.md` and say so. Do not let a fix release grow.
- If a fix is needed while a feature is in progress, branch the fix from `main`, release it, then rebase the feature branch on top of it.

### Versioning

`MAJOR.MINOR.PATCH`: a fix bumps PATCH (1.0.1), a new feature bumps MINOR (1.1.0).

### Release checklist

1. Set `version` and `modversion` in **both** `Contents/mods/JoiasXP/mod.info` and `Contents/mods/JoiasXP/42/mod.info`.
2. In `CHANGELOG.md`, add `## X.Y.Z - YYYY-MM-DD` with **Added** and/or **Fixed** lists.
3. Update `Current version` in `README.md`. If player-facing behavior changed, also update the EN and PT-BR descriptions in `README.md` and `workshop.txt`.
4. Commit with the message `Release X.Y.Z`.
5. The maintainer uploads to the Workshop from the game and tests on their server.
6. Once the test passes: create the annotated tag `vX.Y.Z` on the release commit, then `git push origin main --tags`.
7. Commit the `id=` line the uploader writes into `workshop.txt`. Without it, the next upload creates a new Workshop item.

### Commits

- English, imperative subject line (`Fix pill owner check in multiplayer`), with an optional body that says why.
- One logical change per commit.

## Code layout

| File | Role |
|---|---|
| `42/media/scripts/JoiasXP.txt` | Item `Base.JXP_XPPill` (no 3D model: the icon is also drawn on the floor) |
| `42/media/textures/Item_JXP_XPPill.png` | XP Pill icon, 32x32 (`Icon = JXP_XPPill`) |
| `42/media/sandbox-options.txt` | Sandbox options (`JoiasXP.*`): points per pill, XP mode/amount, low-skill bias, bonus/excluded skills, extra drop |
| `42/media/lua/shared/JoiasXP_Shared.lua` | Rules shared by client and server: jewelry points, skill roll, ownership, character ID, batching limits, message codes |
| `42/media/lua/shared/TimedActions/JXP_Actions.lua` | Trade and take-pill timed actions. `complete()` runs on the server in MP and locally in SP |
| `42/media/lua/server/JoiasXP_Server.lua` | Authoritative trade, pill XP and extra jewelry drop (`OnZombieDead`) |
| `42/media/lua/client/JoiasXP_Client.lua` | Context menu, instant warnings, results from the server, per-character ID |
| `42/media/lua/client/JoiasXP_Tooltip.lua` | Hover summary under the vanilla tooltip |
| `42/media/lua/shared/Translate/<LANG>/*.json` | All player-facing text (`IG_UI`, `ItemName`, `Sandbox`) |

All paths above are under `Contents/mods/JoiasXP/`. Art sources are in `art/` (see README for how to render the PNGs).

## Rules for code changes

- **What players see is in English; internal names stay as they are.** The mod name, mod ID, Workshop texts and the English translations are in English (`Jewelry for XP`, `JewelryForXP`). Code identifiers, file and folder names, modData keys, sandbox option names and the network module keep `JoiasXP`/`JXP`. Do not rename them just to translate.
- **The server is authoritative.** The client checks the rules only to warn the player immediately. The server checks everything again at the end of the timed action. Never add a client command that trades or gives XP: that would let players skip the wait and the checks.
- **Never trust ids or counts from the client.** Lists sent by the client go through `JXP.sanitizeIds` and are cut to the batch limits (`TRADE_BATCH`, `PILL_BATCH`, `MAX_BATCHES`). Keep one network packet per batch; do not add per-item packets.
- **Keep existing pills compatible.** State lives in the item's modData (keys `JXP_*` in `JXP.KEY_*`). Never rename or reinterpret an existing key. A new key must treat "missing" as the old behavior, because pills created by older versions do not have it. The same goes for sandbox option names: renaming one resets the servers' settings.
- **Only the owner takes a pill**, checked by Steam ID, username and character ID together. A new character after death must not be able to take the old one's pills.
- **Never give XP to a skill at level 10.** If the rolled skill reached 10, roll another one.
- **Player-facing text goes in the translation files.** Add every new key to **every** language folder in `Translate/` (all languages that ship with the game), at least with the English text if no translation is available. Keep the accents and characters each language already uses.
- **The dedicated server does not load the mod's `IGUI_` translations.** The server never builds player-facing text: it sends a command with a message code and arguments, and the client translates it (`JXP.message`, `JXP.MESSAGES`). Keep it that way.
- Guard engine functions that may not exist in every context, such as `sendAddItemsToContainer` and `sendRemoveItemsFromContainer` (only under `isServer()`), and wrap risky engine calls in `pcall`.
- Code comments are in Portuguese, without accents, like the existing code. Keep them short and about *why*.
- The game runs Kahlua, which implements Lua 5.1. Avoid features from later Lua versions (`goto`, integer division `//`, bitwise operators).
- Use vanilla item IDs, perk IDs and API calls only after checking that they exist in the game install. Perk IDs differ from the display names: Carpentry is `Woodwork`, First Aid is `Doctor`, Sneaking is `Sneak`, Lightfooted is `Lightfoot`.

## Testing

There is no automated test suite. Before handing a change over:

1. **Syntax:** parse every changed `.lua` file with a Lua 5.1 parser (`luac5.1 -p file.lua`, or any Lua runtime's `load`). Validate every changed `.json` file.
2. **Singleplayer** (the maintainer runs it with `-debug`, which the mod requires in SP):
   - Items, sandbox options and translations load only when the game starts: restart the game after changing them. Lua changes load when a save is loaded.
   - After loading, grep `~/Zomboid/console.txt` for `FileNotFoundException`, `JoiasXP`, `JewelryForXP` and Lua errors.
3. **Multiplayer:** the maintainer tests on their own server after uploading to the Workshop. Things to check there: ownership against another account, XP sync, messages arriving from the server, and large batches (click spam, full inventory).

Always tell the maintainer exactly what was verified (syntax, simulated logic) and what still needs an in-game test.
