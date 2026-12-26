![The title page of Rift and the Storybook of Life](docs/title.jpg)

### [Download the latest release](https://github.com/AieatAssam/letter-game/releases/latest)

Rift and the Storybook of Life is a running and spelling game for iPhone and iPad. A storm called Rift has torn the words out of the Storybook of Life. You and your loyal wolf run through five worlds to win them back, and the colour comes home with every word.

| Paper World | Kingdom of Ink |
| --- | --- |
| ![Running down a torn paper path between folded flowers](docs/paper.jpg) | ![The Ink Kraken rising from brush-painted waves](docs/ink.jpg) |
| **Thread Woods** | **Glass City** |
| ![A dusky wood of felt trees, buttons and lanterns](docs/thread.jpg) | ![The Glass Phoenix above a stained glass hall](docs/glass.jpg) |
| **The Paper Naiad** | **Rift's Kingdom** |
| ![The Paper Naiad among paper waves](docs/naiad.jpg) | ![Rift, a tear in the page with angry eyes](docs/rift.jpg) |

## How to play

- **Run:** swipe sideways to change lane, up to jump and down to slide. Every run is laid out differently.
- **Catch creatures:** copy the arrows to win back the word they guard. They drop letters from it for the boss fight.
- **Fight a boss:** tap letters to spell a word, then swipe up to throw it. Longer words and words that suit the world hit harder. British and American spellings both work.
- **Dodge:** when the purple line fills, the boss strikes. Jump, crouch or step aside, depending on what it throws.
- **Howl:** stuck for a word? The wolf looks through your letters and lays a real word out for you, once in every boss fight.
- **Look back:** after a boss, see every word you threw, what it means and how hard it hit.
- **Shop:** coins buy clothes for the hero and help the wolf grow.

**Set your own challenge:** pick Gentle, Steady, Brave or Heroic separately for running and for spelling, from the map, the pause page or Settings. Harder levels have longer worlds and trickier bosses, and three-letter words only tap a boss. You can change it at any time and keep your progress.

## Download and install

The [latest release](https://github.com/AieatAssam/letter-game/releases/latest) has an unsigned IPA for sideloading. You need to sign it before installation.

A separate release job builds a signed app for TestFlight when the Apple signing and App Store Connect credentials are configured.

## Run from source

You need [Godot 4.8](https://godotengine.org/download). From the repository root, import the included assets and launch the game. Drag with the mouse to swipe.

```sh
godot --path game --headless --import
godot --path game
```

### Put it on your iPhone or iPad

On a Mac with Xcode, the Godot export templates and an Apple Development certificate:

1. Run `sh tools/ios_signed.sh --project`.
2. Open `build/ios/rift.xcodeproj` in Xcode.
3. Plug in the device, choose it at the top of the window and press Run.

Without `--project` the script builds a signed app from the command line. The iOS Simulator cannot run the game, because it lacks graphics features the engine needs.

For an App Store build, run `sh tools/store_build.sh ios PROFILE` with the App Store provisioning profile and signing certificate in your keychain. You get `build/store/rift.ipa`.

## Releases

Every push to `main` builds and publishes a release. Versions are `vYYYY.M.D.N`, where N restarts each day. The `testflight` job needs these repository secrets: `APPLE_CERTS_P12`, `APPLE_CERTS_PASSWORD`, `APPLE_IOS_PROFILE`, `ASC_KEY_P8`, `ASC_KEY_ID` and `ASC_ISSUER_ID`. [store/README.md](store/README.md) says what goes in each, and holds everything for the App Store page.

## Tests

`sh tools/verify.sh` lets a robot play all five worlds and their bosses without drawing anything. `game/scripts/rack_check.gd` checks that every turn has useful words at every level. `game/scripts/swipe_check.gd` checks that one swipe is one move. To watch the robot play, run `godot --path game -- --bot --fresh`.

`tools/store_shots.sh` retakes the App Store pictures. `tools/shots.sh` takes pictures of any scene, and `tools/flicker.py` looks for flicker between frames. The picture tools need Python with numpy, scipy and Pillow. Set `PYTHON` if it is not your default `python3`.

## Licence

[Apache License 2.0](LICENSE) covers the code and the project's own art. It does **not** cover the music in `game/audio/music/` or the narration in `game/audio/voice/`, which may not be reused or redistributed apart from the game.

## Credits

- **Game concept and gameplay design** by E.A.
- **Pictures:** made with OpenAI image generation, then cut out and rigged by the scripts in `tools/`.
- **Music and narration:** made with [ElevenLabs](https://elevenlabs.io), with music by Eleven Music.
- **Word meanings:** simple ones written for the game, the rest from [WordNet 3.1](https://wordnet.princeton.edu/), Princeton University ([licence](game/words/WORDNET-LICENSE.txt)).
- **Fonts:** Libre Franklin, Marcellus and Newsreader, SIL Open Font License 1.1.
- **Engine:** [Godot Engine](https://godotengine.org/license), MIT licence.
