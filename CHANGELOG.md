# Changelog

## 0.2.2

- **Tab steps through the list with no setup.** While Tab has the game's Target Nearest Enemy, Kor'kron Enmity puts
  Target the next enemy in the list on it for you. Your own key bindings stay as they are, and Tab is the game's again
  if you turn the addon off. Out of a fight, Tab targets as it always did. To use another key instead, put Target the
  next enemy in the list on it in Key Bindings (AddOns, Kor'kron Enmity), and Tab goes back to the game's.

## 0.2.1

- **Fixed: the list never showed in 0.2.0.** It stopped partway through setting itself up as the game loaded it, so no
  rows appeared in fights, the box to move it didn't show and the Target the next enemy key did nothing.

## 0.2.0

- **The list now reads in letter order: A at the bottom, B above it, and so on.** Enemies join it in the order they turn
  on you or your group, and their letters follow that order. Before, an enemy standing nearby kept the spot it got when
  its nameplate first showed, so the letters could read A, C, B.
- **Enemies that aren't fighting you or your group no longer get a row** (they used to show dimmed). One joins the list,
  on top with the next letter, the moment it turns on someone on your side.
- **New key binding: Target the next enemy in the list.** Put it on Tab in the game's Key Bindings (AddOns, Kor'kron
  Enmity): each press targets the next enemy up the list, and from the top it goes back to A. After clicking a row, it
  carries on from that row. With no list on screen, the key does the game's usual Tab.

## 0.1.1

- Tidier code inside; nothing changes in game.

## 0.1.0

- **First version.** An enmity list for fights: every enemy within 20 yards gets a row with your threat on it (your lead
  over second place while it's on you, how close you are to pulling it while it isn't), a letter (A to Z in the order
  enemies join the fight, kept for the whole fight; in a group, the leader's letters for everyone), its health bar with
  its name, and its cast bar while it casts. Your target's row glows. Click a row to target that enemy; mouseover macros work on
  the rows. Drag it into place and lock it.
