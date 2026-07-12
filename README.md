# Mosslight Tales

A 2.5D pixel-art action looter set in the Mosslings universe: be a wizard whose magic is living
light, explore a world that glows where you've been, and share your adventures with the Mossling
at your side.

## Design Docs

The game is currently in design. Start with the vision, then read in order:

1. [Vision](Docs/00-Vision.md) — pillars, anti-goals, tone, open engine question
2. [Core Loop](Docs/01-CoreLoop.md) — Hearth → Expedition → Return
3. [Combat & Spellcraft](Docs/02-Combat-Spellcraft.md) — the deliberate spell-slinger and the Mosslight linger system
4. [Mossling Companion](Docs/03-Mossling-Companion.md) — care-driven exploration senses
5. [Loot & Economy](Docs/04-Loot-Economy.md) — Relics, Glimmer, Curios, Forage
6. [App Connection](Docs/05-App-Connection.md) — optional bridge to the Mosslings iOS app

## Status

- Prototyping on a **custom Swift + Metal renderer** in this Xcode project — rationale in
  [Vision](Docs/00-Vision.md). The look prototype (lit diorama, pixel-art wizard, linger that
  blooms moss) is done and has grown into a first-pass **Hearthgrove**: hearth fire, wizard
  tower, lantern path, and waystone circle, all primitive meshes awaiting real art.
- Run it: macOS scheme in Xcode, or see `.claude/skills/run-app/`. WASD to walk, click or
  Space to cast.
