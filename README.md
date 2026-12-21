# Donathon Timer

UniChat plugin for donathon and subathon streams: a countdown timer that gains time and points from Twitch bits, YouTube donations and memberships.

Requires UniChat >= 1.5.0-rc.5.

## Widgets

- `timer`: remaining time, timer status, total points and a `2x` badge when double mode is on. Shows a notification for each donation, membership and gift. The points label and notification texts are widget fields.
- `display`: current settings, timer status, total points, total time and double mode.

## Time and points

Each event amount is divided by the threshold, rounded down, and multiplied by the "to add" value:

- Twitch bits (Twitch Bits settings): number of bits.
- YouTube donations (Donate settings): donation value.
- Memberships (Sponsorship settings): 1 per membership; for gifts, the number of gifted memberships.

With the defaults, 250 bits add 2 points and 14 minutes.

Double mode doubles the minutes added by events. Points and manual additions are not doubled.

Paused time is not counted: `resume` continues the countdown from where it stopped.

Bits, donations and memberships count only while the timer is running or paused. When the time runs out, the timer stops: they no longer count and `!donathon begin` starts a new donathon without `reset`. After the time runs out, `addminutes` and `addseconds` restart the timer with the added time remaining; `addpoints` adds points without restarting it. Before `begin` or after `reset`, `addminutes` and `addseconds` do not start the timer.

## Commands

Typed in chat. `begin` and `reset` are for the broadcaster only; the other commands also work for moderators.

| Command                           | Effect                                                             |
| --------------------------------- | ------------------------------------------------------------------ |
| `!donathon begin`                 | Starts the timer with 3 hours and 0 points. Timer must be stopped. |
| `!donathon reset`                 | Stops the timer and clears time and points.                        |
| `!donathon pause`                 | Pauses the running timer.                                          |
| `!donathon resume`                | Resumes the paused timer.                                          |
| `!donathon double`                | Turns double mode on or off.                                       |
| `!donathon addminutes <minutes>`  | Adds minutes to the timer.                                         |
| `!donathon addseconds <seconds>`  | Adds seconds to the timer.                                         |
| `!donathon addpoints <points>`    | Adds points.                                                       |
| `!donathon set <setting> <value>` | Changes a setting.                                                 |

## Settings

Editable on the plugin settings page or with `!donathon set`, using the setting name or its alias. Values are whole numbers: thresholds >= 1, "to add" values >= 0.

| Settings page                       | Setting                         | Alias   | Default |
| ----------------------------------- | ------------------------------- | ------- | ------- |
| Sponsorship -> Points -> Threshold  | `sponsorship_points_threshold`  | `spt`   | 1       |
| Sponsorship -> Points -> To add     | `sponsorship_points_to_add`     | `spta`  | 1       |
| Sponsorship -> Minutes -> Threshold | `sponsorship_minutes_threshold` | `smt`   | 1       |
| Sponsorship -> Minutes -> To add    | `sponsorship_minutes_to_add`    | `smta`  | 5       |
| Twitch Bits -> Points -> Threshold  | `twitch_bits_points_threshold`  | `tbpt`  | 100     |
| Twitch Bits -> Points -> To add     | `twitch_bits_points_to_add`     | `tbpta` | 1       |
| Twitch Bits -> Minutes -> Threshold | `twitch_bits_minutes_threshold` | `tbmt`  | 100     |
| Twitch Bits -> Minutes -> To add    | `twitch_bits_minutes_to_add`    | `tbmta` | 7       |
| Donate -> Points -> Threshold       | `donate_points_threshold`       | `dpt`   | 7       |
| Donate -> Points -> To add          | `donate_points_to_add`          | `dpta`  | 1       |
| Donate -> Minutes -> Threshold      | `donate_minutes_threshold`      | `dmt`   | 1       |
| Donate -> Minutes -> To add         | `donate_minutes_to_add`         | `dmta`  | 1       |

## License

This project is free and open source under the [Eclipse Public License 2.0](./LICENSE).
