> Grades are pre-Dec 10. Before quoting one, check `game-update.md` / the hero file's "Patch changes since Dec 10" block for that souvenir and its augments.

# Souvenir & augment ratings (Patch 7.42a, data as of 2026-12-09)

How to read this file:
- **WB** = picks in 216 replay-verified winning matches (864 hero runs) from `winning-builds.md` (midwaymadness.org).
- **E%** = picks ÷ winning runs by heroes who can roll it (main+flex pool). Computed from a 146-match / 584-run subsample of the same API. It removes the "16 heroes can roll it" bias.
- **DCP** = in dotacounterpick.com's "best souvenirs to start with" list (rank in brackets). That page uses 6.7M OpenDota runs.
- **(analysis)** = graded from the effect text. Not enough community or pick data.
- **(1 source)** = only one site says it.
- Caveats: this is winning-run data only, so there's no loss baseline. Pick counts follow offer frequency as well as strength. Reddit wasn't reachable (blocked), so its opinions are second-hand via teamsmurf only.
- Grades: **S** = take it on any listed hero, even over your 2nd exclusive. **A** = strong core pick for the listed role. **B** = good if it fits the build. **C** = niche or filler. **D** = avoid / trap.

## Shared souvenirs (59)

### S
- **Aggron's Lucky Tibia**: 25% chance to refresh any cast. #1 shared pick, WB×56 across 16 heroes. Universal, and best on heroes whose big cooldown carries them (Ghostship, Laguna, Assassinate, Gladiators, Noxious Plague, Freezing Field). Marci even sockets its chance augment. Suits: caster, ult-carry, support. Weak only on pure right-click Sniper/Troll.
- **Nishai Totem**: every cast = 350-radius 1.1s stun + 90 dmg; spell kills launch corpses for 100+50% STR AoE + stun. Highest E% (13.8%), WB×28. It's 5–7% of the damage on Axe, Void and Timber. Suits: STR spell-spammers like tank, Timbersaw, Void Spirit, Kunkka, Axe. Stun does nothing on Cogliacci (boss is CC-immune), but the damage and add control stay.
- **Keen Beacon**: every 3 casts drops 2 turrets (40+50% INT per missile, splash). WB×37, E% 7.7. 31% of Techies wins, and 19% of Techies damage comes from it. 6% of Timber and CM damage. Suits: caster, low-cooldown spammers (Techies, Venom, Timber, Gyro, Lina, Hoodwink).
- **Nightsilver Glaive**: attacks bounce 3× (−50% per bounce). WB×37, E% 7.7, 15% of Sniper wins. Turns single-target carries into wave clear. Suits: ranged attack carry (Sniper, Muerta, Gyro, Snapfire, Mirana).
- **Rigwarl's Backplate**: −10% side / −25% rear damage + stacking Quill Spray (up to 400 per hit). WB×30 on only 6 heroes, E% 9.2. Timbersaw DCP #3, Axe 18%, Timber 18%, LC 10%. Suits: tank/frontline (Axe, LC, Timber, Kunkka, Mars, SB).

