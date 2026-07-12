# Mosslight Tales — Vision

A 2.5D pixel-art action looter about being a wizard in a world that glows back.
Set in the same universe as the Mosslings iOS app; connected to it, dependent on nothing.

## The Fantasy

You are a wandering wizard whose magic is **Mosslight** — living light. Where your spells
linger, moss blooms. The world visibly remembers where you've been: paths you've lit stay lit,
groves you've fought in flower, ruins you've explored keep a soft green trace of your passage.
At your side is a **Mossling**, a small native creature that senses what you cannot.

## Design Pillars

1. **The world responds to light.** Every spell is also a tool. Combat, traversal, and secret-finding
   share one verb set (see [02-Combat-Spellcraft](02-Combat-Spellcraft.md)). If a mechanic only
   works in combat, it's probably wrong for this game.
2. **Care is power.** The Mossling companion is the exploration system, and its abilities grow from
   how you care for it — not from a skill tree (see [03-Mossling-Companion](03-Mossling-Companion.md)).
3. **Loot is scarce and storied.** Every item you carry home is a decision, most have a story, and
   all of them feed something you love: your build, your home, your museum, or your Mossling
   (see [04-Loot-Economy](04-Loot-Economy.md)).
4. **Cozy base, exciting frontier.** The Hearthgrove is warm, safe, and slowly grows with you.
   Expeditions are tense, mysterious, and full of things the map doesn't show
   (see [01-CoreLoop](01-CoreLoop.md)).
5. **Two games, zero dependency.** Mosslight Tales and the Mosslings app each stand fully alone;
   linking them adds warmth, never content gates (see [05-App-Connection](05-App-Connection.md)).

## Anti-Goals

- **Not a Diablo clone.** No loot firehose, no item-level treadmill, no six-affix rares filling
  the screen. Fewer, meaningful items.
- **Not a survivors-like.** No auto-casting, no horde-density-as-content. Combat is aimed,
  deliberate, and readable.
- **Not a gacha bridge.** The app connection never involves purchases, timers, or FOMO pressure
  in either direction.
- **Not procedurally hollow.** Zones are handcrafted. Secrets are authored, not rolled.

## Tone & Art Direction

- Modern pixel-art characters over 3D environments, HD-2D adjacent but with its own identity:
  softer, mossier, bioluminescent rather than golden-hour.
- Dynamic lighting is a gameplay surface, not just mood — Mosslight glow literally marks player
  history and reveals secrets.
- Charm over grimness. Danger reads as "deep woods at night," not "horror."

## Decisions

- **Engine: custom Metal.** A hand-built Swift + Metal renderer, so this Xcode project is the
  game's real home rather than a placeholder. Why: total control over the game's one
  non-negotiable visual — the Mosslight linger/bloom system (persistent light history over 3D
  environments with pixel-art sprites) — plus no engine-runtime tax and a first-class Apple
  toolchain. The cost is honest: we build our own tooling (scene/zone editor, sprite pipeline,
  debugging) and commit to the Apple ecosystem; ports elsewhere would mean a renderer rewrite.
  First milestone should be a *look prototype*: one lit 3D diorama, one pixel-art wizard,
  linger that blooms moss.

- **Platforms: Mac-first, with an iPhone companion app.** The game ships on macOS (mouse/gamepad
  aimed spellcasting). A separate, lightweight iPhone app is an optional second screen — the
  wizard's satchel and field journal: inventory triage, museum browsing, touch care for your
  in-game companion, and *discrete* controls (spell deck, Mossling commands). Movement/aim never
  lives on touch; network latency and glass sticks make it wrong for deliberate casting. The
  companion app is exactly that and no more: it does **not** merge with the Mosslings app, and
  caring for Mosslings adopted there stays there. Same optionality rule as the app link — fully
  playable with zero phones in the room; second-screen moments belong to Hearth phase and calm
  exploration, never mid-combat. Technical shape: shared `MosslightCore` Swift package across
  the Mac game target and a SwiftUI companion target; Network.framework + Bonjour for the live
  local link; the CloudKit household record from [05-App-Connection](05-App-Connection.md)
  doubles as the away-from-Mac async layer.

## Open Questions

- **Scope of first playable.** Suggested: one biome, one dungeon, three spells — wizard and
  world only, enough to feel the loop once. **Mossling systems are deferred** (decided
  2026-07-12): the companion and the app link wait until the core tale stands on its own.
  Their design stays in [03-Mossling-Companion](03-Mossling-Companion.md) and
  [05-App-Connection](05-App-Connection.md), but nothing near-term implements them.
