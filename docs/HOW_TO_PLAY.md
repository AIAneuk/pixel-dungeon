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

## What to look for when you test

- Does moving and rolling feel smooth and responsive?
- Can you see every enemy attack coming? Red shapes show where an attack
  will land: a cone for Skeletons, a line for Bone Archers, a long bar for
  Grave Brutes.
- Is the lantern fun? Your light shrinks over time. Walk into a brazier to
  refill it. Enemies inside your light take extra damage (yellow numbers).
- Do you want "one more run" after you die?

Tell Claude in the project what felt good, what felt bad, and anything that
broke. Screenshots or short screen recordings help a lot.
