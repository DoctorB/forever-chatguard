# Changelog

All notable changes to Forever ChatGuard. Versions follow `MAJOR.MINOR.PATCH`;
pre-releases carry an explicit `-alpha.N` / `-beta.N` suffix.

## 1.2.2 - 2026-12-11

### Fixed

- **Blocking and always showing a player now works however you type the
  name.** `/fcg block bob` now also catches messages from "Bob", and
  `/fcg allow ALICE` keeps showing "Alice". Names you already added are
  updated once when you log in, and entries that differed only in capital
  letters become one. Names in your lists are now shown in small letters.
- Commands accept capital letters after `/fcg` too, for example
  `/fcg term Add gold`. The word you add keeps the letters you typed.
- If a button in the settings or quarantine window runs into a problem, you
  now get one short line in chat instead of the game's error window, and
  chat stays as it was.

## 1.2.1 - 2026-12-09

### Fixed

- Settings window: the line with this session's numbers fits on one line,
  and the on/off switches are easier to read at a glance.

## 1.2.0 - 2026-12-09

### New

- **Cleaner settings window.** A new flat, dark look. The top of the window
  tells you in one sentence what ChatGuard is doing right now, for example
  "Filtering 3 channels" or "Observing 3 channels: nothing is hidden", with
  how many messages it checked and hid this session.
- **Remove your words with one click.** Your words are shown as small tags:
  click the cross on a tag to remove that word. Type a new word and press
  Enter (or click Add) to add it.
- **Clearer quarantine window.** Every message shows a written label,
  HIDDEN or WOULD HIDE, followed by the author, the channel, the time, the
  start of the text and the reason, with "Show text" and "Always show
  author" next to it.

## 1.1.0 - 2026-11-09

### New

- **The same advert in several channels is shown only once.** Some players
  paste the same message into Trade, General and other channels at the same
  time. Type `/fcg dup channels on` and you will see it just once. It is off
  until you turn it on, and `/fcg dup channels off` turns it off again.

## 1.0.2 - 2026-11-05

### Changed

- **Live WoW Forever client:** the installation instructions point to the
  live client folder `World of Warcraft\_forever_\Interface\AddOns\`
  instead of the beta folder. No change to filtering or settings.

## 1.0.1 - 2026-10-21

### New

- **Add-on icon:** the AddOns list at character selection shows the
  ChatGuard shield instead of the question mark.

## 1.0.0 - 2026-10-14

**First release for WoW Forever.** Keep public chat readable without losing a
single real conversation.

### New

- **Observe first:** on first start nothing is hidden. ChatGuard lists what it
  would hide, so you can judge it before turning filtering on.
- **Repeated messages:** the same text from the same player in the same channel
  within 30 seconds (5–120) is hidden. Prices and item links count, so
  "10g" and "100g" are different messages.
- **Burst limit** (off by default): more than 5 messages in 10 seconds from one
  player in one channel.
- **Your own terms** (off by default): literal words or phrases, with a preview.
  No built-in word list.
- **Allow and block lists** for authors, including names with a surname.
- **Quarantine:** every hidden message stays viewable for the session with time,
  channel, author and reason; show the full text or allow the author in one click.
- **Channel choice** in the settings panel: Trade, General, custom channels,
  Say and Yell. Whispers, party, raid, guild and system messages are never touched.
- **One decision per message**, however many chat windows show it.
- English and Italian interface.

### Safety

- No network, telemetry, automatic messages or reports; chat text is never
  saved to disk.
- If anything goes wrong inside the addon, messages are shown as usual.
  After repeated internal errors filtering pauses until `/fcg on`.

### Compatibility

WoW Forever 1.60.1 (Interface 16001).

Author: DoctorB