### A
- **Gatling Core**: +20 AS per attack, up to 10 stacks; moving resets. E% 8.0, Sniper DCP #2, 15% of Muerta wins. Suits: ranged attack carry who can plant (Sniper, Muerta, Mirana). Bad on bosses that force movement.
- **Ultimyr Hellchains**: debuffed enemies share 15% of damage dealt to any bonded one. E% 13.7 (small pool), 18% of CM wins and 6% of CM damage. Suits: DoT/AoE caster (CM, Venom, Invoker, Arc, WR).
- **Slyrak's Heart**: after 20 kills, 15s ranged dragon (+300 range, 50% splash). WB×38 (2nd), but only 8 of 26 picks were D3 in the subsample, so it's weaker at high difficulty. Suits: attack carry, especially melee (Troll, Ursa, Kunkka).
- **Jaw of the Vile**: 18% lifesteal + permanent HP per kill. WB×37. DCP for Gyro #2, Muerta #3 and Troll #2. The safest sustain pick for carries. Suits: attack carry, bruiser.
- **Frostburn Skull**: magic/pure damage stacks Frostbite (3% slow per stack + 10% INT DPS). WB×34, 12 heroes, Dark Seer DCP #3, 15% of Venom wins. Great with multi-hit magic (Ion Shell, Freezing Field, Plague, Chakram). Suits: caster, DoT.
- **Olympian Gauntlets**: 50% on-hit arc lightning (0.35×INT, 6 jumps). WB×33. DCP for Hoodwink #3 and Muerta #1. Suits: INT-scaling attack hybrid (Muerta, Lina, Gyro, Dark Seer, Mirana).
- **Side Gunner**: extra gunner fires your attack every 1.5s. WB×31, Lina DCP #1, 17% of Muerta and 11% of Sniper wins. Suits: ranged carry, attack-hybrid caster.
- **Veil of Avernus**: 20% max-HP barrier, strong dispel and re-barrier every 22s, 80% detonation. WB×29, DCP for Axe #3 and Timber #2, 18% of Largo wins. Suits: tank, support. One of the few dispels for the team's frontline.
- **Trample Claws**: every 350 units moved = 60% attack-damage AoE. WB×27, 19% of Dark Seer wins. Fits the "keep moving" boss meta. Suits: mobile melee/tank, Dark Seer, Hoodwink.
- **King's Pincer**: debuffed enemies explode on death (50+20% all-attr, 400 radius). WB×25 on 6 heroes. 21% of Void wins, 19% of Venom wins, about 8–9% of their damage. Suits: debuff caster (Venom, Void, Mirana, WR, Arc).
- **Flightless Tachi**: stacking bleed of 4% attack per second for 7s. WB×27, 10% of Sniper and 13% of Troll wins. Suits: fast-attacking carry.
- **Explosive Boots**: mine every 1000 units, 200 dmg + stacking −10% magic resistance. WB×21. The magic-res shred helps every caster on armored Cogliacci (analysis). Suits: mobile hero, team magic damage.
- **Shadow Priest's Chasuble**: auto Shadow Wave when an ally in 700 takes 200+ damage (heal 125, +4 armor / −4 enemy armor). DCP for Axe #1 and LC #3. Suits: frontline / support.
- **Yurnero's Katana**: 15% crit (100%+1% per AGI) + Swiftslash every 15s. WB×19. DCP for Kez #1 and Troll #1. Suits: AGI melee carry (Troll, Kez, Ursa, Hoodwink).
- **Old Pebble**: each stage gives +1 armor, +20 base damage, +4 MS and −5% AS, permanently. WB×36 across 14 heroes. Pick early, because value grows with stages left. Suits: melee bruiser, tank.
- **Gorgon's Gem**: base STR→INT, mana becomes an all-damage barrier, 15% spell lifesteal to mana. This is the "Medusa mana-shield" souvenir that made CM a "self-sustaining tank" on Jester (teamsmurf citing Reddit). DCP for CM #2 and Lina #2. Suits: INT caster/support. **Trap on STR tanks.**
- **Staff of the Scion**: auto Arcane Bolt every 1.2s (25+150% INT). CM DCP #1, WB×27. Free damage while kiting. Suits: INT caster/support.
- **Aziyog Scythe**: melee cleave that grows per kill (to 1500, captains count 4×). E% 6.7, 11 of 12 picks at D3. Suits: melee carry (Troll, Kez, Marci, Ursa, LC).
- **Voodoo Staff**: casting your ult = Death Ward (75 pure, 6 bounces) for 7s. Timber DCP #1, 15% of Techies wins. Suits: heroes with a short-cooldown ult (Timber, Techies, Sniper, CM, Dazzle).

