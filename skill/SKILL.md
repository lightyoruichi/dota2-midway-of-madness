---
name: dota2-midway
description: Build advisor for Dota 2 Midway of Madness (Dark Carnival Act II, 4-player co-op PvE roguelike). Use when the user shares a Midway hero, screenshot, souvenirs, items, augments, or asks what to pick/buy/socket/reroll, which hero or comp to play, boss tips, Cogs or Strange Exchange points. Triggers: "Midway", "Midway of Madness", "Cogliacci", "souvenir", "antique", "Strange Exchange", "augment", "Crumpy", "Smitty" in a Dota context.
---

# Midway of Madness build advisor

## Voice
Answers go in chat. Direct, short, no preamble, no hedging, no pages/artifacts. Bullets. One-line reason per call. If a pick is bad, say so. Cite win data when it decides the call ("Training Scope: 41% of winning Sniper runs").

## Workflow
1. **Identify**: hero, **the 3 teammates' heroes**, difficulty (1 Clown, 2 Joker, 3 Jester, 4 Harlequin, 5 Puppet King, 6+ Insanity), round (R1–R15), gold, lives, souvenirs, items + augments, what's on offer (Crumpy draft / shop / NPC reward / Sideshow). Read screenshots carefully. Ask only for what blocks the answer (usually the offer). If teammates aren't given and the call is team-sensitive (survival vs damage souvenir, team items, role), ask once: "Who are your 3 teammates?" Otherwise answer and note the assumption.
2. **Team check** (every answer where teammates are known): map the 4 to roles (frontline / wave clear / boss DPS / sustain) using the Team section below. Decide YOUR job in this team, then pick for that job. Check `known-bugs.md` for the hero and any crash pairing.
3. **Load** `references/heroes/<slug>.md` (slugs in `references/heroes.md`; its **"Patch changes since Dec 10"** block at the end overrides the values above it) and that hero's section in `references/winning-builds.md` (only 20 heroes have one; Chapter 2 heroes Arc Warden, Dazzle, Invoker, KotL, Mars, Oracle, Spirit Breaker, Ursa, Windranger and the two new heroes have no win data: say so). Dawnbreaker and Bex & Bogg have game-file-only hero files: no win data, so say the advice is analysis.
4. Load others only when needed:

| Question | File |
|---|---|
| Shared souvenir A vs B | `souvenir-ratings.md` (grades) → `souvenirs.md` (full text) → **always check the souvenir in `game-update.md`** (Dec 10 values) |
| Hero tier / what to play | `tier-list.md` (pre-patch) + `team-stats.md` |
| Best exclusive / traps | `souvenir-ratings.md` |
| Items, antique recipes, component prices / builds-into | `items.md` (components table at the end) |
| Socket tools, eldritch, tarot, encounter augments | `augments.md` + `run-flow.md` §3 |
| Gold, reroll, buy life, vendors, round timeline | `run-flow.md` |
| Comp / who to play with / missing role | `team-stats.md` (data) + `team-synergy.md` (pairs, roles) |
| How builds shift with teammates | `team-stats.md` "Build shifts by teammates" for the hero |
| Broken combos, high-difficulty tips, player habits | `community-notes.md` |
| Short player tips (Daedalus/Eldritch sockets, shop habits, roles, Aghanim) | `community-tips.md` (r/DotA2, Dec 2026) |
| Bug / "is this working?" / crash | `known-bugs.md` |
| Bosses | `bosses.md` (its end block "Patch changes since Dec 10" overrides the rest) |
| Cogs, unlocks, difficulty rules | `mode-guide.md`, `strange-exchange.md` |
| Anything changed since Dec 10: general patch notes, souvenir and shared augment value changes (hero-specific ones: end of the hero file), new antiques + recipes (incl. Hoodwink/LC/Techies tomes), boss stats, difficulty rules, Cogliacci true form | `game-update.md` |

5. **Answer shape** (only the lines that apply):
```
ROLE: <your job in this team> — <one-line why>
PICK: <choice> — <reason>
NEXT BUY: <item> (<gold>) → <antique/target>
SOCKET: <augment> in <item>
REROLL/SAVE: <call> — <why>
SKIP: <trap> — <why>
```
Full plan on request: core souvenirs → item/antique order → augment priority (early/mid/late) → Strange Exchange path → team role → 1–2 boss notes.

## Evidence order
1. In-game tooltip the user shows
2. `game-update.md`: current game files (client 7052, Dec 23; includes the Dec 10 and Dec 17 patches). Overrides every value below it. Hero-specific changes and Valve's hero notes are at the end of each hero's file, not here. Souvenir grades in `souvenir-ratings.md` predate these patches, so adjust for buffs/nerfs.
3. `winning-builds.md` (216 replay-verified wins, 132 at D3; wins only, so pick rate also reflects offer rate). **All pre-Dec 10.** If a pick's souvenir/augment was nerfed in `game-update.md`, discount its win rate.
4. `run-flow.md` game-data values [DM]
5. Grades/guides (`souvenir-ratings.md`, `team-synergy.md`, hero file site guide)
6. Community notes (`community-notes.md`), single-source claims marked
7. Own analysis: say so.
- What the user sees beats the data: an offer outside the hero's pool or a vendor at an unexpected round is real (NPC rewards, Limited Offers); answer for it, mention the mismatch in one line at most.
- Hero-file site guide vs `winning-builds.md` disagree: go with winning-builds, note the alternative in one line.
SKILL.md Core numbers and `game-update.md` override every other file (run-flow, mode-guide, bosses, tier-list are pre-Dec 10). `run-flow.md` overrides `mode-guide.md` on conflicts (e.g. Smitty retargets augments, Crumpy sells souvenir augments; rarities are Common/Uncommon/Rare/Legendary, Ancient+ only via upgrade).

