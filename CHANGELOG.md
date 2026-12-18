# Changelog

Versions follow `MAJOR.MINOR.PATCH`: fixes bump PATCH (1.0.1), new features bump MINOR (1.1.0).
Update `version`/`modversion` in both `mod.info` files on every release.

## Planned

- Own XP Pill icon (currently the vanilla Caffeine Pills icon and model, so both look alike in the inventory). Draw it in `art/` as SVG, export a 32x32 `media/textures/Item_JXP_XPPill.png` and point `Icon` in `scripts/JoiasXP.txt` to it.

## 1.0.0 - 2026-12-18

First public release.

- XP Pill item; trade one, several or all pieces of jewelry for pills (gem 3, gold 2, silver 1 points).
- Pill skill rolled with weight (10 - level)^k: lowest skills much more likely, level 10 never drops.
- Pill bound to the account (Steam ID + username) and the character who traded; lost on death.
- ~3s vanilla progress bar to take a pill; each pill drinks a sip of water, soda or juice.
- Grabs a drink from a nearby container when the inventory has none, and puts it back.
- Instant warnings on click; server re-checks everything at the end (server-authoritative in MP).
- Batches with hard limits (50 jewels / 25 pills per bar, 10 bars per click), one network packet per batch.
- Hover summary with skill and owner.
- Small extra jewelry drop from zombies.
- Sandbox options: points per pill, XP mode/amount, low-skill bias, bonus/excluded skills, extra drop.
- Translations for every language that ships with the game.