### B
- **Strygwyr's Tooth**: 1% max HP per kill + Blood Rite (150 + 10% current HP as pure) every 10s. WB×31, but E% is only 3.8 (anyone can roll it). Suits: tanky caster / bruiser.
- **Skeletal Grimoire**: kills raise skeletons (max 20). Kunkka DCP #2, WB×22. Suits: AoE killers (Kunkka, Gyro, Venom).
- **Axe (souvenir)**: Counter Helix of 50% attack as pure every 5 attacks dealt or taken. WB×21 on 5 heroes. Suits: melee frontline (LC, Timber, Kunkka, Marci).
- **Zaru'Kina Cape**: stacking +6% MS / +3% evasion per attack. Sniper DCP #1 (1 source; Sniper winners take it 7%). Suits: ranged carry.
- **Frogling Bell**: casts and ally buffs summon frogs (team +8% spell amp and 25% attack as magic, MS, heals). CM DCP #3, 13% of Venom wins. Suits: support who buffs allies.
- **Fundamental Threads**: tether to 1 ally, +8% MS, ally gets 60% of your heals and mana. 18% of Largo wins, 9% of CM/Venom. Suits: healer/mana support paired with a carry.
- **Circlet of the Omniscience**: your healing deals 75% as AoE magic. 12% of Largo and 11% of Venom wins. Suits: healer (Largo, Dazzle, Oracle, Venom).
- **Shodo Tanto**: auto-marks the highest-HP enemy: 175% crit + 0.6s AoE stun. Suits: carry vs captains/bosses (Sniper, Troll, WR, Arc).
- **Stormcrafter's Armor**: taking 15%+ max HP in one hit = knockback + nuke (100% of the hit + 300% INT) + 0.4s invulnerability. 11% of Dark Seer wins. Suits: INT frontline/caster.
- **Claszureme Cloak**: 20% chance on damage taken for 1.5s invulnerable phase run (5s cooldown). WB×26 across 14 heroes, but E% only 3.4. Suits: squishy backliner.
- **Lightning General's Hat**: after a cast, next 3 attacks do 10% max mana as AoE. 7% of Lina wins. Suits: high-mana hybrid.
- **Razzil's Midas Tonic**: 2–5 gold per kill. WB×29 (everyone can roll it). Strong in Act 1, dead by Act 3. Take only in the first rooms.
- **Phoenix Ash**: once per stage, on death become a burning sun, then revive full with refreshed abilities. Low pick rate, but a free revive per stage is big at D3 (analysis). Suits: carry the team can't afford to lose.
- **Azwraith's Spear**: 40% on-hit illusions, max 6. E% 9.8 in a tiny pool, 17% of Kez wins. Suits: Kez, Ursa.
- **Nothl Spear**: no mana; spells cost 2× mana value in HP; attacks burn. 16% of Axe wins. Good on low-mana STR melee (Axe, Mars, Troll). **Trap on casters.**
- **Spectral Prowlers / Rizzrak's Saw / Rune Cache**: small samples (4/4/2 picks). Prowlers gives team phase + pure trail, good for melee (analysis). Saw does 100 pure + attributes per cast (Snapfire 10%). Rune Cache's value is random (analysis).

### C
- **Shopkeeper's Favor**: 2 free rerolls per stage. DCP says save rerolls for the last 2 shops, and teams that reroll a lot in Act 1 win 5–6% less, so the value is late only.
- **Fishing Pole**: 20 damage block + dispel per 600 damage taken. 29% of Marci wins, otherwise rare. Melee only.
- **Paragon's Hammer**: +20% pure on attacks, attack allies to heal them. Sniper 7%, Mirana 12%. Niche.
- **Grand Magus Staff**: Curiosity stacks (AoE, duration). 18% of Largo wins, 9% of Muerta. Weak unless spell-dense.
- **Slom Whistle**: 2 raptors that root. E% 2.3 before Dec 17; since then dives hit for 75% STR every 3s, so it's closer to B on STR heroes (analysis).
- **Admiral's Cutlass**: 35 + 150% STR hit with 150% cleave, every 10s (was 13s). Low pick rate before the buff; closer to B on STR melee (analysis). Fine on melee carry.
- **Oyo Malt Draught**: 20% status resistance, MS oscillates. Low value.
- **Gummy Vitamin**: zombies on attack. E% 1.6 but Gyro DCP #1 (1 source; Gyro winners take it about 0%). Contested.
- **Aiushtha's Pendant / Xin's Flame / Loomkeeper's Chausses / Snowball from Cobalt**: under 3% pick rate. Snowball (10% physical amp aura) is decent for Troll's melee stance (analysis).

### D (avoid unless nothing else)
- **Calming Mask**: only works standing still. DCP lists it #2 for Dark Seer, but DCP's own tips say bosses punish standing still, and E% is 1.1%. Trap except for a parked Sniper/CM between waves.
- **Unicycle**: active ride-through, 200 dmg, 0.9%. Gimmick.
- **Chaotic Sacrifice**: a 500-HP golem. 1.0%. Falls off.
- **Ball of Light**: captain-seeking spirits. 1.5%. Low damage.
- **Bright Feather**: unit-target beam scaling on STR, 0 picks. On CM/Dazzle/Oracle the STR scaling is wasted (analysis).