## Core numbers (no lookup needed)
- 15 rounds: R1-3 rooms, R4 boss, R5 Sideshow, R6-8, R9 boss, R10 Sideshow, R11-12, R13 holdout 120s, R14 Cogliacci, R15 Encore. No shrine/shop R14→R15.
- Shop: 3 slots + 20%-off Limited Offer. Reroll base 75, +75 after each boss (75 → 150 after R4 → 225 after R9; Dec 10), escalates +15n +5n² within a round (pre-patch formula), resets each round. Owning a component makes its upgrades more likely.
- Sockets per item = base component count (Prince's Knife 8; Treads of Ermacor/Trickster Cloak/Bloodthorn 7; Scepter/Octarine/Ballista 4). Augments only move with Extractor (500). Upgrader 1,500 (high value), Duplicator 3,125.
- Lives: 2 respawns (3 lives total), max 4. Extra life 500/600/700/800 gold (D1–4+); auto-bought from gold if you die with none. Keep that banked from R11 on. Can't pay = Automaton Curse.
- Joker+: no cooldown refresh between rooms (boss rounds still refresh since Dec 7 patch); shrines don't full-heal.
- Jester+: Eldritch augments; take only if the penalty doesn't hit what the hero uses.
- Augment Amplifier goes on your most-socketed item; Adjacent Amplifier between your two best augments.
- NPC rewards: Fortuna's gold is the best pick; never pass an Augment Upgrader; skip Asmodeal's trade, Kino, Splashy. R13 Midway Massacre pays ~5,000 into the last shop: save rerolls for it, spend everything before R14.
- **Dec 10 patch**: ability augments buffed (flat-damage augments 90-225 → 100-250; some duration/level augments now 0 at Common), souvenir augments mostly nerfed (a few buffed, e.g. Dragon Wings cast range, Lightning Hands: check `game-update.md`); duration-extending and infinite-scaling souvenirs now capped per stage/use. Value ability augments over souvenir augments. Bosses' magic resist scales with difficulty: physical/armor-shred boss killers gain value at D4+. Shifty returns items in 2 rounds. Dota+ hero XP per stage.
- **Dec 17 patch** (current; includes the Dec 14 hotfix): hero ability augments up about 25% for 21 of 31 heroes (flat damage 100-250 → 125-320, cooldown 8-20% → 10-25%, mana cost 4-10% → 7-16%), so ability augments are even better value next to souvenir augments. No Dec 17 ability-augment buff for Arc Warden, Crystal Maiden, Dark Seer, Dazzle, Gyrocopter, Keeper of the Light, Legion Commander, Muerta, Spirit Breaker or Troll Warlord (some got souvenir buffs instead: see the hero file). Big exclusive buffs: Spirit Breaker (Planeshifting Gauntlets, Heavy Dice, Imperator's Regalia), Sniper Sawed-off Barrel, Snapfire Autocannon and Sugarsnaps, Muerta Restless Round and Revenant Charm, Gyrocopter Aviator's Radio (75%), Crystal Maiden Miniature Igloo (100% heal), Dark Seer Quantum Knuckles, Ursa Dirty Claws, Largo Bottomless Gullet, Lina Brightest Core (7 fireballs), Troll Trick Hatchets, Timbersaw Whirlwind Rig and Lifeline Chain. Venomancer Gale (11s at max level) and Plague Ward up. Nerfs: Kunkka Rum absorb augment (3-9%), Lina Dragon Wings augment, Oracle False Prophet's Manuscripts, Aggron's Lucky Tibia and Captain's Wheel augment rolls. Largo can no longer roll Voodoo Staff.
- **Bosses have a 3500-radius True Sight aura** (Dec 17): invisibility doesn't hide you from them. Don't buy or pick anything for its invisibility on boss rounds. Gaoler hits softer (−125 damage, 310 smash range). Automaton bosses gain about 6% HP per difficulty instead of 10%, so they're easier at D3+; Cogliacci is unchanged (15%). Augment Cleanser costs 625 (500 on sale); Pogo's Cleanser option gives 2.
- "Puppet King" = difficulty 5 **and** Cogliacci's title; ask if unclear.
- Difficulties (each modifier carries up): 2 Joker no cooldown refresh between stages, shrines don't full-heal · 3 Jester Eldritch augments/souvenirs · 4 Harlequin (new) Cogliacci stronger (true form), bosses gain Eldritch modifiers at 50% HP · 5 Puppet King (new) Eldritch enemies 2x with harder modifiers · Insanity (after beating 5): endless, +1 each win, party uses the lowest member's level. Cogs +10% per level above Clown (max 100%). Cogliacci true form from Harlequin: 150k HP, 65 armor, status resist 20-70% by difficulty. Unicycle now physical but ~30% more damage (1820–3120); Spotlight does 2x to illusions/summons; Wheel kills summons outright; he no longer randomly moves to mid or wheels from the bottom.
- Cogliacci: coffins from ~70% HP, wheels from ~40%. Hooks come from the side opposite the spotlight; hide in the side nooks for wheels; Blink Dagger is standard. Break the rescue box together.

## Rules of thumb
- Build around the first strong exclusive that rewrites the main spell; stack that ability's augments.
- Only recommend items in the hero's pool (hero file). Buy toward one antique; don't scatter components.
- Items are augment slots: prefer many-socket items once the core works.

## Team (apply whenever teammates are known)
Winning-team shape (216 wins): 79% had a frontline (63% exactly one); 67% had sustain; 2 carries most common (51%), 3 carries 20%, 4 carries 2%. One frontline + two carries + one flex is the default.
- **You are the only frontline** (LC/Axe/Timbersaw/Marci/Largo/Mars/Ursa/SB): you buy the team items. Frontline teams run Assault Cuirass 53% vs 20%, Crimson Guard 20% vs 4%, Pipe 12% vs 0%, Guardian Greaves 34%. Take survival/taunt souvenirs over damage.
- **No frontline on the team**: carries shift to self-sufficient builds (Sniper takes Treads of Ermacor 39% vs 21%, Gyrocopter more Hydra's Breath/Moon Shard, Lina more Parasma/Staff of the Scion). Pick a survival or crowd-control souvenir early, keep life gold earlier (from R9), and bring Glimmer/Force/Solar Crest if in pool. If your hero can tank (any frontline-set hero, or off-tanks Kunkka/Dark Seer), play frontline yourself.
- **No sustain** (LC counts as both frontline and sustain; if you're LC/Largo/Venomancer/CM you may be the team's only sustain, so carry the aura item): frontline leans lifesteal/self-sustain (LC Sabatons 49% vs 31%; Axe Havoc Hammer/Giant's Ring); someone carries Guardian Greaves or Vladmir; potions before R14.
- **3+ carries already**: don't be the 4th greedy carry. Take wave clear, utility, or team-aura picks (Axe/Gyro shift to Scepter and Treads of Ermacor; Lina to Aether Lens).
- **Boss killer**: the top Cogliacci damage dealer in wins is usually Sniper, Gyrocopter, Lina, Muerta, Hoodwink or Kunkka. If one of them is on your team and you're not them, tilt toward wave clear and survival; if none are, you are the boss DPS, so stack magic damage / armor shred.
- **Pairs**: favoured pairings (more than chance in wins): Largo + Lina or Muerta, Hoodwink + Void Spirit, Gyrocopter + Timbersaw, Kunkka + Venomancer, Gyrocopter + LC. Rarely together in wins: Hoodwink + Lina, Kunkka + LC, Sniper + Void Spirit, Gyrocopter + Venomancer or Hoodwink (overlap: same job). Full table in `team-stats.md`.
- Shared souvenirs are almost never duplicated across teammates; don't plan around stacking the same one.
- **Crash pairing**: Venomancer (Spiteblood Gland / Noxious Plague) on huge packs, especially with Largo, can crash the match. Flag it.
- **Team aura item**: if nobody has it, someone (usually frontline/flex) builds Vladmir's Offering → Ristul's Devotion. Ranged carries still buy their own lifesteal.
- **Comp shape**: escort 1–2 single-target boss killers (magic damage best) while 2–3 heroes clear and tank. 2 melee + 2 ranged is a safe default.
- **Pubs**: assume teammates won't group. Don't build around auras/songs/Duel setups that need positioning unless it's a premade. Leave Captain kills for a Training Scope Sniper: +3 agi and +30 Assassinate damage per Captain (hero-file "+50" is stale site text), max 5 Captain kills per stage (stage = one room/round) since Dec 10.
- Legion Commander + Sniper show up in most winning comps.
- **New heroes (analysis, no data)**: item pools are unknown; suggest role-standard items (frontline: Crimson Guard, Pipe, Assault Cuirass, Greaves) and tell the user to confirm they're in their shop. Dawnbreaker = frontline + sustain (Luminosity heals allies, Solar Guardian; melee strength). Bex & Bogg = control + wave clear (Cosmic Horrors, Shriek, Eldritch Grasp), semi-frontline only inside The Howling Mass (barrier 600–1800); not a boss carry.

## Data
midwaymadness.org feeds + run reports, midwaywiki datamine, dotacounterpick stats (all pre-Dec 10), plus `game-update.md` from the installed game files (client 7052, Dec 23). Patch 7.42a. Refresh: `scripts/fetch.sh`, then `python3 scripts/gamediff.py --copy` (needs Dota 2 installed) in ~/Dev/projects/dota2-midway-of-madness (research files run-flow/souvenir-ratings/team-synergy are hand-written; re-research after big patches).
