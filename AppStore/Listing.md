# Rift Delvers App Store listing

What sets Rift Delvers apart, in this order: **the rift shifts mid-floor** (the map you cleared tears open behind you), **blessings combine** (two from each of two schools unlock their combo), and **one ranked daily dungeon** that's the same for everyone. Lead with the first one in the subtitle, the icon and the first screenshot: it is the thing other twin-stick dungeon crawlers don't do. Every claim here matches the code:

- No in-app purchases and no ads. Gems are earned in runs, not bought.
- No sign-up. The only network use is Game Center (leaderboards and achievements, optional) and iCloud sync of progress through Apple's key-value storage, with the Apple ID already on the device. Everything plays offline.
- Same dungeon for everyone on the daily run and seed codes: rooms, foes, bosses, chests, drops, and which room breaches and how, all follow the seed (the rolls are unit-tested).
- The daily's ranked run is played blind: practice opens only after it, and practice pays no gems.

Say "plays offline" and "no sign-up", not "no network": Game Center and iCloud sync use it when they're available.

## Name and subtitle

| Field | Text | Length |
|---|---|---|
| Name | Rift Delvers | 12 / 30 |
| Subtitle | The dungeon shifts as you play | 30 / 30 |
| Subtitle (alternate) | Roguelike where the map tears | 29 / 30 |
| Name (alternate) | Rift Delvers: Shifting Dungeon | 30 / 30 |

Keywords (100 max), not repeating words from the name or subtitle: `roguelike,roguelite,twin stick,shooter,pixel,daily challenge,dungeon crawler,loot,bullet hell,offline`

## Promotional text (170 max)

> Halfway through every floor the rift shifts: a room tears open into a breach of rift foes. Seal it for a prize. Build two blessing schools into a combo. One blind daily run.

## Description (opening, the part shown before "more")

> The rift doesn't hold still. A meter fills as you clear rooms, and at half a floor the rift shifts under you: a room tears open into a breach (a horde, an elite den, an unstable breach to seal against the clock, or a treasure hoard), and a gate opens to reach it. Seal it for a blessing or a weapon, or press on to the portal.

Then, as short paragraphs:

- **Build, don't just stack.** 30 blessings in five schools: Fire, Frost, Storm, Blood and Clockwork. Hold two from each of two schools and their combo appears, one for every pair: Thermal Shock, Wildfire, Blizzard, Cauterize and six more. The blessing screen shows what your next combo needs. Each hero leans toward a school.
- **90 weapons**, from a service pistol to a singularity engine: whips, rockets, mines, beams, orbiting blades. The legendary and mythic ones are unsealed with gems and logged in your Codex.
- **Six heroes**, each with a skill: a shield, a dash, a flame nova and more.
- **The daily run.** One dungeon for everyone each day, with a twist like Gold Rush or Glass Cannon. One blind ranked attempt, then unlimited practice, a streak, and a spoiler-free result grid to share.
- **Seed codes.** Six letters, the same dungeon for a friend.
- **Heat.** Win to unlock harder runs, up to Heat 5, for a bigger score.
- **Genesis mode.** Train with the Mentor, take on trials and face the true final boss.
- Plays offline, no ads, no in-app purchases. Controllers and keyboards supported. Game Center leaderboards and achievements, iCloud sync.

## Icon

The new icon (`Tools/MakeIcon.swift` draws it) is the rift shift itself: a top-down dungeon map split along a glowing tear, the lower half shifted away, a breach room lit magenta, and the rift's eye looking through. No knight, no gun: the old icon (helmet, red plume, big gun) read as a Soul Knight clone at a glance.

At home-screen size the map reads more strategy than action. After launch, use Product Page Optimization to test it against a variant with a small hero and a few bullets near the tear, and keep whichever converts better.

## First screenshot

In landscape only the first screenshot shows in search, and people give a product page about seven seconds, so it has to make the case alone.

- **Screen:** the moment of a rift shift in a busy floor. The magenta "THE RIFT SHIFTS" banner, the screen tinted pink, the minimap showing the breach room in magenta, a rift gate glowing beside the hero, and a few foes and bullets on screen. Capture with `RD_AUTOPLAY=1` or play to half a floor; the shift happens when half the fights are cleared.
- **Headline (large):** The dungeon shifts as you play.
- **Line under it:** Seal the breach. Claim the prize.

## Screenshots 2 to 6

| # | Screen | Caption |
|---|---|---|
| 2 | A breach fight: rift foes, an elite, the hero mid-skill | Rift foes pour through the breach |
| 3 | The blessing choice with a gold "COMBO" card in the middle | Build two schools into a combo |
| 4 | The Coral Leviathan in the Sunken Grotto, boss bar and a bullet pattern | Eight bosses to face |
| 5 | The daily run start screen: hero, today's rule, streak, countdown | One dungeon for everyone, every day |
| 6 | The weapon codex page with discovered weapons | 90 weapons to find |

## Preview video (works on mute)

The App Store autoplays previews **with the sound off**, so captions carry it.

| Time | On screen | Caption |
|---|---|---|
| 0–3 s | The rift shift: banner, pink flash, minimap breach lights up | The dungeon shifts as you play |
| 3–7 s | Stepping through a rift gate into the breach, doors slamming | Breaches tear open mid-floor |
| 7–11 s | Clearing the breach, "BREACH SEALED", the blessing cards | Seal it for a prize |
| 11–15 s | Picking a combo card, then Wildfire chaining flames through a crowd | Mix schools into combos |
| 15–19 s | A boss falling, chest opening on a legendary weapon | 90 weapons, 8 bosses |
| 19–23 s | Daily start screen, then the share grid | One ranked daily dungeon |
| 23–25 s | End card: icon and name | Plays offline. No ads. |

## App Privacy answers

- **Data collection:** Data Not Collected. Progress synced through the player's own iCloud key-value storage and Game Center scores are not collected by the developer.
- **Privacy manifest:** `RiftDelvers/PrivacyInfo.xcprivacy` declares no tracking, UserDefaults (reason CA92.1, the app's own saves) and system boot time (reason 35F9.1, audio timing).
- **Before submitting:** in the developer account, create the `com.alexanderyoon.RiftDelvers` App ID with Game Center and iCloud (key-value storage), then the leaderboards (`rd.daily`, `rd.adventure`, `rd.genesis`) and the 14 achievements (`rd.ach.*`, listed in `RiftDelvers/Achievements.swift`).