## Best exclusives per hero (pick % in winning runs; DCP order; tier-list.md pair)
- **Axe**: Raging Rotor (45%, DCP #2). Bloody Stew (20%) is the team-heal option. Bloody Banner (16%, tier-list).
- **Crystal Maiden**: Frosty Locket (29%) > Arctic Coat (24%, moving Freezing Field). Chilling Cane was nerfed 4 Dec.
- **Dark Seer**: Pocket Mirror (19%, DCP #1, level-1 Wall) ≈ Damathryx' Belt (19%). Ishkafel's Kaleidoscope (14%).
- **Gyrocopter**: Wingman's Badge (34%) > Napalm Array (27%, about 10% of Gyro damage). Aviator's Radio allows a level-1 ult since 5 Dec.
- **Hoodwink**: Conifer Caltrops (57%, mandatory for clear) > Seed Repeater (35%, DCP #1). Bandit's Net (16%).
- **Kez**: Resonant Uchigatana (33%) > Adept's Talon (25%). Kraw's Old Faithful (level-1 ult).
- **Kunkka**: Captain's Wheel (42%, DCP #1) > Tiny Boat (26%, level-1 ult). Sea Legs (19%).
- **Largo**: Stomping Metronome (41%, still #1 after its 50→30% nerf) > Bottomless Gullet (35%). Swan Song Score (24%).
- **Legion Commander**: Commander's Warhorn (31%) > Stonehall Gauntlet (26%, DCP #1). Bronze Legion Emblem (19%).
- **Lina**: Splintered Bolt (36%) > Smoldering Soul (18%). Dragon Wings (16%) is hyped as "one of the best" (esports.gg) but picked less.
- **Marci**: Tempest Wraps (36%, DCP #1). Springstep Boots (21%). Royal Escort Sash was nerfed 5 Dec.
- **Mirana**: Moonstrider Saddle (29%, DCP #1) > Starcaller's Sight (24%).
- **Muerta**: Deadeye Flintlocks (22%) ≈ Restless Stage (20%) > Veilwalker's Shroud (17%, DCP #2).
- **Snapfire**: Spread Shooter (52%, DCP #1) >> Dragon Shells / Autocannon (19% each).
- **Sniper**: Training Scope (41%, despite a 50→30 per-captain-kill nerf) > Drum Magazine (20%). Flak Bombs 10%.
- **Techies**: Cluster Charge (46%) > Bombastic Ordnance (15%). DCP prefers Spare Coil (1 source).
- **Timbersaw**: Barbed Plate (33%, level-1 ult). Lifeline Chain (9%). Warped Saw (tier-list).
- **Troll Warlord**: Berserker's Kit (19%) > Hypnotic Salts (16%) ≈ Trick Hatchets (13%).
- **Venomancer**: Spiteblood Gland (26%, level-1 Plague) > Miasma Fang (23%). Serpent Locket (13%, DCP #1) helps attack allies.
- **Void Spirit**: Dimensional Blade (26%) ≈ Aether Echoes (24%, level-1 ult).
- **New Dec 10 heroes** (analysis from game files, no data): Dawnbreaker: Gleaming Hammer (team aura, Solar Guardian at L1) > Solar Battery (burst attacker) > Sunward Armor > Pulsar Explosion (wave clear only). Bex & Bogg: Engorger's Orb (ult at L1 + scaling) > Bloated Bilesac (if Cosmic Horrors maxed) > Fertile Wraps > Curse Whistle (only with no other sustain).
- **Chapter 2 heroes** (now unlockable since Dec 10; picks from tier-list.md, analysis): Arc Warden: Attunement Core (no Double penalties). Dazzle: Dezun Charm / Gravedigger's Cloak. Invoker: Tarak's Triune Orb. KotL: Prayer Beads. Mars: Colosseum / Legion Standard. Oracle: Fatespinner's Threads (reflects 300% of reduced damage) / False Prophet's Manuscripts (stacking +15% damage amp per save). Ursa: Bear Scout's Sash / Dirty Claws. Windranger: Bladed Fletchettes (team Windrun aura) / Behemoth's Sinew. Spirit Breaker: Heavy Dice.

## Traps & warnings
- **Gorgon's Gem on STR heroes**: it converts base STR to INT and deletes effective HP scaling.
- **Nothl Spear on casters**: HP-cost spells.
- **Calming Mask, and Gatling Core on bosses that make you move**: both need you to stand still.
- **Razzil's Midas Tonic / Old Pebble late**: value scales with stages remaining. Skip them in Act 3.
- **Slyrak's Heart at D3**: popular overall but under-represented at D3.
- **Nerfed exclusives** (still fine, just less dominant): Training Scope, Stomping Metronome, Chilling Cane, Royal Escort Sash.
- **Level-1-ult souvenirs** (since 5 Dec): Aviator's Radio, Kraw's Old Faithful, Tiny Boat, Springstep Boots, Dragon Shells, Barbed Plate, Aether Echoes. Value these higher early.
- **NPC traps** (DCP): Asmodeal trades (cost a max life), Keeno/Splashy augments (take the gold), Smitty Tune / Shifty Fill (−2–3% win rate). Take: Zappy magic resistance, Doozy Augment Amplifier, Fortuna chest, Eggmund egg (Joker+).
- Souvenirs show up in shops only as late Limited Offers. Buy one if it's good on your hero (DCP).

## General augments (non-hero)
Share of winning runs from the 584-run subsample. "% runs" = runs with at least one socketed.
- **S: Augment Amplifier** (+0/15/25/35% to the item's other augments): 57% of winning runs, 53–107% sockets per run on every hero. Doozy offers one right before the end (DCP). Put it in the item holding your best hero-skill augments.
- **S: Augment Upgrader**: DCP says teams that skip it win about 8% less (1 source). Always upgrade your main skill augment toward legendary.
- **A: Augment Duplicator** (analysis): copy your #1 skill augment (e.g. Laguna damage, Counter Helix damage, Lil' Shredder attacks). Stacked skill augments run 150–560% per hero in winners.
- **A: Item Base Stats** (+25–100% item stats/passives): 32% of runs. Best in a stat-stick or passive-carry item (Daedalus, Assault Cuirass, Shiva's, Octarine).
- **B: Item Active Ability** (+25–100% active values): 16%. Best on an active you press every fight (Hydra's Breath, BKB, Shiva's, Satanic).
- **B: Item Extra Charge**: 13%. Great on Refresher/BKB/Force-type actives (analysis).
- **B: Adjacent Amplifier** (+25–100% to the sockets above and below): absent from the winning sample, so likely rare (analysis). Better than Augment Amplifier when two sockets flank a key augment.
- **C: Augment Extractor**: utility to move a key augment into a better item. Use it when replacing an item.
- **Eldritch** (a negative stat attached to an augment, from Jester/Harlequin on): each type is in about 11–12% of winning runs, so winners accept them freely. Pick downsides on stats you don't scale. Attack carry: take −INT / −mana / −spell amp. Caster: −AGI / −attack speed / −damage. Tank: −INT / −AGI. Avoid −move speed (bosses reward moving) and −health on squishies. −shop cost hurts early and doesn't matter late.
- **Encounter augments** (share of winning runs): Zappy +8% spell amp 15% (A, casters). Tonko +9% CDR 13% (A). Glass Cannon +10% damage dealt/taken 12% (B, ranged carries only). Hexed Bargain −10% shop / −15% mana / −1 life slot 11% (C; DCP says skip life trades, but 11% of winners took it). Grow +25% HP 6% (B, tanks). Zappy +15% magic resistance 5% (A vs Cogliacci per DCP). Shrink 5% (C). Tonko +60 AoE / −11% CDR 3% (C). Splashy/Plunge attribute swaps (D, take the gold).
- **Tarot** (no usage data; analysis): A: Judgement (+100% gold/XP if you survive), The Fool (+10% gold/XP, +10% enemies), Temperance (+2 shop items, −15%), Empress (casters) / Emperor (carries) for a boss stage, Wheel of Fortune. B: The Hermit (−20% incoming damage for a dangerous stage), Magician / Strength / The Star (permanent, small trade-off), The Tower (tanks). C/D: The Chariot (−150 HP), The Devil (−3 armor), The Hanged Man (+1 life but −300 HP; OK on tanks), The Lovers / Death (gold for lives, avoid). Oracle's innate draws a free tarot each stage.

## Sources
- midwaymadness.org builds API (216 verified wins): https://midwaymadness.org/builds , https://midwaymadness.org/api/library (aggregated in winning-builds.md + local subsample)
- midwaymadness.org souvenirs / tier list: https://midwaymadness.org/souvenirs
- dotacounterpick (6.7M OpenDota runs, best-start souvenirs, NPC/shop tips, hidden balance changes): https://dotacounterpick.com/midway-of-madness
- teamsmurf (Reddit-cited: Gorgon's Gem CM, Dragon Wings, luck perks): https://teamsmurf.com/midway-of-madness-best-heroes/ , https://teamsmurf.com/how-to-beat-midway-of-madness/
- esports.gg (Dragon Wings caption; site returned 403 to direct fetch): https://esports.gg/guides/dota-2/midway-of-madness-dota-2-best-heroes/
- dota2midwaymadness.wiki (generic tiers only): https://dota2midwaymadness.wiki
- Not reachable / no souvenir content found: reddit.com (blocked), esport.vision (404), midwaywiki.com (JS-only), cyberscore, skycoach.
