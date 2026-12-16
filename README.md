# Kor'kron Enmity

An enmity list for WoW: Forever, in the spirit of Final Fantasy XIV's: while you're in a fight, every enemy near you
that's fighting you or your group gets a row, and the list grows upward as more join, the first at the bottom.

Each row, left to right:

- **Your threat on that enemy.** While it's attacking you, how far ahead of second place you are: 200% means you have
  twice the threat of whoever is next, so a number falling toward 100% means someone is catching up. While it's
  attacking someone else, how close you are to pulling it: at 100% it turns on you.
- **Its letter**, A to Z in the order enemies join the fight, so your group can call targets ("kill C"). The list is in
  the same order, so it reads A, B, C… from the bottom up. A letter stays with its enemy for the whole fight and isn't
  given out again: if B dies you see A and C, and the next one to join is D. Your next fight starts again at A. **In a
  group, the leader's letters count for everyone** who has Kor'kron Enmity: an enemy only you can see is passed to the
  leader's, which gives it the next letter. The group's next fight, once everyone is out of combat, starts again at A.
  (On the other players' lists, enemies that joined at the same moment can sit in a slightly different order.)
- **Its health bar**, with its name inside. A gold outline marks the one you're targeting.
- **Its cast bar**, to the right, while it casts: orange if you can interrupt it, grey if you can't.

Enemies near you that aren't fighting you or your group don't get a row. One joins the list, on top with the next
letter, the moment it turns on someone on your side. A listed enemy that drops out of the fight (running home, say)
shows dimmed.

## Using it

- **Left-click a row** to target that enemy.
- **Tab through the list:** each press of Tab targets the next enemy up the list, A, B, C…, and from the top it goes
  back to A; a new fight starts again at A. After you click a row, Tab carries on from that row; if you pick a target
  another way (clicking the enemy itself), it carries on from the last row it picked. With no list on screen (out of a
  fight, or nobody near), Tab targets as the game's usually does. This needs no setup: while Tab has the game's Target
  Nearest Enemy, Kor'kron Enmity puts **Target the next enemy in the list** on it for you, without changing your key
  bindings. To use another key instead, put Target the next enemy in the list on it in the game's Key Bindings (under
  AddOns, Kor'kron Enmity), and Tab goes back to the game's.
- **Mouseover macros work on the rows**, so you can mark enemies from the list, for example with a macro like
  `/tm [@mouseover] 8` (skull) on a key while you point at a row.
- When you first log in, a box shows where the list sits: **drag it** where you want the list (it grows up from the
  bottom), then click **Lock**. Locked, the list shows only in a fight.

## Commands

- `/ke lock`: keep the list in place.
- `/ke unlock`: show the box again to move it (not during a fight).
- `/ke range on` / `/ke range off`: in fights, list only the enemies within 20 yards (on to start with), or every
  enemy whose nameplate the game shows.

## Good to know

- The list is built from enemy nameplates, so **enemy nameplates must be turned on** (the V key).
- The 20-yard limit works by setting the game's nameplate distance to 20 yards as a fight starts and putting yours
  back when it ends, so during fights your enemy nameplates also show only within 20 yards. Out of fights, your own
  distance (and any addon that relies on it, such as a quest guide's target finder) is untouched. `/ke range off`
  leaves it alone in fights too.
- The game doesn't let addons move or lock the list during a fight: do that between fights.
- **What is shared:** in a group, Kor'kron Enmity tells the other players' copies which letter each enemy has, by the
  game's ID for that enemy, over the game's hidden addon channel (nothing shows in chat). Nothing else is sent. Where
  the game hides enemies' IDs from addons, nothing is sent and each player sees their own letters.
