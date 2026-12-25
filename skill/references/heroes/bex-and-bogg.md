# Bex & Bogg (new Dec 10 2026)

No fan-site guide or win data yet. Pool/item lists unknown (compiled data). Advice = analysis from game files.

## Base stats
Primary DOTA_ATTRIBUTE_INTELLECT · BaseStrength 20 · StrengthGain 2.4 · BaseAgility 18 · AgilityGain 2.2 · BaseIntelligence 26 · IntelligenceGain 3.6 · ArmorPhysical -1 · AttackCapabilities DOTA_UNIT_CAP_RANGED_ATTACK · AttackRange 600 · MovementSpeed 295

## Abilities (Midway values override base)
- **Shriek of Shuggoth** (bex_shriek) [Midway-changed]: CHANNELED - Bogg Shuggoth screams in a cone, dealing damage and applying Madness. While channeling, Bex is disarmed but can turn slowly. During The Howling Mass this ability becomes No Target and Bex & Bogg shriek in an area around them.
  - AbilityCooldown 21 18 15 12; projectile_count 20; projectile_speed 1500; projectile_width_start 80; projectile_width_end 300; damage 10 20 30 40; damage_per_second_tooltip 50 100 150 200; madness 4.0; madness_per_second_tooltip 20; projectile_vision 200; turn_rate 70; permanent_radial_shriek 0; radial_blast_penalty 0; radial_blast_speed 750; radial_blast_radius 550; radial_blast_wave_thickness 150; shuffle_parameter_blend_per_second 3; AbilityManaCost 100 110 120 130
- **Stop Shriek** (bex_shriek_stop): Immediately stop shrieking.
  - AbilityCooldown 0.5
- **The Howling Mass** (bex_howling_mass) [Midway-changed]: Bex & Bogg Shuggoth merge into a rolling horror, gaining an all-damage barrier, free pathing, and 100% slow resistance. They chew on nearby enemies, dealing damage and applying Madness over time. Bex's abilities can be cast during The Howling Mass, and additionally The Howling Mass can activate Engorge to consume nearby enemies.
  - AbilityCooldown 75 65 55; transform_duration 0.5; duration 12 13 14; shield_base 600 1200 1800; status_resistance 0; slow_resistance 100; max_velocity 550.0; constant_movement_force 500; tentacle_cooldown 0.3; tentacle_min_distance 300.0; tentacle_max_distance 800.0; tentacle_duration 3.0; tentacle_pull_delay 0.2; tentacle_strength_ramp_time 0.4; tentacle_spring_k 5.0; tentacle_initial_rest_length_mult 0.25; resistance_coefficient 0.0100; resistance_coefficient_while_engorging 0.0800; resistance_power 2.0; mass_while_engorging 8.0; break_distance 425; horror_release_interval 0; horror_release_threshold 275; knockback_self_duration 0.3; knockback_self_distance 200; knockback_self_height 0; damage_tick_rate 0.25; damage_per_second 100 140 180; damage_radius 250; madness_per_second 18 20 22; tree_destroy_radius 250; permanent_radial_shriek 0; model_scale_animate_time 0.2; AbilityManaCost 200 275 350
- **Engorge** (bex_engorge) [Midway-changed]: Bex & Bogg engorge themselves by consuming all nearby enemy units. Enemies are disabled and invulnerable. After being partially digested, swallowed units are disgorged in a cone in the direction The Howling Mass is moving. Ejection inflicts damage and Madness.
  - radius 350; engorge_duration 2.0; engorge_damage 150 225 300; engorge_madness 25; knockback_reduction 40; knockback_enemy_angle_variance 60; knockback_enemy_duration 0.5; knockback_enemy_distance 250; knockback_enemy_height 300; knockback_magnitude_variance 0.6; modelscale 30; break_distance 425; shield_per_hero 0; AbilityCooldown 35; AbilityManaCost 100
