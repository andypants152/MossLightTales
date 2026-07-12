# Core Gameplay Loop — Hearth → Expedition → Return

The loop is a breath: exhale into the wild, inhale back home. Each full cycle should take
roughly 30–60 minutes and leave both the Hearthgrove and the Mossling visibly changed.

```mermaid
flowchart LR
    A[Hearth phase<br/>upgrade, research,<br/>pack the satchel] --> B[Expedition<br/>explore, fight,<br/>discover secrets]
    B --> C[Return<br/>spend loot,<br/>care for Mossling]
    C --> A
    C -.->|Care Parcels| D[(Mosslings app)]
    D -.->|Charms| A
```

## 1. Hearth phase — the Hearthgrove

A cozy home base (an overgrown wizard's tower in a hollow) that physically grows as you invest
in it: moss spreads, lanterns hang themselves, rooms unfurl from the roots.

What you do here:

- **Research spells** with Glimmer at the study — new spells and upgrades to known ones.
- **Slot Relics** into your loadout (small number of slots; builds change per expedition).
- **Tend the museum** — place Curios; completed shelves grant ambient hub bonuses (never
  combat power — think "the greenhouse now grows a free snack per trip").
- **Prepare your Mossling** — the single most consequential choice. The snack you pack biases
  its senses for the coming expedition (see [03-Mossling-Companion](03-Mossling-Companion.md)):
  a mushroom snack tunes it to fungal-hidden doors, a riverstone snack to submerged caches.
- **Pack the satchel** — pick expedition consumables against limited slots.

Design intent: the Hearth phase is *planning as anticipation*, not chores. Five minutes of
delicious decisions, then out the door.

## 2. Expedition — the wild

A handcrafted zone with three layers:

- **The path** — the legible route toward the zone's **dungeon anchor** (a ruin, warren, or
  hollow with a boss at its heart). A player who only follows the path still gets a complete,
  satisfying adventure.
- **The verge** — everything just off the path: roaming secrets, mini-encounters, forage
  patches, Mossling-sense discoveries. This is where the game actually lives.
- **The buried** — deep secrets requiring specific spells, specific Mossling senses, or
  knowledge from Curios/NPCs. Some are seeded several expeditions before they can be opened.

### The satchel (extraction tension without a roguelite)

Carry capacity is limited and loot types compete for it: Relics, Curios, and Forage all take
slots (Glimmer doesn't — it's absorbed light). Finding more than you can carry is the intended
state. Death is gentle — you wake at the trailhead shrine keeping everything already satchel-locked,
losing only unbanked Glimmer — but *choosing* what fills the satchel is the real stakes:
the rare Relic, the museum Curio, or the armful of Forage your Mossling is nosing at.

Mid-zone **waystones** let you send one satchel slot home per expedition — a scarce pressure valve
that becomes an upgrade path (the Hearthgrove can grow more waystone capacity).

## 3. Return — the inhale

- Bank Glimmer, spend on research and Hearthgrove growth.
- Shelve Curios; their descriptions carry the world's lore (item text is the primary lore channel).
- **Feed and care for the Mossling** — Forage becomes meals, and diet slowly shifts the
  Mossling's senses, mood, and appearance.
- Optionally bundle surplus Forage into a **Care Parcel** for the Mosslings iOS app
  (see [05-App-Connection](05-App-Connection.md)).

## Session shapes this supports

- **Short (20 min):** one verge loop in a known zone, return with Forage. Cozy.
- **Standard (45–60 min):** full expedition to a dungeon anchor.
- **Long (2h+):** chain expeditions chasing a buried secret across zones.

## Open Questions

- Should expeditions have a soft timer (dusk falls, zones get more dangerous but more luminous)
  or stay untimed? Dusk pressure fits the light theme; needs prototyping against "cozy."
- Waystone economy numbers — how scarce before it stops feeling generous?
- Do zones persist state between visits (your moss stays bloomed) fully, partially, or per-story-beat?
  Full persistence is the most thematic but has memory/content costs.
