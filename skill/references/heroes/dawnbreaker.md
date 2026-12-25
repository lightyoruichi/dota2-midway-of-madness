# Dawnbreaker (new Dec 10 2026)

No fan-site guide or win data yet. Pool/item lists unknown (compiled data). Advice = analysis from game files.

## Base stats
Primary DOTA_ATTRIBUTE_STRENGTH · BaseStrength 25 · StrengthGain 3.40000 · BaseAgility 14 · AgilityGain 1.700000 · BaseIntelligence 20 · IntelligenceGain 2.000000 · ArmorPhysical 2 · AttackCapabilities DOTA_UNIT_CAP_MELEE_ATTACK · AttackRange 150 · MovementSpeed 300

## Abilities (Midway values override base)
- **Starbreaker** (dawnbreaker_fire_wreath) [Midway-changed]: Dawnbreaker whirls her hammer around 3 times, damaging enemies with her attack plus bonus damage. On the final strike, she smashes her hammer down, stunning and damaging enemies in front of her.
  - AbilityCooldown 17 15 13 11; duration 1.1; swipe_radius 300; swipe_damage 20 35 50 65; smash_radius 300; smash_damage 20 35 50 65; movement_speed 215; total_attacks 3; smash_stun_duration 0.6 0.8 1.0 1.2; sweep_stun_duration 0.12; self_stun_duration 0.2; swipe_slow -100; smash_distance_from_hero 120; animation_rate 0; turn_rate 90; shard_cast_point 0.1; shard_movement_penalty 0; movespeed_bonus_radius 0; movespeed_bonus_self_max 0; movespeed_bonus_ally_max 0; movespeed_bonus_duration 0; immunity_resist.special_bonus_shard 50; AbilityManaCost 90
- **Celestial Hammer** (dawnbreaker_celestial_hammer) [Midway-changed]: Dawnbreaker hurls her weapon at a target, damaging enemies struck along the way. The hammer pauses for 2 seconds at the destination before flying back to her, leaving a trail of fire that slows enemies. Dawnbreaker can recall the hammer at any time, pulling her towards it so they meet in the middle.
  - hammer_damage 50 80 110 140; projectile_radius 200; projectile_speed 1600; flare_debuff_duration 2.5 3 3.5 4; flare_radius 200; move_slow 24 28 32 36; targets_allies 0; burn_damage 20 30 40 50; burn_interval 0.5; pause_duration 2; hammer_aoe_radius 200; travel_speed_pct 100; return_anim_distance_threshold 300; range 700 900 1100 1300; hammer_solar_guardian_radius 0; hammer_solar_guardian_effectiveness_pct 0; AbilityCooldown 18 16 14 12; AbilityManaCost 80 90 100 110
- **Converge** (dawnbreaker_converge): Dawnbreaker recalls her hammer, pulling them together so they meet in the middle.
  - AbilityCooldown 0.25; AbilityManaCost 0
- **Luminosity** (dawnbreaker_luminosity): After a number of attacks, Dawnbreaker powers up, charging her next attack with a critical hit that heals all allied heroes within 650 units around her for a portion of attack damage dealt. Creeps and neutral enemies provide less healing. Allies are healed for 50% of the amount.
  - attack_count 3; heal_radius 650; heal_pct 35 40 45 50; heal_from_creeps 40; bonus_damage 125 150 175 200; proc_cooldown 0.00; allied_healing_pct 50; cooldown_reduction 0; triggered_by_celestial_hammer 0
- **Solar Guardian** (dawnbreaker_solar_guardian) [Midway-changed]: CHANNELED - Dawnbreaker becomes debuff immune and creates a pulsing effect at a location within 350 units of an allied hero anywhere on the map and creates daylight for 6s. Each pulse damages enemies and heals allies. After a short duration, she flies to the target location and deals additional damage and stuns enemies upon landing. Once channeled, Dawnbreaker cannot stop the ability.
  - AbilityCooldown 60 50 40; scepter_aura_duration.special_bonus_scepter 3; miss_rate.special_bonus_scepter 0; base_heal 45 70 95; radius 500; base_damage 30 50 70; pulse_interval 0.5; land_damage 130 160 190; land_stun_duration 1.2 1.4 1.6; max_offset_distance 350; scepter_channel_time.special_bonus_scepter 1.7; airtime_scepter_bonus.special_bonus_scepter 3.5; airtime_scepter_movement_speed 200; airtime_duration 0.8; daytime_duration 6; AbilityManaCost 125 175 225
