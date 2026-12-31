# Submitting Gospel Help 1.0

Everything App Store Connect asks for, in the order it asks. Text to paste is in [`metadata/`](metadata/), images are in [`screenshots/`](screenshots/). Apple's rules were checked on December 28, 2026.

## 1. Before you submit

These can get the app rejected, or can't be undone by a new build alone.

- [ ] **Settle content rights.** App Store Connect asks you to confirm you have the rights to, or are otherwise permitted to use, the third-party content the app shows. Apple can ask for proof (guidelines 5.2.1 and 5.2.2). Where to look:
  - Conference talks, the handbook and the modern scripture editions: the [Church's terms of use](https://www.churchofjesuschrist.org/legal/terms-of-use). Requests go to [permissions.churchofjesuschrist.org](https://permissions.churchofjesuschrist.org), with a stated reply time of about 45 days.
  - BYU Speeches: its [FAQ on copyright](https://speeches.byu.edu/faq/). Contact speeches@byu.edu.
  - The King James text is in the public domain in the United States.
- [ ] **Make the support address work.** The Support and Privacy pages say `support@gospel.help`, but the domain had no mail set up on December 28. Its DNS is on Cloudflare, so Cloudflare's Email Routing can forward it to your inbox for free. To use another address, change `client/src/lib/contact.ts`. Send a test message.
- [ ] **Read the Privacy Policy** (`client/src/pages/privacy.tsx`). It makes promises in your name: to delete someone's logs when they ask, and that logs have no fixed deletion date.
- [ ] **Merge and deploy the website**, then open <https://gospel.help/privacy> and <https://gospel.help/support> in a private window. Until this is deployed, both addresses redirect to the home page, and the app links to them.
- [ ] **Keep the API awake during review.** On Render's free plan it sleeps when idle, and a reviewer may take a slow first search for a broken app. Use a paid instance for the week, or have an uptime monitor request `https://api.gospel.help/` every 10 minutes.
- [ ] **Check Ask has budget.** It closes for everyone once the day's `ASK_DAILY_BUDGET_USD` ($3 by default) is spent. A reviewer who finds it closed can't test it.
- [ ] **Try the build on a real iPhone.** It has only been run in simulators here.

## 2. Create the app

[App Store Connect](https://appstoreconnect.apple.com) › Apps › **+** › New App. You need a paid Apple Developer Program membership, with the latest agreements accepted under Business.

| Field | Value |
|---|---|
| Platform | iOS |
| Name | `Gospel Help` |
| Primary language | English (U.S.) |
| Bundle ID | `help.gospel.app` |
| SKU | `gospel-help-ios` |
| User access | Full access |

If the bundle ID isn't listed, register it under [Identifiers](https://developer.apple.com/account/resources/identifiers/list) (no capabilities needed), or archive once in Xcode, which registers it. If the name is taken, try `Gospel Help: Scripture Search` (29 of 30 characters).

## 3. Upload the build

This Mac has no signing certificate yet, so sign in first: Xcode › Settings › Accounts › **+**, using the account on team `292YXBC864`. Xcode creates the certificate when you distribute.

1. Open `ios/GospelHelp.xcodeproj`. Choose the **GospelHelp** scheme and **Any iOS Device (arm64)**.
2. Product › **Archive**.
3. In the Organizer: **Distribute App** › **App Store Connect** › Upload.
4. Wait for the email saying processing is done. Then pick the build on the version page.

Version is `1.0`, build `1`. Every later upload needs a higher build number: change `CURRENT_PROJECT_VERSION` in `ios/project.yml` and run `xcodegen`.

Export compliance is already answered in the build (`ITSAppUsesNonExemptEncryption = NO`: it only uses HTTPS and Apple's own hashing).

## 4. App Information

| Field | Value |
|---|---|
| Subtitle | [`subtitle.txt`](metadata/en-US/subtitle.txt) |
| Primary category | Reference |
| Secondary category | Books |
| Content rights | **Yes**, it shows third-party content. Confirm the rights only if you've settled the first item in section 1. |
| License agreement | Apple's standard one |

### Age rating

Recommended answers. They should come out at **13+**, which fits a library that includes the whole Bible and a privacy policy that says the app isn't directed at children under 13.

| Question | Answer | Why |
|---|---|---|
| Parental controls, age assurance | No | |
| Unrestricted web access | No | Links open in the browser |
| User-generated content, social media | No | Nothing is posted; share links go person to person |
| Messaging and chat | No | Ask is one question to an AI, not contact between people |
| Shared location, advertising | No | |
| Alcohol, tobacco or drug references | Infrequent | Scripture and talks mention them |
| Mature or suggestive themes | Infrequent | Some scripture passages |
| Realistic violence | Infrequent | Wars and killings, told in text |
| Dating and relationships, AI companion | None / No | Ask answers one question at a time |
| Everything else | None / No | |
| Made for Kids | No | |

## 5. App Privacy

Privacy Policy URL: `https://gospel.help/privacy`

"Do you collect data from this app?" **Yes**. Select these four, and for each: **linked to the user: Yes**, **used for tracking: No**.

| Data type | What it is | Purposes |
|---|---|---|
| Search History | Searches, with filters | App Functionality, Analytics |
| Other User Content | Questions typed into Ask | App Functionality, Analytics |
| Device ID | IP address: logged with searches and questions, and used to limit how fast requests come in | App Functionality, Analytics |
| Other Diagnostic Data | App and iOS version, timing, errors | App Functionality, Analytics |

Why "linked": the server stores the IP address beside each search (`api/db.py`, `log_query`) and question (`api/ask.py`, `log_ask`). Apple has no "IP address" type; it says to choose by how you use it. These match `PrivacyInfo.xcprivacy` in the app. Google Analytics is only on the website, so it doesn't belong here.

## 6. Pricing and availability

| Field | Value |
|---|---|
| Price | Free |
| Availability | All countries **except China mainland**, where religious apps and AI services need government licences |
| EU trader status | Required even if you don't sell in the EU. A free hobby app is usually **not a trader**, but it's your legal declaration. Traders' contact details are shown publicly. |

## 7. The version page (1.0)

| Field | Source |
|---|---|
| Promotional text | [`promotional_text.txt`](metadata/en-US/promotional_text.txt) (can be changed later without review) |
| Description | [`description.txt`](metadata/en-US/description.txt) |
| Keywords | [`keywords.txt`](metadata/en-US/keywords.txt) |
| Support URL | `https://gospel.help/support` |
| Marketing URL | `https://gospel.help` |
| Copyright | [`copyright.txt`](metadata/copyright.txt). Use the name on your developer account. |
| What's New | Not asked for on a first version |

The keywords leave out "LDS" and "BYU" because Apple rejects trademarks in metadata, though people do search for them.

### Screenshots

Upload each folder in order. The first three are the ones people see in search results.

| Folder | App Store Connect slot | Size | |
|---|---|---|---|
| `screenshots/iphone-medium` | iPhone, medium display (6.3") | 1206 × 2622 | **Required** |
| `screenshots/ipad-13` | iPad 13" display | 2752 × 2064 | **Required** |
| `screenshots/iphone-large` | iPhone, large display (6.9") | 1320 × 2868 | Optional |
| `screenshots/duo-outer` | iPhone Duo, outer display | 1398 × 2034 | Optional; adds a "made for iPhone Duo" badge. Apple requires Duo screenshots from April 2027. |

They're real captures of the app with a caption added. To redo them: `./capture.sh`, then `node render.mjs`. For the Duo's inner display, unfold it in the Simulator window, run `./capture.sh duo-inner`, then render.

### App Review information

| Field | Value |
|---|---|
| Sign-in required | No |
| Contact | **You fill this in**: first and last name, phone with country code (`+1…`), and an email you'll check |
| Notes | [`review_information/notes.txt`](metadata/review_information/notes.txt) |

### Release

Choose **Manually release this version**, so you can check the website and API once it's approved, then press Release.

## 8. Submit

**Add for Review**, then **Submit to App Review**. Apple hadn't posted holiday dates for 2026 that I could find, but late-December reviews have often run to several days, so don't promise a launch date.

If it's rejected, the likeliest reasons are:

| Guideline | What to do |
|---|---|
| 5.2.1 / 5.2.2, content rights | Reply with the written permission, or resubmit without the content in question |
| 5.1.2(i), third-party AI | Point to the permission screen in the Ask tab and section 5 of this guide |
| 2.1, app didn't work | Usually the API was asleep. Reply that it's running and ask them to retry |
| 4.2, minimum functionality | Point to offline saving, the iPad split view, in-context reading and cited answers |
