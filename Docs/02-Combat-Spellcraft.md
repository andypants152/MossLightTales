# Combat & Spellcraft — the Deliberate Spell-Slinger

Combat is aimed, mid-paced, and readable. Fewer enemies than an arcade game, each one a small
puzzle of positioning and element choice. The player should feel like a *wizard placing magic in
the world*, not a turret.

## Core Casting Model

- **Loadout:** 3 active spells + 1 signature (long-cooldown, build-defining) per expedition.
- **Aimed casts:** every spell is aimed (direction or ground-target). No auto-targeting,
  no auto-casting.
- **Cooldowns, not mana:** short per-spell cooldowns keep a rhythm of cast → move → cast.
  No resource starvation; the limiter is timing and aim.
- **Dodge-step:** a short, committal reposition. Not an i-frame spam tool.

## Mosslight: light that lingers

The signature system. Every spell leaves **linger** — a glowing residue on the ground/surfaces
where it landed, fading over ~10–20 seconds. Linger is shared fuel for combat and exploration:

- **Combat:** standing in your own linger slightly hastens cooldowns; some spells detonate or
  transform linger (cast frost onto flame-linger → a steam burst).
- **Traversal:** enough linger on a mossable surface makes moss **bloom** — a persistent
  platform, bridge, grip-wall, or soft landing.
- **Discovery:** linger reveals what darkness hides — glyphs, false walls, shy creatures that
  only approach lit moss. Fighting in a room literally illuminates its secrets.

Design intent: the player's trail of light is both their combat engine and their exploration
history. A hard fight leaves a grove glowing — and sometimes a doorway visible.

## Elements × Environment

Every element does double duty. First-pass set:

| Element | In combat | In the world |
|---|---|---|
| **Ember** | burn damage over time, panics packs | torch dark places, burn brambles, warm frozen springs |
| **Frost** | slow, brittle-shatter combos | freeze water paths, still gusts, preserve delicate Forage |
| **Verdant** | grasping roots, self-heal over moss | grow bridges/ladders instantly from bloomed moss |
| **Gale** | knockback, projectile deflection | scatter spore clouds, carry the Mossling to high ledges |
| **Gloam** *(rare)* | anti-magic, unravels wards | dim your own light to pass what light angers |

Element interactions (frost + ember = steam veil, gale + ember = firestorm, verdant + frost =
thornglass) apply to *linger on the ground*, not just enemy states — combos are placed, not proc'd.

## Relics (how loot shapes combat)

Relics don't add raw stats; they **bend spell behavior**: "Ember linger lasts twice as long,"
"your dodge-step leaves a frost trail," "signature cooldown resets when moss blooms." Two or
three Relic slots. Builds are sentences, not spreadsheets.

## Enemies & Bosses

- Enemies are **light-reactive**: some flee linger, some feed on it, some only become corporeal
  inside it. Reading a room means reading its relationship to light.
- Dungeon bosses are *keepers* of a place, each built around one environment-interaction rule
  taught by their zone (the Bramble Warden must be burned out of regrowing cover; the Drowned
  Archivist fights over water you can freeze).
- Defeated keepers aren't slain — they're *re-lit*, becoming dormant friendly landmarks that
  slightly change their zone. Fits the cozy tone; enables revisits.

## Open Questions

- Input feel: mouse-aim vs. twin-stick vs. lock-assist on gamepad — prototype all three;
  touch is the hard case (see platform question in [00-Vision](00-Vision.md)).
- Linger performance budget: persistent decals + dynamic lights are the first thing to
  prototype in the custom Metal renderer ([00-Vision](00-Vision.md)).
- Is 3+1 spells too few for buildcrafting appetite? Counterweight: Relics multiply behaviors.
