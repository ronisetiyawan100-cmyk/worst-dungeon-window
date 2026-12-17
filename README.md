<p align="center"><img src="docs/banner.svg" alt="Worst Dungeon Window banner" width="100%"></p>

# 🪟⚔️ Worst Dungeon Window

> **The worst dungeon, the unluckiest heroes.**

An **idle RPG that lives in a tiny transparent window on your desktop**. Your party fights, loots, and levels up in the corner of your screen — on top of your work — while you do something else. Switch to fullscreen whenever you want to actually play.

[![Godot](https://img.shields.io/badge/Godot-4.x-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![itch.io](https://img.shields.io/badge/itch.io-play%20the%20demo-fa5c5c?logo=itchdotio&logoColor=white)](https://ironwitch.itch.io/worst-dungeon-window)

## 🎮 Play

- **Browser demo (itch.io):** https://ironwitch.itch.io/worst-dungeon-window
- **From source:** see [Run from source](#-run-from-source) below.

## ✨ Features

- **Two modes, one save** — 🪟 **Mini/Taskbar mode**: a small, borderless, transparent, always-on-top window; heroes battle right on your work screen. 🖥️ **Fullscreen mode**: the full game — party, inventory, shop. Switch any time with the **MINI/FULL** button or the **M** key, no progress lost.
- **12 heroes, 6 roles** — Tank, Healer, Support, Assassin, Archer, Mage (2 per role), each with an auto-cast skill: Shield Wall, Taunt, Patch Up, Off-Key Song, Backstab, Double Cut, Rain of Arrows, Piercing Bolt, Fireball Mess, Bad Luck Curse, Perfect Form, Spear Spin.
- **Idle auto-battles** — melee heroes dash in and strike, ranged heroes shoot from the back line, fallen heroes are replaced, and a wiped party revives and keeps going.
- **10 Acts × 10 floors = 100 floors** — each Act is a biome with its own monster family and boss: Meadow (Slimes → Mega Slime), Desert (Scorpions → Mega Scorpion), Swamp (Frogs → Mega Toad), and beyond, up to the Castle.
- **50+ items** across Common → Legendary rarity, XP potions, hero levels up to 100, party slots you unlock with gold.
- **Dark-comedy flavor everywhere** — Window Slime, Bread Mold, Toilet Ghost, the Worst Landlord. Every item has flavor text.
- **Fully data-driven** — heroes, monsters, items, floors, acts, and lore all live in JSON under [`data/`](data/), so balancing and new content don't need code changes.
- Pixel-art sprites (32×32), framed UI windows (STATUS / HERO / MAP / SHOP), and a battle strip with gold, kills, and a combat log.

## 🕹️ How to play

1. Your party auto-battles on its own — you mostly watch the gold roll in.
2. Spend gold in **HEROES** to recruit new heroes and unlock party slots 4 and 5.
3. Buy gear and XP potions in **SHOP**; check what you own in **BAG**.
4. Clear floors to descend; every 10th floor is a **boss**.
5. Press **MINI** (or **M**) to shrink the game into a transparent strip over your desktop, and **FULL** to come back.

### Controls

| Input | Action |
|---|---|
| Mouse | Buttons & panels (BAG / HEROES / SHOP / MINI) |
| `M` | Toggle Mini ⇄ Fullscreen |
| `F5` (in Godot editor) | Run the game |

## 🚀 Run from source

1. Install [Godot 4.x](https://godotengine.org/download) (GL Compatibility renderer; developed with Godot 4.7).
2. Clone this repo:
   ```bash
   git clone https://github.com/ronisetiyawan100-cmyk/worst-dungeon-window.git
   ```
3. Open `project.godot` in Godot and press **F5** (main scene: `scenes/main.tscn`, viewport 480×270).

> **Note:** this repo currently contains the game code and data. Binary art assets are being added; until then some sprites may show as placeholders.

## 🗺️ Roadmap

- [ ] Upload full pixel-art asset set (sprites, UI skin, act backgrounds/maps)
- [ ] Sound effects & music from the audio design doc
- [ ] Public itch.io release (Windows + web builds)
- [ ] More Acts fully populated (monsters, bosses, lore)
- [ ] Steam release if the demo finds its audience

## 🤝 Contributing

Issues and pull requests are welcome — balance tweaks, new monster/item ideas (JSON in `data/`), and bug reports especially. Please keep the tone dark-comedy and all in-game text in English. See [CONTRIBUTING.md](CONTRIBUTING.md).

## 📄 License

MIT — see [LICENSE](LICENSE). Made with [Godot Engine](https://godotengine.org) (MIT).
