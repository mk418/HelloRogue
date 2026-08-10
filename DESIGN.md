# HelloRogue — Design

HelloRogue is the Rogue companion to HelloWarrior and HelloDruid: a zero-config, additive Classic Era combat cluster built on secure action buttons.

## Secure state and layout

The dominant talent tree is detected out of combat from points spent in Assassination, Combat, and Subtlety; Combat wins ties. Each spec has a prepared combat slot map. Talent-only actions collapse within their declared physical row, never across a row boundary.

A `SecureHandlerStateTemplate` owns the `[stealth] stealth; combat` driver. Every button preloads `macrotext-combat` and `macrotext-stealth`; the restricted state snippet swaps only those attributes and visibility. Talent, spellbook, inventory, and coating changes refresh protected data out of combat or after `PLAYER_REGEN_ENABLED`.

The header shows combo points, energy, both swing timers, and the detected spec. A utility row holds Stealth, Vanish, Sprint, Evasion, Blind, both coating buttons, and active racials. The three-row combat grid sits below it. The player cast bar and range readout sit above the cluster.

## Recommendations

`Helper:Compute(spec)` evaluates a hostile target, energy affordability, combo points, player Slice and Dice, player-owned Rupture, target health, Riposte's parry window, cooldowns, and target casts.

The practical leveling/dungeon priority is:

1. Riposte during its combat-log proc window.
2. Slice and Dice at two or more points when missing/within three seconds and the target is above 35% health.
3. Rupture at four or more points when missing/within three seconds and the target is above 40% health.
4. Eviscerate at four or more points when the target is low or Rupture is healthy.
5. Hemorrhage for Subtlety, otherwise Sinister Strike. Backstab stays available but is never selected automatically because Classic Era has no reliable behind-target query.

Kick is an independent hard interrupt cue; Gouge is used only when Kick is unavailable. Cold Blood, Blade Flurry, Adrenaline Rush, and Preparation are soft independent cues and never replace the recommended GCD. Expose Armor and situational controls are intentionally not automated recommendations.

## Weapon coatings

Coating choices are stored per hand and per character. Item-ID catalogs are ordered highest-rank first. Secure macros use the selected consumable and then inventory slot 16 or 17. A generic Weapon Stone choice inspects the equipped weapon subtype and chooses sharpening stones for blades or weightstones for maces.

`GetWeaponEnchantInfo` supplies presence and remaining duration. Buttons show the selected consumable's bag count, enchant minutes, and a hard warning when missing or within five minutes of expiry. No combat-log immunity inference or exact enchant-name claim is made.

## Modules

- `Core.lua`, `Config.lua`, and `Keybinds.lua` provide lifecycle, commands, saved state, settings, movement, and secure override bindings.
- `Abilities.lua`, `SpecIndicator.lua`, and `Helper.lua` define layouts and recommendation state.
- `ActionBar.lua`, `Coatings.lua`, `SwingTimer.lua`, and `CastBar.lua` provide secure actions and telemetry.

HelloRogue remains additive when used alone. With HelloUI present it registers
the combat cluster; HelloUI owns the optional suppression of central bars 1-3
and supplies their bottom anchor. Existing dragged positions remain untouched,
and hiding the cluster or disabling HelloUI restores the configured stock bars.

Plain-Lua tests cover deterministic logic. Secure state, restricted execution, temporary-enchant application, and Blizzard cast-bar ownership require an in-client Classic Era smoke test.