- **Cosmic Horrors** (bex_cosmic_horrors) [Midway-changed]: Bogg Shuggoth expels a glob at the targeted area. The glob roots, deals damage, applies Madness, and spawns an uncontrollable Cosmic Horror for each affected enemy. Cosmic Horror attacks deal magic damage and apply Madness. They have 50% of Bex's armor and magic resistance.
  - AbilityCooldown 16; projectile_width 0; min_range 200; projectile_travel_time 0.75; secondary_projectile_time_min 0.3; secondary_projectile_time_max 0.7; horror_split_range_min 150; horror_split_range_max 250; horror_eject_range_min 250; horror_eject_range_max 400; horror_overshoot_range 150; projectile_vision 400; impact_radius 275; impact_damage 50 75 100 125; impact_madness 8; root_duration 1.0 1.5 2.0 2.5; horrors_per_hero 1; horror_split_on_death 0; horror_health 110 160 210 260; horror_lesser_health_percent 0; horror_resistance_share_percent 50; horror_damage_tooltip 18 24 30 36; horror_damage_min 16 22 28 34; horror_damage_max 20 26 32 38; horror_lesser_damage_percent 0; horror_xp_bounty 5; horror_gold_bounty_min 8; horror_gold_bounty_max 10; horror_lesser_bounty_percent 0; horror_speed 350 360 370 380; horror_attack_speed 0; horror_lifetime 14; horror_search_radius 2000; madness_on_hit 4; horror_lesser_madness_on_hit 2; building_damage_multiplier 25; AbilityManaCost 90 110 130 150
- **Cosmic Horror** (bex_cosmic_horrors_unit): 
  - AbilityManaCost 0
- **Eldritch Grasp** (bex_eldritch_grasp) [Midway-changed]: Bex manifests tentacles around an allied unit or building, grabbing all nearby enemies. The tentacles reveal and slow enemies while dealing damage and applying Madness over time. Tentacles can be snapped by moving more than 800 units away. After a delay, the tentacles pull grabbed units to the ally, dealing damage and applying Madness on impact.  Can also target enemies, grabbing other enemies around them.
  - AbilityCooldown 26 22 18 14; think_interval 0.1; duration 3.0; tentacle_range 425 475 525 575; latch_range 650 700 750 800; damage_per_second 10 15 20 25; madness_per_second 4; latch_first_tick_delay 0.25; latch_tick_count 6; tentacle_pull_to_range 150; pull_speed 1800; pull_damage 60 90 120 150; pull_madness 14; max_pull_time 2.0; stun_duration 0.0; attackspeed_slow 0; slow_pct 25 30 35 40; pull_break_distance 425; AbilityManaCost 80 90 100 110
- **Mouth of Madness** (bex_madness) [Midway-changed]: Bex and Bogg Shuggoth's attacks and abilities apply Madness to enemy heroes. Heroes that reach 100 Madness are driven Mad. Mad heroes gain attack range, attack speed, and movement speed, and automatically attack the nearest allied hero, or themselves if no ally is nearby. Forced attacks deal 35% damage plus bonus magic damage, and also apply Madness.  Enemies that cannot be disabled take a burst of 100 magic damage when driven Mad.
  - max_madness 100; debuff_duration 2.5; madness_recovery_delay 6.0; madness_recovery_rate 20.0; madness_on_hit 5; victim_madness_on_hit 10; force_attack_buffer 200; attack_speed 150; attack_range_bonus 150; attack_damage_pct 35; attack_range_min 600; bonus_magic_damage 20; movement_speed_pct 35; tick_interval 0.05; magic_resist_debuff_per_stack 0; fake_self_attack_lifetime 0.8; ability_draft_spell_damage_madness 3; display_overhead_numbers 1; display_health_bar_fx 1; absolute_no_cc_damage 100
- **Tendril from Beyond** (bex_tendril) [Midway-changed]: Bex calls upon the powers of the Dark Old Ones to summon a massive uncontrollable tentacle. The tentacle slams down in a line, dealing damage, applying Madness, and briefly slowing enemies.
  - tentacle_health 60; hits_to_destroy_tooltip 15; initial_cooldown 1.5; attack_rate_tooltip 1.5; damage 350; attack_range 800; madness_on_hit 15; slow_duration 0.25; slow_pct -100; spawn_projectile_speed 2000; attack_rate_tooltip.affix_percent_reduction 1; AbilityCooldown 60; AbilityManaCost 250
