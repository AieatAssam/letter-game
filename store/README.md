# App Store Connect setup

Fill in the shared fields here once, then use [app-store/listing.md](app-store/listing.md) for the iPhone and iPad version page.

The support and privacy links only work once this folder is on `main`.

## 1. Create the record
**Apps → + → New App**

| Field | Value |
|---|---|
| Platforms | iOS |
| Name | `Rift and the Storybook of Life` (exactly 30 characters, the most Apple allows; if it's taken, try `Rift: The Storybook of Life`) |
| Primary language | English (U.K.) |
| Bundle ID | `net.aieat.riftstorybook` (register it first under **Certificates, Identifiers & Profiles → Identifiers** if it isn't in the list) |
| SKU | `riftstorybook` |
| User access | Full |

Do this before adding the secrets in step 7. Uploads fail until the record exists.

## 2. App Information

| Field | Value |
|---|---|
| Subtitle | `Run, spell and beat the storm` |
| Primary category | Games, with subcategories **Word** and **Adventure** |
| Secondary category | Leave empty |
| Content rights | Yes, it contains third-party content, and you have the rights (ElevenLabs audio, OpenAI pictures, WordNet meanings, open-licence fonts) |
| License agreement | Apple's standard one |

## 3. Age rating

| Question | Answer | Why |
|---|---|---|
| Cartoon or fantasy violence | **Infrequent** | Each world ends in a boss fight where words are thrown at a storybook creature, which is then set free. Nobody is shown hurt |
| Realistic violence, horror, and every other content question | None | There is none |
| Gambling, simulated gambling, contests | None | Coins are won by running and spelling, never by chance |
| Loot boxes | No | Clothes and wolf stages have fixed prices in coins earned by playing |
| Messaging, user content, social media, web access, ads | No | The game is offline and single-player. The hero's name is never shown to anyone else |
| Parental controls, age checks | No | There are none |
| Made for Kids | No | Choosing it adds stricter rules, and later updates must keep to them even if you change your mind |

The rating agreed for this app is **9+**, which "Infrequent" should give. App Store Connect shows the result before you save. Do not answer "None": it would give 4+, and a reviewer who meets a boss could send it back.

Outside the Kids category, Apple doesn't allow "for kids", "for children" or anything like it in the name, subtitle, screenshots or description. The listing avoids it.

## 4. App Privacy

| Field | Value |
|---|---|
| Privacy policy URL | `https://github.com/AieatAssam/letter-game/blob/main/store/PRIVACY.md` |
| Do you or your partners collect data? | **No, we do not collect data from this app** |

Then press **Publish**. This was checked against the code: the game's scripts have no networking at all.

## 5. Pricing and Availability

| Field | Value |
|---|---|
| Price | Free (0.00) |
| Availability | All countries. See the China mainland note below |
| Apple Vision Pro | Untick. The game hasn't been tested on it |
| iPhone and iPad app on Mac | Untick. The game hasn't been tested that way |

**China mainland:** answer **No** to the generative AI and encrypted messaging declarations: the game generates nothing while it runs and has no messaging. Games are also asked for a Chinese game approval number (ISBN), and some apps for an ICP filing number. If App Store Connect insists on a number you don't have, untick China mainland and release everywhere else.

## 6. Business and compliance
- **Agreements:** accept the free apps agreement under **Business**. Tax and bank details are only for paid apps.
- **EU trader status:** you have to declare it even for a free app. Apple says a hobbyist with no commercial aim may not count as a trader, but the choice is yours to make. Traders must publish an address, phone number and email.
- **Encryption:** already answered inside the builds, so you shouldn't be asked.
- **Accessibility labels:** optional. Leave them for later; each needs testing on a device first.

## 7. Signing secrets and TestFlight
The release workflow uses the same secret names as cyber-race. Add them under **Settings → Secrets and variables → Actions → Repository secrets**. There are no repository variables to set.

| Secret | What goes in it | Same value as cyber-race? |
|---|---|---|
| `APPLE_CERTS_P12` | The Apple Distribution certificate and key, exported as `.p12`, then base64 | Yes |
| `APPLE_CERTS_PASSWORD` | The password of that `.p12` | Yes |
| `APPLE_IOS_PROFILE` | An **App Store** provisioning profile, as base64 | **No.** Make a new one for `net.aieat.riftstorybook`, with the same certificate |
| `ASC_KEY_P8` | The App Store Connect API key: the whole text of the `.p8` file, not base64 | Yes |
| `ASC_KEY_ID` | That key's ID | Yes |
| `ASC_ISSUER_ID` | The issuer ID shown above the list of keys | Yes |

GitHub never shows a saved secret again, so copy the shared values from your own files, not from cyber-race's settings. cyber-race also has `APPLE_MAC_PROFILE`, `APPLE_DEVID_P12` and `APPLE_DEVID_PASSWORD`. Those are for its Mac version and aren't needed here.

The profile can go straight from the file:

```sh
base64 -i Rift_App_Store.mobileprovision | gh secret set APPLE_IOS_PROFILE -R AieatAssam/letter-game
```

Once the secrets are set, a build goes to TestFlight after each push to `main`. Create an internal group, add yourself and install through the TestFlight app. Internal testing doesn't need a public listing.

## 8. Submit
On the version page, fill in the listing, pick a build and press **Add for Review**. **The version number must match the build**: App Store Connect starts at 1.0, but builds are numbered by date, such as 2026.12.26.

## Replacing the pictures
Run `tools/store_shots.sh` on a Mac after visual changes. It lets a robot play the real game up to each moment and saves every picture at Apple's exact size. To retake only some, name them: `tools/store_shots.sh store/app-store 04-ink:ipad-13 header`. App Store Connect accepts at most ten screenshots per size, as JPEG or PNG without transparency.
