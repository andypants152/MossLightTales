# Mosslings App Connection — Two Games, Zero Dependency

Mosslight Tales and the Mosslings iOS app share a universe and, optionally, a household of
Mosslings. The link's job is to make each game feel *warmer* when you play the other — never to
gate content, never to pressure a purchase, never to punish playing just one.

## The Optionality Guarantee (hard rules)

- Mosslight Tales grants a **starter Mossling** with a complete companion life; no app required.
- The Mosslings app receives occasional parcels from a **wandering wizard NPC** even with no
  game link — app-only players already know the character who *is* the player in Mosslight Tales.
- Nothing purchasable moves across the link in either direction. No timers, no daily-link bonuses,
  no FOMO mechanics.
- Everything the link grants is **flavor and small comfort**, never combat power or exclusive content.
- The Mac game's iPhone **companion app** (second screen; see [00-Vision](00-Vision.md)) is a
  separate surface too: it manages the game — satchel, museum, your in-game companion — and never
  handles care for Mosslings adopted in the Mosslings app.

## Link Mechanism 1: Care Parcels (loot → care gifts)

**Game → app:** surplus Forage ([04-Loot-Economy](04-Loot-Economy.md)) is bundled at the
Hearthgrove post into a Care Parcel — it arrives in the Mosslings app as care items/treats from
"your wizard," with a note naming where it was gathered ("riverstones from the Drowned Archive").

**App → game:** well-cared app Mosslings occasionally send **Charms** back — small hub comforts
(a decoration for the roost, a one-expedition snack, a mood boost for the companion). Charms are
thank-you notes, not buffs.

## Link Mechanism 2: Companion Carry-Over

A Mossling adopted in the iOS app can *visit* Mosslight Tales as the player's companion:

- Carries over: name, palette/appearance, personality quirks — mapped onto starting **sense
  biases** ([03-Mossling-Companion](03-Mossling-Companion.md)): a curious app-Mossling arrives
  wispsense-leaning; a hungry one, sweetsense-leaning.
- Progression stays local to each game (senses/knacks grow here; care levels grow there), but
  appearance drift can sync back so the app Mossling shows souvenirs of its adventures.
- Framed as *visiting*, not transferring — the Mossling belongs to the player's household,
  not to either app.

## Technical Sketch

- **Primary: shared iCloud.** Both apps are same-developer Apple apps; a shared CloudKit
  container (or App Group locally) syncs a small `Household` record: Mossling identities
  (name, appearance genome, personality), pending Care Parcels, pending Charms. Zero-friction
  for same-Apple-ID players.
- **Fallback: transfer codes.** Short human-readable codes (parcel codes, visit codes) for
  cross-account or offline cases. Codes encode a compact payload, redeemable once.
- Payloads stay tiny and additive-only, so version skew between the two apps degrades to
  "parcel arrives with default contents," never breakage.
- Neither app ever *requires* the network for its own loop; link features queue offline.

## Why this link is safe to build late

Everything above touches the game only at two seams: the Hearthgrove post (parcels out, charms in)
and companion creation (identity in, appearance-drift out). The game should be built fully
standalone first; the link is an endgame-of-development feature, not a foundation risk.

## Open Questions

- Appearance-genome format shared by both apps — needs a joint spec with the Mosslings codebase
  before either side ships drift-sync.
- Can two players in one household gift parcels to each other's Mosslings? (Charming; adds
  account complexity.)
- Does the wandering wizard NPC in the app ever reference the player's actual expedition history
  when linked? (High delight, low cost — likely yes.)
