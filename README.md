# Lanternfall

A real-time pixel dungeon crawler for Android phones, made with Godot 4.
Your lantern is your life: its light shrinks over time, and enemies are
easier to hurt inside it.

**Where we are:** playable prototype. The Warden walks through four dark
forest levels full of zombie wizards, then fights Archmage Mossrot.

![A forest level](docs/screenshots/forest-level.png)

- [How to try the game](docs/HOW_TO_PLAY.md) on an Android phone or a Windows PC
- [Art packs to consider](docs/ART_PACKS.md)
- Design doc: https://claude.ai/artifact/Udcq3AA8S6Q14tL49pnrYU

## For whoever edits the code

- Engine: Godot 4.8, "Compatibility" renderer (works on older Android phones).
- Screen: 640x360 game pixels, scaled up crisply; landscape.
- `art/` holds the pixel art as PNG files. The placeholder art is made by
  `python3 tools/make_art.py`; bought art can simply replace the PNGs.
- `scripts/` holds all the game code. Everything is built in code, so there
  are almost no scene files to break.
- `scripts/game.gd` holds the shared rules (damage, light, random seed).
- Co-op ready habits (see design doc): the hero only obeys `HeroCommand`s,
  the game keeps a list of heroes, randomness comes from one seed, and
  enemy health/damage go through multipliers.
- `tests/smoke_test.tscn` lets a bot play for 90 seconds. Every change is
  checked by it automatically on GitHub, then built into an Android app and
  a Windows game (see `.github/workflows/build.yml`).
