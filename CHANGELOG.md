# Changelog

Versions follow `MAJOR.MINOR.PATCH`: fixes bump PATCH (1.0.1), new features bump MINOR (1.1.0).
Update `version`/`modversion` in both `mod.info` files on every release.

## Planned

- Trade more valuables (next MINOR release): loose gems (`Base.Amethyst`, `Diamond`, `Emerald`, `Ruby`, `Sapphire`), gold and silver coins (`GoldCoin`, `SilverCoin`), gold and silver bars (`GoldBar`, `SmallGoldBar`, `SilverBar`, `SmallSilverBar`) and gold watches (`WristWatch_Left_ClassicGold`, `WristWatch_Right_ClassicGold`). Today `JXP.jewelValueOfType` only counts items whose name starts with a jewelry prefix (`Ring_`, `Necklace`, ...). Decide the points for each, and update the texts that say "gem = 3, gold = 2, silver = 1".
- Max level from pills (next MINOR release): sandbox option, default 7. A skill at or above it gets no XP from pills and is left out of the roll (like level 10 today), so the last levels only come from playing. Add the option text to every language.

## 1.1.0 - 2026-12-19

### Added

- Own XP Pill icon: a green and white "XP" capsule, in the inventory and on the floor (it replaces the vanilla Caffeine Pills icon and bottle model).
- Each pill's sip is drunk the vanilla way at the end of the bar: it quenches a little thirst (0.01 per pill with water, like vanilla's 0.5 per liter) and applies the drink's effects. With auto-drink on and plain water, the game already handles thirst, so that sip only uses up the water, as before; soda and juice still quench thirst.

### Changed

- With nothing to drink in the inventory or nearby, the "Take pill" option is greyed out with the reason in its tooltip, like vanilla options.
- If the drink is gone when the pill bar starts (for example, the borrowed bottle was already put back), the action stops right away with the "need something to drink" message, without the take-pills animation and sound.

## 1.0.0 - 2026-12-18

First public release.

- XP Pill item; trade one, several or all pieces of jewelry for pills (gem 3, gold 2, silver 1 points; 6 points per pill and 25 XP per pill by default, both adjustable in the sandbox).
- Pill skill rolled with weight (10 - level)^k: lowest skills much more likely, level 10 never drops.
- Pill bound to the account (Steam ID + username) and the character who traded; lost on death.
- ~3s vanilla progress bar to take a pill, with the vanilla drinking animation; each pill drinks a 0.02 L sip (1 L = 50 pills) of water, soda or juice, from any fluid container (bottle, jerry can, pot...).
- Grabs a drink from a nearby container or the floor when the inventory has none, and puts it back.
- Progress bar on the item rows while trading or taking pills.
- Instant warnings on click; server re-checks everything at the end (server-authoritative in MP).
- Batches with hard limits (50 jewels / 25 pills per bar, 10 bars per click, so 500 jewels / 250 pills per click), one network packet per batch. The menu shows what one click will trade.
- Hover summary with skill and owner.
- Small extra jewelry drop from zombies.
- Sandbox options: points per pill, XP mode/amount, low-skill bias, bonus/excluded skills, extra drop.
- Translations for every language that ships with the game.
