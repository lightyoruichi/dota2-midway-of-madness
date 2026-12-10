# Known bugs that change picks (Valve Dota2-Gameplay tracker, open as of 2026-12-09; Dec 7 + Dec 10 patch fixes marked)

Warn the user when a pick hits one of these. Check github.com/ValveSoftware/Dota2-Gameplay for fixes before treating as current.

## Match-crashing (can end the run for all 4)
- **Venomancer Noxious Plague / Spiteblood Gland on huge creep packs** → client/server crash, auto-loss. Repeated in #37882, #37921, #37939 (R13 3-3 holdout), #37859, #37862. Worse with Frostburn Skull. Advice: avoid Spiteblood Gland until fixed; don't cast Noxious Plague into the R13 holdout swarm.
- **Venomancer (Spiteblood/Noxious Plague) + Largo Croak of Genius** on big packs → crash (#37944). Flag this pairing.
- **Dark Seer illusion-on-cast souvenir** → suspected crashes (#37899, 1 source).
- **Necronomicon + damage augment, then activate** → crash (Hoodwink, #37956, 2 reports).

## Souvenirs/augments not working as written
- **Void Spirit Aether Echoes**: Dec 7 patch fixed Dissimilate not interacting with souvenirs. Astral Step "only 1 remnant" (#37787) not confirmed fixed; re-check before downgrading.
- **Techies Reactive Tazer + attack-rate augment**: increases the interval (60% → 1.0s becomes 1.6s). Don't stack attack-rate augments on it (#37799).
- **Largo + Voodoo Staff**: offered but never triggers (#37960). Skip on Largo.
- **Boots of Bearing**: disassembling and rebuilding loses its augment slots (#37790). Don't disassemble.
- **Vambrace tooltip**: really +10 all stats +5 chosen stat, not 25 (#37952).

## Other
- Hoodwink Sharpshooter knockback can push heroes out of the map → stage can't end (#37810).
- Marci Rebound/Q can get stuck (#37811, #37946).
- FIXED Dec 7: "no lives bought" achievement required all 4 players; 1M damage achievement ignored Cogliacci damage. Auto-bought lives still count as bought.
- Server-side exploit report: players selling teammates' items (#37924). Pubs: watch your inventory.

## Fixed in Dec 7 patch (steamdb.info/patchnotes/27217480)
Eldritch augments now apply from the backpack · Explosive Mines and Nightsilver Glaive augments no longer inverted · Phoenix Ash refills mana/cooldowns and no longer triggers on Roshan's backstage throw · Item Base/Active Stats augments now work on Dagon, Necronomicon, Unwavering Condition etc. · heroes held by Primal Beast/Roshan at round end no longer deleted · can't double-buy a combine-locked recipe · Lich Hypothermia no longer pushes players out · "several crashes" (Venomancer crash not named: still flag it).
