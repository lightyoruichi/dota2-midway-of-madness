# Run flow, vendors, economy, enemies (Midway of Madness, 7.42a + Dec 7 patch)

Source key: [DM] = datamined values from the game files (midwaywiki.com `/data/*.json`, extracted from VPK; teamsmurf diffed the same vdata, so both count as one primary source). [TS] teamsmurf, [SK] sportskeeda, [DCP] dotacounterpick (win-rate stats), [EV] esport.vision, [ER] esports.ru, [SC] skycoach, [MMO] midwaymadness.org.
Note: in the game UI a combat room is called a "stage"; data/wikis call it a "round". In this file: **Round** = one room (R1–R15), **Act/Stage 1–3** = group of rooms.

## 1. Run structure

- Starting Room (R0): Crumpy offers a free souvenir, pick 1 of 3 [DM][ER][SK]. Eggmund may appear (Joker+). No combat.
- 15 rounds after the starting room [DM][TS][ER][SK] ("14 rounds" in SK, which counts the Grand Finale and Encore as one round):

| R | Name | Type | Gold pool/player | XP pool | Shop item cap | Timer | Golden chicken |
|---|---|---|---|---|---|---|---|
| 1 | Stage 1-1 | combat | 800 | 760 | ≤1,000 | 70s | 500 |
| 2 | Stage 1-2 | combat | 1,100 | 1,000 | ≤2,000 | 75s | 750 |
| 3 | Stage 1-3 | combat | 1,500 | 1,600 | ≤3,000 | 80s | 1,050 |
| 4 | Stage 1: Finale | boss | 2,000 | 2,100 | (no shop) | 120s | 1,300 |
| 5 | Sideshow 1 | minigame | 0 (1st place 200) | 0 | ≤4,000 | 45–60s | – |
| 6 | Stage 2-1 | combat | 2,000 | 2,200 | ≤6,000 | 85s | 1,850 |
| 7 | Stage 2-2 | combat | 2,250 | 2,600 | ≤10,000 | 90s | 2,100 |
| 8 | Stage 2-3 | combat | 2,500 | 3,000 | ≤10,000 | 95s | 2,400 |
| 9 | Stage 2: Finale | boss | 3,000 | 3,400 | (no shop) | 120s | 2,650 |
| 10 | Sideshow 2 | minigame | 0 (1st place 400) | 0 | ≤10,000 | 45s | – |
| 11 | Stage 3-1 | combat | 3,000 | 5,600 | ≤10,000 | 100s | 3,200 |
| 12 | Stage 3-2 | combat | 3,500 | 6,500 | ≤10,000 | 105s | 3,450 |
| 13 | Stage 3-3 "Midway Massacre" | holdout | 4,000 | 7,500 | ≤10,000 | 120s | 3,750 |
| 14 | Grand Finale: Cogliacci, The Puppet King | final boss | 0 | 0 | – | – | 4,000 |
| 15 | Encore: Cogliacci transformed (game files: transformation from Harlequin/D4; below D4 unconfirmed) | final boss | 0 | 0 | – | – | – |
[DM]