- **Tendril Slam** (bex_tendril_strike): The tendril slams down in a line, dealing damage, applying Madness, and briefly slowing enemies.
  - strike_radius 150; strike_cast_range 800; AbilityCooldown 1.5; AbilityManaCost 0

## Souvenirs (exclusive)
- **Bloated Bilesac**: Cosmic Horrors explode when they die, dealing 100% of Cosmic Horrors' Impact Damage and Madness to all enemies within its Impact Radius. Enemies hit are slowed by 100% for 0.2s. Lesser horrors explode for 50% of the damage, Madness, and slow duration. Augments: impact_pct
- **Fertile Wraps**: Enemies that die while under the effects of Eldritch Grasp have a 65% chance to spawn a Cosmic Horror. Requires Cosmic Horrors to be learned. Augments: spawn_chance
- **Curse Whistle**: Allies hit by Shriek of Shuggoth are healed for its damage value and gain 40% physical and magical lifesteal for 3s. Bex also gains the lifesteal buff while Shriek of Shuggoth is active. Augments: lifesteal_pct
- **Engorger's Orb**: The Howling Mass can be learned at level 1 and gains +1 max level. While The Howling Mass is active, each enemy Bex kills within 600 units grants +1 AoE bonus for the rest of The Howling Mass and extends its duration by 1s for captains or 0.1s for other units. Bonus duration is capped at 200% of the base duration. Augments: aoe_per_kill

## Skill augments (Common/Uncommon/Rare/Legendary)
- cosmic_horrors_impact: impact_damage 80 120 160 200; impact_radius 50 75 100 125; root_duration 0.6 0.8 1.0 1.2
- cosmic_horrors_horror_stats: horror_health 80 120 160 200; horror_damage_tooltip 15 20 25 30; horror_damage_min 15 20 25 30; horror_damage_max 15 20 25 30; horror_speed 20 30 40 50
- cosmic_horrors_AbilityCooldown_AbilityManaCost: AbilityCooldown 8 12 16 20; AbilityManaCost 4 6 8 10
- cosmic_horrors_level: additional_levels 0 0 1 2
- eldritch_grasp_damage: damage_per_second 13 20 27 34; pull_damage 100 150 200 250
- eldritch_grasp_radius_slow_snap: tentacle_range 65 100 135 170; latch_range 65 100 135 170; slow_pct 10 15 20 25; pull_break_distance 65 220 125 160
- eldritch_grasp_AbilityCooldown_AbilityManaCost: AbilityCooldown 10 15 20 25; AbilityManaCost 7 10 13 16
- eldritch_grasp_level: additional_levels 0 0 1 2
- shriek_damage_instances: damage 12 18 24 30; projectile_count 4 5 6 7
- shriek_radius: projectile_width_end 30 60 90 120; radial_blast_radius 30 60 90 120
- shriek_AbilityCooldown_AbilityManaCost: AbilityCooldown 8 12 16 20; AbilityManaCost 4 6 8 10
- shriek_level: additional_levels 0 0 1 2
- howling_mass_duration_barrier: duration 1 1.5 2 2.5; shield_base 300 400 500 600
- howling_mass_damage: damage_per_second 35 50 65 80; damage_radius 50 75 100 125; engorge_damage 100 150 200 250
- howling_mass_AbilityCooldown_AbilityManaCost: AbilityCooldown 8 12 16 20; AbilityManaCost 4 6 8 10; AbilityCooldown 8 12 16 20; AbilityManaCost 4 6 8 10
- howling_mass_level: additional_levels 0 0 0 1
- howling_mass_horror_release_threshold: horror_release_threshold 8 12 16 20
- madness_damage: bonus_magic_damage 20 30 40 50; absolute_no_cc_damage 80 120 160 200
- tendril_damage_attack_rate: damage 100 150 200 250; attack_rate_tooltip 8 12 16 20
- tendril_attack_range_slow: attack_range 75 125 175 200; slow_duration 0.2 0.3 0.4 0.5

## Valve patch notes (values above are already current)
- [December 17th] Fertile Wraps (Bex): Cosmic Horror spawn chance increased from 50% to 65%
