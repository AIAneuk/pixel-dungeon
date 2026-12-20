# How to try Lanternfall

GitHub builds the game for you every time the code changes. You never need
to install Godot or any coding tools just to play.

## On your Android phone

1. On your phone, open
   **https://github.com/AIAneuk/pixel-dungeon/releases/tag/latest**
   (this page appears after the first change is approved and merged).
2. Under **Assets**, tap **Lanternfall.apk** to download it.
3. Open the downloaded file. Android will warn that it comes from an unknown
   source. Tap **Settings**, turn on **Allow from this source** for your
   browser (or Files app), go back, and tap **Install**.
4. If Google Play Protect shows a warning, tap **More details** and then
   **Install anyway**. This happens for every app that is not from the Play
   Store yet.
5. Open **Lanternfall** from your app list and turn the phone sideways.

New test builds install over the old one, so you can repeat these steps
whenever there is an update.

### Trying a build before you approve it

Each pull request is built too. On the pull request page, open the
**Checks** tab, choose **Build game**, scroll to **Artifacts** and download
**Lanternfall-Android** (you must be signed in to GitHub). It downloads as a
zip: open it in your phone's Files app, then tap the `.apk` inside and
follow steps 3 to 5 above.

## On a Windows PC

1. Open **https://github.com/AIAneuk/pixel-dungeon/releases/tag/latest**.
2. Download **Lanternfall-Windows.zip**.
3. Right-click the zip, choose **Extract All**, then open the new folder.
4. Double-click **Lanternfall.exe**. If Windows shows "Windows protected
   your PC", click **More info** and then **Run anyway**.

## Controls

| Action | Phone | Keyboard | Gamepad |
|---|---|---|---|
| Move | Touch and drag on the left half of the screen | WASD or arrow keys | Left stick |
| Attack (hold) | ATK button | J or Space | A |
| Dodge roll | ROLL button | K or Shift | B |
| Shield bash (stuns) | BASH button | L | X |
| Drink potion | POT button | Q | Y |
| Pause | II at top right | Esc or P | |

On a PC you can also click the on-screen buttons with the mouse.

## How a run works

You walk through the **Gloomwood**, a dark forest of mossy ruins, one level
at a time. Each level has clearings where zombie wizards sleep. Wake them,
defeat them all, and the **waystone** at the end of the road lights up; a
little gold arrow points the way. Touch it to go to the next level.

| Level | What waits there |
|---|---|
| 1. Gloomwood Edge | Rotting Acolytes |
| 2. The Sunken Graves | Acolytes and Grave Mages |
| 3. Ruins of the Hex Order | Acolytes, Mages and Plague Hulks |
| 4. The Deep Dark | Everything, in bigger groups |
| 5. Mossrot's Sanctum | **Archmage Mossrot**, the boss |

Between levels a **mossy shrine** offers three relics; pick one. Relics
stack, so your choices shape how you play (stronger sword, faster rolls, a
slower-burning lantern, healing on kills, and more).

The game **saves every time you reach a new level**. If you close the app
or get a phone call, you carry on from that level with your relics. If you
die, you lose everything, the save is wiped, and you start again at level 1.

## The enemies

- **Rotting Acolyte**: shambles up and claws. A red cone shows where it
  will strike.
- **Grave Mage**: keeps its distance and throws green skull bolts. A red
  line shows its aim.
- **Plague Hulk**: big and slow, then charges in a straight line. A long red
  bar shows its path. If it hits a wall it is dazed.
- **Archmage Mossrot**: makes dead hands burst from the ground (red rings),
  rushes at you (red bar; he is dazed if he hits a wall), and below half
  health raises Acolytes to help him.

## What to look for when you test

- Does moving and rolling feel smooth and responsive?
- Can you always see attacks coming?
- Is the lantern fun? Your light shrinks over time. Walk into a campfire to
  refill it. Enemies inside your light take extra damage (yellow numbers).
- Does the forest feel dark and alive? Is it ever too dark to play?
- Do you want "one more run" after you die?

Tell Claude in the project what felt good, what felt bad, and anything that
broke. Screenshots or short screen recordings help a lot.