- Each combat round randomly picks 1 encounter from a pool of 3 or 4, themed Clown, Frog or Cosmic [DM]. Act 3 has no automaton boss: R13 is the holdout and the run ends with Cogliacci (conflict: ER calls it "3 arenas + Cogliacci").
- Rooms are timed survival or horde fights. When the timer ends, walk to the exit (green triangle on the minimap). Overtime spawns a growing horde with elites, then **R'shan the Eternal** (an empowered Roshan). If he catches a hero he throws them backstage and takes 1 life (SK; TS says "you basically die"). He can grab heroes standing in the exit doorway. His roar stuns [DM][SK][TS].
- Overtime farming: some players stand near the exit and farm the extra creeps until Roshan is close. Reddit and SK say this pays more gold. It is risky on slow heroes.
- Backstage: staying more than 12s triggers lightning for -10% max HP/s [DM].
- R14 to R15: no backstage or shop in between. Killing form 1 starts the Encore immediately. The screen shows "Victory?" after form 1 [DM][TS].
- Sideshow 1 (pick 1): Unicycle Derby (45s), Balance Act (tightrope, dodge daggers, 60s), Globetrotting (ball balance, 60s). Sideshow 2 (pick 1): Big Top Brawl (PvP; pays 20% of damage dealt to players as gold, up to 3,500), Hero Cannonball, Mystery Shuffle (shell game, 3 picks) [DM][TS][SC]. Sideshow rewards are individual gold, XP and sometimes a life [SK][ER]. Deaths in a Sideshow don't cost lives.
- Shrine in every combat and stage-boss round (R1–R4, R6–R9, R11–R13). No shrine in Sideshows, R14 or R15 [DM]. Clown shrines heal to full. Joker+ shrines don't.
- Cooldowns: Clown refreshes them after every room. Joker+ doesn't. **Since the Dec 7 patch, cooldowns refresh after boss rounds on every difficulty** [TS patch notes].
- Run length: 30–45 min [SC][SK].

### Optional objectives / VIPs
- At most 1 optional objective per act: R2–3, R6–8, R11–13 [TS] (conflict: SK says they start from Stage 2-1).
- Objective types: capture point, escort, rescue (cage), crystal retrieval, channel, hold the buttons, kill a named mega-elite [TS][ER][SK].
- Completing one spawns that VIP backstage with a reward choice. Every VIP also offers flat gold: 250 (R2–3), 500 (R6–8), 750 (R11–13) [DM].
- Recommendation: do the objective when it's safe. A VIP is often worth more than the gold you'd farm in the same time [TS][SK].
- "Door prize" is MMO's term for the post-room reward choice. Datamined files only show the VIP and backstage-guest system, so treat "door prize" as meaning the VIP or Crumpy rewards (1 source).

### Stars / scoring
- Each combat or boss room is scored against 30/60/90% thresholds (TS says "30/60/90 points") for 1/2/3 stars, based on kills plus objectives completed [MMO][TS][ER].
- 11 star-eligible rooms: R1–4, 6–9, 11–13. Sideshows and the Cogliacci rounds don't count [SK]. That's 33 stars max.
- Each star pays +1 Cog after the run, plus in-run gold (see §4). A room with no deaths pays +10% bonus gold [TS].

### What clearing a room gives
- Gold pool split: **50% for clearing the room, 25% from kills, 25% from stars**. All XP comes from kills [TS from vdata].
- Gold and XP you didn't collect roll over to the next round. Rollover drops by 5% per difficulty level, with a floor of 75%. Kills after the pool is used up still pay 50% gold and 30% XP [TS].
- Total from the pools: **25,650 gold and 36,260 XP per player** before chickens, VIPs and Sideshows. Cumulative: about 5,400 after Act 1 (R4), about 15,150 after Act 2 (R9), 25,650 after R13 [DM, computed].
- The basic bounty is shared. Last hits on strong units give extra gold to the hero who lands them [SK].
- Crates drop health/mana potions and sometimes the golden chicken (500 to 4,000 gold). Break crates in R14 for a possible last buy before the Encore [TS].
- Boss rooms pay post-round gold even if you fail the boss [SK].

## 2. Vendors, backstage and rewards

