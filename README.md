# HelloRogue

A lean, opinionated ability manager for WoW Classic Era Rogues. It follows your dominant talent tree, swaps securely into an opener grid while stealthed, recommends the next useful action, and keeps energy, combo points, both weapon swings, range, and weapon coatings in one compact cluster.

HelloRogue never casts automatically. Every action comes from a secure button you click or bind.

## What it does

- **Spec-aware layouts.** Assassination, Combat, and Subtlety have dedicated combat grids. Learned hybrid talents collapse within their row, and Combat wins tied talent-point totals.
- **Secure stealth bar.** Entering Stealth or Vanish swaps to Pick Pocket, Cheap Shot, Ambush, Garrote, Sap, Distract, and Premeditation without insecure combat-time changes.
- **Practical PvE recommendations.** A gold pulse marks the best builder or finisher for leveling and dungeons. Riposte and interrupts are reactive hard cues; major cooldowns use softer reminders.
- **Rogue telemetry.** Energy, five combo-point pips, main- and off-hand swing timers, melee range, GCD/cooldown sweeps, Slice and Dice/Rupture timers, and a compact player cast bar.
- **Weapon coatings.** Configure each hand for Instant, Deadly, Wound, Crippling, Mind-numbing, or Weapon Stone. The buttons use the highest available rank, show inventory and duration, and warn when a coating is missing or expiring.
- **Position-following keybinds.** `/hr keys` binds physical slots so keys remain stable while talents collapse or stealth changes the visible actions.

## Commands

- `/hr` — show help; `/hr config` opens settings.
- `/hr bars [on|off]` and `/hr castbar [on|off]` — toggle the cluster or player cast bar.
- `/hr pos [lock|unlock|reset]` — move or reset the cluster.
- `/hr keys` — edit bindings; `/hr keys clear|reset` manages them.
- `/hr coat <mh|oh> <type>` — select `none`, `instant`, `deadly`, `wound`, `crippling`, `mind-numbing`, or `stone`.
- `/hr reset` — reset saved variables and reload.

## Recommendation defaults

The normal priority is Riposte, refresh Slice and Dice at two or more combo points, apply/refresh Rupture at four or more points on healthy targets, Eviscerate once maintenance is satisfied or the target is low, then build. Subtlety prefers Hemorrhage when learned; other builds recommend Sinister Strike. Backstab remains available for manual use because Classic Era cannot reliably report whether you are behind the target. Kick alerts independently during an interruptible cast, with Gouge as the available fallback.

Expose Armor and control/cooldown buttons remain available but do not displace the default damage recommendation.

## Caveats

- Classic Era only; other game versions are unsupported.
- English spell, talent, item, and aura names are used in this release.
- The Classic API cannot reliably determine whether you are behind a target. HelloRogue therefore does not automatically recommend Backstab; positional attacks remain available for manual use.
- Temporary-enchant APIs expose presence and remaining duration, not a reliable coating identity. Applying a configured coating replaces the existing one; HelloRogue does not guess poison immunity.
- Weapon Stone chooses sharpening stones for blades and weightstones for maces. Unsupported weapon types show no usable stone.
- Standalone, Blizzard and third-party action bars remain untouched except for the optional player cast-bar replacement. With HelloUI enabled, HelloUI suppresses central bars 1-3 while this cluster is visible and places an untouched cluster in their bottom-centre space.

Released under the [MIT License](LICENSE).