- **dawnbreaker_land** (dawnbreaker_land): 
  - AbilityCooldown 2
- **Break of Dawn** (dawnbreaker_break_of_dawn): Whenever the sun comes out, Dawnbreaker gains bonus base damage and vision that decreases throughout the course of the day. If Dawnbreaker causes the day these bonuses are at full power for the entirety of that daytime.
  - day_threshold 0.006; max_dmg_pct 8; max_vision_pct 15; current_dmg_tooltip.dynamic_value true; current_vision_tooltip.dynamic_value true; heal_amp 0

## Souvenirs (exclusive)
- **Gleaming Hammer**: Solar Guardian can be learned at level 1. Celestial Hammer stays on the ground for 10 seconds, or until Dawnbreaker recalls it with Converge. While grounded, it radiates a Solar Guardian aura with 50% of Solar Guardian's radius, pulsing for 40% of Solar Guardian's damage and healing. Starbreaker can be casted while the hammer is on the ground. Augments: solar_guardian_pct
- **Sunward Armor**: When attacked, or when taking more than 100 spell damage, Dawnbreaker has a 17% chance to counter with a Starbreaker swipe. Luminosity's charged attack becomes a Starbreaker smash. Augments: counter_chance
- **Pulsar Explosion**: Solar Guardian can be learned at level 1 and gains +1 max level. When Dawnbreaker lands with Solar Guardian, 8 Celestial Hammers fire in all directions. Each hammer stays on the ground for 1 second, then returns to Dawnbreaker, leaving a burning trail. Landing also doubles Break of Dawn's max stacks, fills them, and holds them for 8 seconds. Augments: break_of_dawn_duration
- **Solar Battery**: Luminosity can be cast for 25 mana with a 15s cooldown. For 5 seconds, Dawnbreaker gains 100 attack speed and every attack is a powered-up Luminosity attack. Augments: bonuses

## Skill augments (Common/Uncommon/Rare/Legendary)
- fire_wreath_damage: swipe_damage 40 60 80 100; smash_damage 40 60 80 100
- fire_wreath_radius_stun: swipe_radius 40 60 80 100; smash_radius 40 60 80 100; smash_stun_duration 0.2 0.3 0.4 0.5
- fire_wreath_AbilityCooldown_AbilityManaCost: AbilityCooldown 8 12 16 20; AbilityManaCost 4 6 8 10
- fire_wreath_level: additional_levels 0 0 1 2
- celestial_hammer_damage: hammer_damage 65 100 135 170; burn_damage 20 30 40 50; flare_debuff_duration 0.7 1 1.3 1.6
- celestial_hammer_range_radius: range 190 285 380 475; flare_radius 50 75 100 125
- celestial_hammer_AbilityCooldown_AbilityManaCost: AbilityCooldown 10 15 20 25; AbilityManaCost 7 10 13 16
- celestial_hammer_level: additional_levels 0 0 1 2
- luminosity_heal: heal_pct 4 8 12 16; heal_pct_from_units 2 4 6 8; heal_radius 100 150 200 250
- luminosity_bonus_damage: bonus_damage 20 30 40 50
- luminosity_level: additional_levels 0 0 1 2
- break_of_dawn_damage: dmg_pct_per_stack 0.1 0.2 0.3 0.4
- solar_guardian_pulse: base_heal 45 50 65 80; base_damage 30 40 50 60
- solar_guardian_radius_landing: radius 50 75 100 125; land_stun_duration 0.2 0.3 0.4 0.5; land_damage 40 60 80 100
- solar_guardian_AbilityCooldown_AbilityManaCost: AbilityCooldown 8 12 16 20; AbilityManaCost 4 6 8 10
- solar_guardian_level: additional_levels 0 0 0 1
- solar_guardian_scepter_aura_duration: scepter_aura_duration 1 1.5 2 2.5