### Schedule (backstage after round N) [DM]
- **Shop (Automaton Bristleback)**: after R1–3, R5–8, R10–13. No shop after R4 or R9 (Crumpy replaces it) and none after the finale.
- **Crumpy**: R0 (free souvenir, 1 of 3), after R4 and after R9.
- **VIPs** (only if the objective is done): R2–3, R6–8, R11–13.
- **Backstage guests**: Asmodeal R2–9 (conflict: TS says every stop R2–13), Shifty R5–10, Ditto R7–13, Smitty R8–13, Recycleseus R9–13, Doozy R12–13, Eggmund R1 and R6. Of the group Asmodeal/Shifty/Smitty/Ditto, only 2 are picked per run [DM].
- Rubick (Aghanim's Shard/Scepter scrolls) is in the files but doesn't spawn (conflict: TS says 1.2% chance per eligible round).

### Shop [DM][TS][SK]
- 3 random item slots (TS: one of them is 20% off) plus 1 Limited Time Offer, always 20% off, which can't be pinned or rerolled [DCP].
- LTO odds: 65% item/component, 15% souvenir, 15% Aghanim's Shard, 5% Augment Upgrader. The LTO is the only place the shop sells souvenirs [DM][DCP].
- Perks (Shop line): +1 shop slot, +1 LTO, free rerolls, +25/+50 starting gold, -5% reroll cost.
- Item cap by round is in the table above. Real core items (cost 6k+) appear from R7, so bank gold going into R7 [TS].
- Pin: keeps the whole column, with its augments and discount, until you buy it or unpin [SK]. DCP: only pin rare+ augments or big discounts, because later shops roll better augments.
- Shop weighting: each item has base weight 1. Owning a component multiplies items that use it by ×12 [DM] (conflict: DCP measured about 3× with one part and 4× with two). Skipping an affordable item makes it less likely on later rolls (×0.05 [DM]; a Reddit reading of the files says ×0.5).
- When you hold every component, the recipe sits in the bottom Craftables bar permanently and never takes a random slot. Exceptions: Relics, Dagon and Necronomicon still have to roll (×8 weight once you hold all parts) [DM].
- You can only build antiques (relics) in your hero's pool. Buy one component to steer the shop; DCP says you usually see the item within about 3 shops.
- Tomes cost 500, +500 per purchase [TS].
- **Dec 10: base reroll is 75, +75 after each boss (150 after R4, 225 after R9).** Whether the within-round escalation below still stacks on the new base is unconfirmed; assume it does. Pre-patch: **Reroll cost = 75 + 15n + 5n²** (n = rerolls already done) [DM][TS]. Sequence: 75, 95, 125, 165, 215, 275, 345, 425, 515, 615. Cumulative: 3 rerolls = 295, 5 = 675, 10 = 2,850. The counter resets each round [DM]. Reddit reported reaching nearly 2k per reroll (about 18 rerolls).
- Shopkeeper's Favor (flex souvenir): first 2 rerolls each round are free and don't raise the price. Its augments add +1/+2.
- Extra life: 500 + 100 per difficulty level, max 800 (Clown 500, Joker 600, Jester 700, Harlequin 800, Puppet King 800) [DM].

### Crumpy (souvenirs) [DM][EV]
- R0: free souvenir, 1 of 3. Shopkeeper's Favor and Razzil's Midas Tonic never appear as the R0 pick [EV].
- After R4 and R9, choose one of: random **Legendary** souvenir augment, random **Rare** souvenir augment, a random new souvenir, or trade a souvenir for another.
- Souvenir draft timer is 30s. There's no cap on souvenirs held. Each hero has 16 possible souvenirs, and 123 of 169 are unique to one hero [TS].
- Souvenirs per run: 1 guaranteed at R0, up to 2 more from Crumpy (if you take a souvenir instead of an augment), plus LTO rolls (15% per shop). A typical run ends with about 2–4 (derived; no source gives an exact count). SC claims souvenirs are offered "at the start of each stage" (consistent with R0, R4, R9).
- From Jester, Crumpy souvenirs, VIP rewards and shop augments can roll Eldritch curses [MMO].

### Smitty (conflict on role)
- [DM][EV][TS]: Smitty is the "augment_tuner", R8–13. **Tune Augments**: all augments on one item are converted to affect one random ability or souvenir, rarities unchanged. Since the Dec 7 patch (build 7009) the target is random, not chosen [TS].
- [MMO] (existing mode-guide.md) says Smitty offers souvenir augments. In the datamined data that's Crumpy's job. Prefer DM.
- DCP stats: taking Tune costs about 2–3% win rate ("too random, too late").

### Other guests [DM]
- **Shifty**: leave an item with him and he returns it 2 rounds later (3 before Dec 10) with every empty socket filled. DCP: skip it, same win-rate cost as Smitty.
- **Ditto**: 1,600 gold, duplicates a random augment on the chosen item. Reddit tip: get one high-rarity augment onto an item first, so the duplicate is guaranteed to copy it (works when it's the only augment).
- **Recycleseus**: 500 gold, destroys an item and extracts all its augments.
- **Doozy** (R12–13): +1 Item Charge augment for 2,000, or Augment Amplifier for 1,000. DCP recommends the Amplifier.
- **Asmodeal**: costs 1 max life slot for 800 gold, OR Hexed Bargain (-10% shop cost, -15% max mana), OR the Unwavering Condition item (4 sockets; max HP can't exceed 1,800). DCP: skip all of them, and it's worse if several players take it.
- **Eggmund** (Joker+, 50% spawn, R1/R6): Fragile Egg gives -25% healing received and breaks if you die. Return it after the next boss and each player gets 500 gold. Double or Nothing (taken R1, kept through 2 bosses): 1,000 gold each, or nothing if it breaks.

### VIP rewards (objective) [DM]
- Pogo: random augment of random rarity, or Augment Upgrader (+1 rarity).
- Tubby: Grow (+25% max HP, -25 MS) or Shrink (+65 MS, -15% max HP), or gold.
- Fortuna: risky box 100–1,000 gold (Luck shifts it up) or a safe 300. DCP: take the risk.
- Keeno: CDR (+9% CDR, -45 AoE) or AoE (+60 AoE, -11% CDR), or gold. DCP: take the gold.
- Bashy: Glass Cannon (+10% damage dealt and taken), or gold.
- Splashy: Plunge (+30 to one attribute, −20 to another) or Splash (+10/−5) (penalties cut in the December patches; was ±30/±10), or gold. DCP: take the gold.
- Zappy: spell amp or magic resistance (15%; DCP says good vs Cogliacci), or gold.
- VIP and Asmodeal augments have fixed values, no rarity, and can't be upgraded.

## 3. Augment mechanics

- **Rarity tiers (game files)**: Common (T1), Uncommon (T2), Rare (T3), Legendary (T4). Ancient (T5), Divine (T6) and Immortal (T7+) can only be reached by upgrading (Augment Upgrader, Pogo) [DM]. Conflict: augments.md and some guides label the four tiers common/rare/epic/legendary. Map them as Uncommon=rare, Rare=epic.
- Shop item augment odds: Uncommon 30%, Rare 8%, Legendary 1% base +0.2 percentage points for every non-legendary roll (resets when a legendary rolls). Common is about 61% [DM]. In R1 the shop only offers Common augments. T1–4 open from R2 [DM].
- Enchantment scroll and Pogo random augment odds: 60/25/12.5/2.5% (C/U/R/L) [DM].
- Fortune perk: 3 points doubles the Legendary chance [SC]. Luck raises augment rarity on shop items and chests, gives one chance to cleanse an Eldritch curse when it rolls, and improves Fortuna's box [DM]. Reddit: luck only affects augments on items after rerolls. The exact formula is server-side.
- Bare augment ("gear") prices: 500/1,000/1,600/2,400 (C/U/R/L). Pre-socketed on an item they add +250/+500/+800/+1,200 to its price [DM].
- Socket tools in the shop: Extractor 500, Upgrader 1,500, Duplicator 3,125 [DM items.json]. The Upgrader is also in the LTO (5%) and from Pogo. DCP: teams that skip the Upgrader win about 8% less.
- **Sockets per item = number of base components**. Recipe scrolls add 0. Crafted items inherit their components' sockets and augments, e.g. Boots of Bearing [DM][ER]. Distribution: 1 socket (60 items), 2 (36), 3 (39), 4 (19), 5 (13), 6 (5), 7 (4), 8 (1).
  - Examples: Prince's Knife 8. Boots of Bearing, Treads of Ermacor, Trickster Cloak, Bloodthorn 7. Ristul's Devotion (3,800), Bloodstone, Slippers of the Abyss, Trident 6. Aghanim's Scepter, Octarine, Ballista 4. Daedalus, Assault Cuirass 3. BKB, Moon Shard, Radiance, Quickening Charm 2. Aghanim's Shard 0.
- Once slotted, augments can't be moved except with the Extractor [SK].
- Reddit: save "increase power" augments (Augment Amplifier) for items with many sockets.
- Adjacency: **Adjacent Amplifier** (legendary) boosts the augments in the sockets directly above and below it by 25/50/75/100%. Augment Amplifier boosts every other augment on the item by 0/15/25/35%. Item Extra Charge gives a second charge. See augments.md.
- **Eldritch augments**: from Jester (difficulty 3). They're negative curses on items. Augment-sourced values scale with rarity (e.g. -4 MS, -5 dmg, -30 HP, +1% shop cost per tier). Run-level curses scale with difficulty (e.g. -3% MS -0.5/level, -6% base damage -1/level, -7% max HP -0.5/level, +4% shop cost +0.5/level) [DM]. Since Dec 7 they also apply from the backpack, so get rid of them: Augment Cleanser (625: strips the curse from a normal augment, destroys a full Eldritch one), sell the item, or use the Extractor [TS].
- **Tarot configurations**: 22 in-run tarots (full list in augments.md). Separate from the overworld Oracle fortunes [MMO]. Spawn rules aren't in the datamined data.
- **Encounter augments**: VIP and Asmodeal fixed augments, listed above.
- Strategy consensus: stack augments on your strongest souvenir or ability. "Augments are what makes a run" (Reddit, via TS). Treat items mainly as augment slots [SC][SK].

## 4. Economy

- Lives: 2 starting respawns, so **3 lives total** [ER][SK]. Default max is 4 lives [SK]. Extra Life perk: +1 starting life. Extra Max Life perk: +1 max.
- If you have no lives left on respawn, the life is **auto-bought from your gold**. This still happens if the team finishes the arena after you die [TS][DCP]. A team wipe in a boss round is revived if anyone can afford a life [SK].
- Life cost: 500/600/700/800/800 by difficulty. Cheaper Lives perk: -15% (3 points) [SC].
- Potions: drop from crates. Potent Potions perk +5/+10% [DCP]. No shop price is datamined (gap).
- Reroll math (pre-patch base; add 75 per reroll after R4, 150 after R9): 3 rerolls (295) is less than half a life on Joker. 10 rerolls (2,850) is about a 6-socket core item.
- Reroll vs save (sources disagree on timing):
  - DCP (stat-based): spend gold before the first boss on harder difficulties (+12% Cogliacci reach). Save **rerolls** for the last two shops, because teams that reroll a lot in Act 1 win 5–6% less. Skip Limited Offers in Act 1 unless it's Aghanim's Shard after R1. Keep gold for Act 3 Limited Offers.
  - TS: 2–3 early rerolls are fine, 10 costs you an item. Bank gold for R7, when the cap jumps to 10,000. Don't spend everything on rerolls in Act 2.
  - Always keep enough for 1 life going into R14/R15.
- Free rerolls (perk or Shopkeeper's Favor) are heavily recommended [Reddit].
- Cogs (meta): +1 per star, +16 for Cogliacci form 1, +16 for the Encore, +100 for a first clear of a difficulty, +5% per party member (max +15%). **+10% per difficulty above Clown since Dec 7** (build 7013). A full Clown clear in launch week paid about 149 including the first-clear bonus. A loss in Act 3 still pays about 30 [TS][SK][DCP].
- Each Cogliacci kill pays half a Candyworks reroll, and every run pays Seeing Stones (Dec 7) [TS].

## 5. Enemies

- Every room has fodder plus **Captains** (24 total; empowered units with abilities that scale with round level). Captain kills feed many souvenirs (Hoodwink's Squirrel Scope, fish drops, Devil's Will) [DM][TS].
- Dangerous captains [DM]:
  - Act 1:
    - Crowdworker (R2): 1,452-range magic sniper shot, 275 base damage.
    - Bullwhip: line stun.
    - Soultergeist: 6s life link, broken by any CC.
    - Polymorph Polliwog: 2s Fish Hex.
    - Skewer Scarab: Impale stun, summons up to 3 zealots.
    - Buffoon: stun smash.
    - Blob Lobber: explodes 1.25–2s after death (330 radius, slow + pool). Don't melee it as it dies.
  - Act 2:
    - Murklurk, Tartillery, Putriped (5,250 HP), Rolling Revenant (7,871 HP): CC-immune.
    - Bloated Horror: splits into 3 and pulls with Eldritch Grasp.
    - Amphibimancer: 1.2s stun bubble, Bloodlust buffs nearby enemies (kill it first).
    - Bow-zo: arrow waves.
  - Act 3:
    - Roastmaster: flamethrower, CC-immune.
    - Bullfrog (26,500 HP, CC-immune): boulder stun.
    - Gutbuster (33,000 HP, CC-immune): 1.25s jump stun.
    - The Time Out of Space (20,000 HP, CC-immune): zone with 50% move slow and 60% attack slow.
- **Mini-bosses inside rooms** [DM]:
  - Silk Spinner (Broodmother, R7, 3,850 HP since Dec 10; was 4,200): miss chance; Kidnap drag, broken by moving past 425 range or a stun.
  - Festering Jester (Undying, R11, 18,000 HP): Decay steals 15 Strength; Tombstone (12 hits to break) spawns zombies.
  - Mane Attraction (Primal Beast, R11, 15,000 HP): Onslaught knockback; Uproar (+20 armor, +50% MR).
- **Elites** (Joker+ mostly): random modifier, and they drop a reward chest on death [DM].
  - Deadly, Quick.
  - Shock: lightning every 2s, 0.35s stun.
  - Burning: trail of 6.6% max HP/s.
  - Freezing: -50% healing; frost zone on death.
  - Meteoric: every 10s, 25% max HP and 1s stun after a 2.5s telegraph.
  - Flickering: blinks away.
  - Bulwark: -75% physical damage from the front 120°, so hit it from the sides or back.
  - Shell: 50% HP barrier plus Counterspell every 10s.
  - Swarm: clones itself, up to 6.
- **Eldritch enemies**: tougher than normal mobs, weaker than bosses [SC]. More common each tier, ×2 spawns at Puppet King. Both act finales can roll elite/Eldritch boss versions [DM][TS].
- **VIPs** are friendly objective NPCs, not enemies. Protect or escort them when the objective asks.
- **Stage bosses** (one per act, random). Details in bosses.md.
  - R4 (one of):
    - Mechanical Messiah (Pugna, 12.5k HP): Nether Wards punish mana spent within 1,400. Interrupt Life Drain with 2,000 damage or a stun.
    - Maelrawn's Fabrication (Tide, 15k HP): spread for Ravage. Anchor leash breaks in 3 hits.
    - Toothy Toothums Mk2 + Teethy Teethums (Lifestealer, 8.5k HP each): Rage triggers at 30% HP lost. They Infest each other. Kill both together.
  - R9 (one of):
    - Construct of Ethreain (Lich, 35k HP): dodge the line Chain Frost. The Ice Spire chases you (4 hits to kill). Arena-wide Hypothermia.
    - Rogue Replica (Sven, 33k HP): Storm Hammer stun. God's Strength speeds up the cleave. Kite it.
    - Elemental Mimictron (Morphling, 30k HP): Agility form stuns, Strength form waves.
  - R14–15: Cogliacci (150k HP, 65 armor):
    - Stand in the Spotlight (it deals up to 41% HP/s outside).
    - Wheels and dash (unicycle is physical since Dec 10, not pure; wheels kill summons outright).
    - Clown Boxes trap heroes and steal items: kill the clown carrying yours.
    - Break the revival box (30k HP, +2k per tier) to revive an ally.
    - Wall of Replica doesn't work on him [SC].

## 6. Difficulty tiers [DM]

| Tier | Enemy dmg/HP | Life | Rule changes |
|---|---|---|---|
| 1 Clown | +0/+0% | 500 | Cooldowns refresh after every room; shrines heal to full |
| 2 Joker | +6/+9% | 600 | No cooldown refresh between rooms (except after bosses since Dec 7); shrines don't heal to full; more Eldritch enemies; Eggmund can appear |
| 3 Jester | +12/+18% | 700 | Negative Eldritch augments appear |
| 4 Harlequin | +18/+27% | 800 | Cogliacci stronger; Eldritch enemies "extremely common" |
| 5 Puppet King | +24/+36% | 800 | Eldritch spawns ×2 |
| 6 Insanity | endless | 800 | Each win raises the next run's difficulty; scaling beyond level 5 is reduced to ×1/3 |
- The community calls Joker the real difficulty spike [TS]. As of Dec 4, Harlequin and above were locked or hidden [TS][SC]; first clears unlock the next tier.

## 7. Practical tips and common mistakes

- Draft 2 ranged carries plus 1 sustain/frontline hero (Legion Commander, Crystal Maiden with the mana-shield souvenir). Four right-clickers with no sustain clear Act 1 and die in Act 3 [TS][Reddit].
- First perk: Extra Life (about 150 Cogs total). Then Shop/Fortune (free reroll, extra slot, extra LTO by about 18 points) [TS][SK][DCP]. esport.vision Jester data: Power to node 4 first (starting augment). Full perk detail in strange-exchange.md.
- Take any souvenir that unlocks your ultimate at level 1 with +1 max level (Captain's Wheel, Squirrel Scope, Arctic Coat, Wingman's Badge…) [TS].
- Pick a lane and commit: stack damage multipliers on the carry, get exactly one sustain source, and let the teammate with the best souvenir take the space and the boss [TS].
- Don't die for a last hit. You lose the no-death bonus and star progress, and kills are only 25% of the gold [TS][DCP].
- Leave before R'shan. Ping the exit and start walking early on slow heroes.
- Dodge ground effects (purple, lasers, red zones). They cause more failed runs than raw damage does [TS].
- Joker+: don't burn your ultimate on the last pack of a room. Since Dec 7 cooldowns refresh after bosses, which favors heroes with big ultimates.
- Jester+: read the red text before socketing any augment or souvenir reward.
- Keep 1 big cooldown, BKB-type items and life gold for the Encore. Spending everything on form 1 is how runs end on "Victory?" [TS].
- Don't reroll the shop dry. Don't spread components across many recipes, because it dilutes the shop weights [DCP].
- Take Fortuna's gamble. Take gold over Keeno/Splashy. Skip Asmodeal, Smitty and Shifty. Take Zappy's MR and Doozy's Amplifier [DCP].
- Solo queue: agree on Big Top Brawl (PvP) etiquette in chat. Random teammates tend to be impatient [TS][Reddit].
- Common mistakes [TS]: queuing without Extra Life; standing in purple; getting caught by R'shan; spending everything on form 1; rerolling the shop dry; competing with the teammate who rolled best; socketing Eldritch augments without reading them.

## Sources
- https://midwaywiki.com/run (and /data/run_data.json, /data/game_mode.json, /data/items.json, /data/affixes.json; datamined)
- https://teamsmurf.com/dota-2-cosmic-chaos-guide/
- https://teamsmurf.com/how-to-beat-midway-of-madness/
- https://teamsmurf.com/midway-of-madness-best-heroes/
- https://teamsmurf.com/dota-2-update-december-7-2026/
- https://www.sportskeeda.com/esports/dota-2-midway-madness-guide
- https://dotacounterpick.com/midway-of-madness
- https://skycoach.gg/blog/dota-2/articles/midway-of-madness-guide
- https://esports.ru/dota-2/articles/balagan-bezumiya-v-dota-2-obzor/
- https://esport.vision/news/dota-2-midway-of-madness-souvenirs-guide
- https://esport.vision/news/dota-2-midway-of-madness-best-upgrades-6-to-24-points
- https://midwaymadness.org/how-to-play (prior scrape)
- Reddit r/DotA2 threads (search snippets only; direct fetch blocked): 1yddl8n, 1ybrpd0, 1yd30tw, 1ychnxf, 1ydvet1, 1ydjz1t, 1yfrnpf
