# NoScroll

An iPhone app that puts a **pause screen** in front of Instagram, Snapchat, YouTube (or any app you pick),
so you open them on purpose instead of out of habit.

## How it works

1. Open NoScroll → allow Screen Time access → pick the apps to pause.
2. When you open one of those apps, you see:
   **"Pause. Are you opening Instagram on purpose, or out of habit?"**
   - **Out of habit, close it** → closes the app (counts as a win)
   - **I need it** → second screen: *"Still want Instagram? You've already unlocked 3 times today."*
     - **Yes, 5 minutes** → the app unlocks for 5 minutes of use, then locks again automatically
     - **No, close it** → closes the app (also a win)
3. The NoScroll app shows today's wins and unlocks.

Built with Apple's Screen Time APIs (FamilyControls, ManagedSettings, DeviceActivity). Everything stays on
the phone: no servers, no accounts, no data collected.

### Project layout

| Folder | What it is |
|---|---|
| `App/` | The main app (settings, app picker, today's stats) |
| `Shared/` | Settings and lock/unlock logic used by everything |
| `ShieldConfiguration/` | Draws the pause screen |
| `ShieldAction/` | Handles taps on the pause screen buttons |
| `ActivityMonitor/` | Re-locks the apps when your unlock time runs out |
| `project.yml` | Project definition (turned into an Xcode project in the cloud by XcodeGen) |
| `.github/workflows/build.yml` | Cloud build on a Mac provided by GitHub |

## Building without a Mac

### Step 1: Check it compiles (free)
1. Create a free GitHub account and a new repository, then push this folder to it.
2. Every push runs the **Build** workflow (Actions tab) on a cloud Mac and checks the code compiles.
   Public repos get unlimited free build minutes. Private repos get about 200 macOS minutes a month free.

### Step 2: Put it on YOUR iPhone (needs the $99/year Apple Developer Program, no approval wait)
1. **Join** the Apple Developer Program at developer.apple.com/programs.
2. **Request Family Controls distribution access now** (only needed later for TestFlight, but it's slow):
   developer.apple.com/contact/request/family-controls-distribution. Request it for all 4 bundle IDs below.
3. **Pick your bundle prefix**, e.g. `com.yourname.noscroll`.
4. In **developer.apple.com → Certificates, Identifiers & Profiles → Identifiers**:
   - Create an **App Group**: `group.com.yourname.noscroll`
   - Create 4 **App IDs**, each with the **App Groups** (pick the group above) and **Family Controls** capabilities:
     `com.yourname.noscroll`, `com.yourname.noscroll.ShieldConfiguration`,
     `com.yourname.noscroll.ShieldAction`, `com.yourname.noscroll.ActivityMonitor`
5. In **App Store Connect → Users and Access → Integrations → App Store Connect API**, create a key with the
   **Admin** role. Download the `.p8` file (only possible once). Note the Key ID and Issuer ID.
6. In this GitHub repo → **Settings → Secrets and variables → Actions**, add:
   - Secrets: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (paste the whole .p8 file contents),
     `TEAM_ID` (developer.apple.com → Membership details)
   - Variable: `BUNDLE_PREFIX` = `com.yourname.noscroll`
7. In this GitHub repo → **Settings → Pages → Source**: choose **GitHub Actions**.
8. **Find your iPhone's UDID** (a long ID Apple uses to recognize your phone). Without a Mac, either plug it into a
   Windows PC with the Apple Devices app / iTunes, or use a UDID website such as udid.tech in Safari
   (it installs a temporary profile you can delete afterwards).
9. **Actions → Build → Run workflow**: mode = `phone`, paste your UDID into `register_udid`.
   (Next time, leave `register_udid` empty.)
10. When it finishes, open **https://YOUR-GITHUB-NAME.github.io/NoScroll/** in Safari on your iPhone → **Install**.
11. First time only: **Settings → Privacy & Security → Developer Mode → On** (the iPhone restarts), then open NoScroll.

### Step 3: Share with friends and family (after Apple approves Family Controls)
1. In **App Store Connect → Apps → +**, create the app using bundle ID `com.yourname.noscroll`.
2. **Actions → Build → Run workflow**: mode = `testflight`.
3. After about 10–30 minutes the build appears in App Store Connect → TestFlight. Add testers (up to 10,000).
   They install the **TestFlight** app and get NoScroll from there. The first external build gets a quick Apple review.

Note: "phone" builds only install on iPhones registered in step 9 (up to 100 per year) and last about a year.

## Known limits (v1)
- Unlocking unlocks **all** paused apps at once for the unlock time.
- Apple requires background schedules of at least 15 minutes, so an unlock ends after your chosen minutes of
  *use*, or after ~15 minutes of clock time, whichever comes first (longer for 30-minute unlocks).
- "Protection on" can be switched off in the app. Adding friction to turning it off is a good next feature.
- After tapping "Yes", the pause screen goes away and you continue in the app.

## Ideas for next versions
- Per-app unlocks and daily unlock limits
- A 10-second breathing countdown before unlocking
- Weekly "time saved" summary and streaks
- Schedules (e.g. fully locked after 11 pm)
