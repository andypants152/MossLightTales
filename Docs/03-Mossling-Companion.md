# The Mossling Companion — Care Is Power

The Mossling is not a cosmetic pet and not a damage bot. It is the game's **exploration system**:
a living dowsing rod whose abilities come from how you care for it. If the wizard's power grows
by research and Relics, the Mossling's grows by breakfast.

## The Sense System

Mosslings perceive what wizards cannot. Each Mossling has a small set of **senses** with
strengths that drift over time:

- **Sporesense** — fungal-hidden doors, mushroom rings, rot-sealed caches
- **Stonesense** — buried ruins, hollow walls, submerged riverstone caches
- **Wispsense** — shy creatures, ghost-lights, things that only visit lit moss
- **Sweetsense** — rare Forage, honey-hollows, seasonal blooms
- **Hushsense** *(rare)* — Gloam-touched secrets, places light angers

In the field, the Mossling *behaves* rather than beeps: ears up, a trill, tugging toward the
verge, refusing to enter a clearing. Reading your Mossling is a learned skill — the UI never
draws a line to the secret.

## What shapes the senses

1. **Diet (primary, chosen):** the snack packed at the Hearth biases senses for that expedition;
   long-term diet shifts baseline strengths. Feeding is *build selection*, but it reads as care.
2. **Experience (earned):** biomes visited, keepers re-lit, secrets found together. A Mossling
   that has been places knows things.
3. **Mood (tended):** rest, play, and grooming at the Hearthgrove set mood. A delighted Mossling
   senses farther; a neglected one still loves you, but naps on the job. Mood never punishes —
   it only adds sparkle when high.

## Growth & Evolution

Mosslings **drift** rather than level: palette, silhouette details (caps, fronds, pebbles), and
idle behaviors change with sustained diet and biomes — a river-fed Mossling grows sleek and
blue-green; a ruin-explorer picks up tiny glowing runes in its moss. Evolution is a portrait of
your shared history, visible at a glance. No numbers on the pet.

Milestone bonds (found N secrets together, survived a keeper) unlock **knacks** — small active
helps: digging up buried caches, squeezing through warrens to pull levers, carrying one extra
satchel item, glowing as a lantern in Gloam places.

## In Combat

Support only, never a turret:

- Distracts one enemy on command (short cooldown).
- Drags a downed wizard back to the trailhead shrine (the "gentle death" in
  [01-CoreLoop](01-CoreLoop.md) is the Mossling's doing — sell it in animation).
- Panics believably during keeper fights unless its bond is high — bond as visible courage.

## Relationship to the Mosslings app

The care verbs here (feed, groom, play, rest) deliberately mirror the iOS app's caretaking, so a
player of either game already knows how to love a Mossling in the other. An app-adopted Mossling
can visit as your companion, and Forage flows home as Care Parcels — see
[05-App-Connection](05-App-Connection.md). Players without the app get a starter Mossling with a
full life here; nothing is reserved for app owners.

## Open Questions

- One Mossling at a time, or a small roost at the Hearthgrove with one picked per expedition?
  A roost is warmer and mirrors the app, but risks turning companions into loadout slots.
- How legible should sense behaviors be? Too subtle frustrates; too clear becomes a minimap ping.
  Needs playtesting with real animation.
- Can a Mossling's knack ever trivialize a puzzle designed for spells? Guardrail: knacks open
  *caches*, spells open *paths*.
