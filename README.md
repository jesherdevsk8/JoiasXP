# Jewelry for XP (Joias por XP)

Mod for **Project Zomboid Build 42**: trade jewelry looted from zombies for XP Pills. Light, vanilla-style, made for **multiplayer** (server-authoritative). In singleplayer it only runs with the game in `-debug`, for testing.

> Português mais abaixo.

## Features

- **Trade the selection**: right-click one or several pieces of jewelry → "Trade selected jewelry for N XP Pill(s)". There is also "Trade all jewelry in inventory". Jewelry in bags is moved to the main inventory first (vanilla transfer).
- **Points**: gem = 3, gold = 2, silver = 1. Each pill costs 6 points (2 gem, 3 gold or 6 silver pieces) and gives 25 XP by default; both are set in the sandbox (XP can also be a percent of the next level). Leftover jewelry stays with you. Worn or favorited jewelry is never traded.
- **Rolled skill**: each pill gets a random skill with weight (10 - level)^2: level 0 = 100, level 5 = 25, level 9 = 1, level 10 = never. The sandbox exponent makes it closer to "always the lowest". If that skill is already 10 when you take it, another one is rolled.
- **Owner only**: the pill is bound to the account (Steam ID + username) and the character who traded. Nobody else can take it, and a new character after death can't either.
- **Take the pill**: ~3s vanilla progress bar. Each pill drinks a 0.02 L sip (1 L = 50 pills) of water, sparkling water, soda or juice (opened) from any container in the inventory, bags included. The sip is drunk the vanilla way at the end of the bar and quenches a little thirst (0.01 per pill with water). With auto-drink on and plain water, the game handles thirst instead; soda and juice always quench it. With nothing to drink in the inventory, the character grabs a drink from a nearby container (fridge, counter, floor), takes the pills and puts it back (vanilla "return to original container"; Disorganized doesn't put it back). "Take all" only queues as many pills as the drinks cover.
- **Built for huge amounts**: each bar handles a batch (50 jewels / 25 pills, one network packet per batch) and grows only a little (25 pills ≈ 5.4s). One click queues at most 10 batches (500 jewels / 250 pills); the rest waits for another click. The server cuts any larger list, even from a modified client.
- **Instant warnings**: every rule is checked on click and the character says why it can't. The bar only starts if everything is OK; the server checks again at the end.
- **Hover summary**: skill, owner and the water requirement, in each player's own language.
- **Extra drop**: small chance (sandbox, default 2%) of a zombie carrying an extra piece of jewelry.

Languages: every language that ships with the game.

Current version: **1.0.0** - see [CHANGELOG.md](CHANGELOG.md).

## Repository layout

This repository **is** the Workshop upload folder. The real folder is `~/Zomboid/Workshop/JoiasXP`; `~/github/JoiasXP` is a symlink to it. Never make the folder the game reads a symlink: PZ does not load `media/scripts/*.txt` through one, and the XP Pill item disappears.

```
JoiasXP/
├── workshop.txt          # Workshop title, description, tags
├── preview.png           # Workshop image (256x256)
├── art/poster.svg        # source of preview.png and poster.png
└── Contents/mods/JoiasXP/
    ├── mod.info
    ├── poster.png
    ├── common/
    └── 42/
        ├── mod.info
        ├── poster.png
        └── media/
            ├── sandbox-options.txt
            ├── scripts/JoiasXP.txt                 # XP Pill item
            ├── textures/Item_JXP_XPPill.png        # XP Pill icon (32x32)
            └── lua/
                ├── shared/JoiasXP_Shared.lua        # rules (client + server)
                ├── shared/TimedActions/JXP_Actions.lua  # trade / pill bars, complete() on server
                ├── server/JoiasXP_Server.lua        # trade, pill XP, extra drop
                ├── client/JoiasXP_Client.lua        # context menu and warnings
                ├── client/JoiasXP_Tooltip.lua       # hover summary
                └── shared/Translate/<LANG>/         # texts
```

## Art

`preview.png` (256x256) and both `poster.png` (512x512) are rendered from `art/poster.svg` (font: DejaVu Sans). Example with resvg:

```
resvg -w 512 art/poster.svg Contents/mods/JoiasXP/poster.png
resvg -w 512 art/poster.svg Contents/mods/JoiasXP/42/poster.png
resvg -w 256 art/poster.svg preview.png
```

The XP Pill icon, `Contents/mods/JoiasXP/42/media/textures/Item_JXP_XPPill.png`, is edited directly: 32x32 RGBA pixel art with a transparent background. The item has no 3D model, so the game also draws this icon on the floor.

## To do before release

- [ ] Test in SP with `-debug`: trade one / several / all, leftovers, worn jewelry, no water, all skills 10.
- [ ] Test on the dedicated server with two players: the selected jewelry ids (`JXP_TradeAction.itemIds`) reach the server; player B can't take player A's pill; XP sync; Strength/Fitness levels; full inventory; click spam.
- [x] First Workshop upload: item `3858517271`.

## Server setup

In `zomboid.ini` (with the server stopped):

```
Mods=JewelryForXP
WorkshopItems=3858517271
```

Keep any other mods already in both lines, separated by `;`. Sandbox options are under "Jewelry for XP".

## License

[MIT](LICENSE). Project Zomboid and its assets belong to The Indie Stone; this license covers only this mod's own files.

---

# Joias por XP (PT-BR)

Mod para **Project Zomboid Build 42**: troque joias de zumbis por Pílulas de XP. Leve, estilo vanilla, feito para **multiplayer** (o servidor decide tudo). No solo só funciona com o jogo em `-debug`, para testar.

- **Trocar a seleção:** botão direito em uma ou várias joias → "Trocar joias selecionadas por N Pílula(s) de XP". Também tem "Trocar todas as joias do inventário".
- **Pontos:** pedra preciosa = 3, ouro = 2, prata = 1. Cada pílula custa 6 pontos (2 joias com pedra, 3 de ouro ou 6 de prata) e dá 25 de XP (padrão; os dois são ajustáveis no sandbox, e o XP também pode ser uma porcentagem do próximo nível). O que sobrar fica com você. Joias vestidas ou favoritadas não entram.
- **Habilidade sorteada**, com mais chance para as mais baixas. Se ela já estiver no 10 na hora de tomar, sorteia outra.
- **Só o dono toma:** a pílula fica presa à conta (Steam) e ao personagem que trocou. Morreu, perdeu.
- **Tomar:** ~3s de barra; cada pílula gasta um gole de 0,02 L (1 L = 50 pílulas) de água, refrigerante ou suco (aberto) do inventário, e o gole mata um pouquinho da sede no fim da barra, como no vanilla (com o beber automático ligado e água pura, quem mata a sede é o jogo; refrigerante e suco sempre matam). Sem bebida no inventário, o personagem pega uma de um recipiente por perto (geladeira, balcão, chão), toma e devolve no lugar. "Tomar todas" só põe na fila as pílulas que a bebida cobre.
- **Quantidades absurdas:** cada barra processa um lote (50 joias / 25 pílulas, um pacote de rede por lote) e o tempo cresce pouco (25 pílulas ≈ 5,4s). Cada clique enfileira no máximo 10 lotes (500 joias / 250 pílulas); o servidor corta qualquer lista maior.
- **Aviso na hora:** tudo é conferido no clique; a barra só começa se estiver tudo certo, e o servidor confere de novo no fim.
- **Resumo** ao passar o mouse na pílula: habilidade, dono e a água.

## Autor

Swamp Loco

## Licença

[MIT](LICENSE).
