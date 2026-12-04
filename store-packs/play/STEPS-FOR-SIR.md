# Google Play Store — steps for Sir (one-time setup, ~20 minutes + review wait)

⚠️ Play Console needs a one-time US$25 developer fee (Google's rule — cannot be avoided).
Muse cannot pay this or verify your identity — these steps are yours. Everything else is ready in this folder.

## Step 1 — Create the developer account (10 min)
1. On your phone or laptop open: https://play.google.com/console/signup
2. Sign in with hjkg67773@gmail.com
3. Choose account type: **Personal**
4. Developer name: **Nikith Padmanabhuni**
5. Pay the **US$25 one-time fee** (card/UPI — Google's charge, never refundable)
6. Complete identity verification when asked (government ID + address) — Google may take 1–2 days

## Step 2 — Create the app (5 min)
1. Play Console → **Create app**
2. App name: **SkillSwap Campus**
3. Default language: **English (India)**
4. App or game: **App** · Free or paid: **Free**
5. Tick both declarations → **Create app**

## Step 3 — Closed testing FIRST (required for new personal accounts)
Google requires new personal accounts to run a closed test with **at least 12 testers for 14 consecutive days** before production. Start this immediately — it is the longest step.
1. Left menu → **Testing → Closed testing → Create track**
2. Upload `app-release.aab` from this folder
3. Add 12+ tester email addresses (classmates/friends with Gmail) → Save → Review → Start rollout
4. Share the opt-in link with your testers; each must tap **Become a tester** and install
5. Keep 12 testers opted in for **14 days**, then apply for production access in the console

## Step 4 — Store listing (copy from listing-texts.md in ../shared)
1. **Grow → Store presence → Main store listing**
2. Short description + full description: copy from `../shared/listing-texts.md`
3. App icon: `../shared/icon-512.png` (also in store-assets)
4. Feature graphic: `../shared/feature-graphic-1024x500.png`
5. Phone screenshots: upload all files in `../shared/screenshots/`
6. Category: **Education** · Contact email: **hjkg67773@gmail.com** · Website: **https://skillswap-campus-e41d7.web.app**

## Step 5 — App content declarations
1. **Policy → App content** — complete every item:
   - Privacy policy URL: **https://skillswap-campus-e41d7.web.app/privacy**
   - App access: provide the reviewer login from `../shared/reviewer-access.md`
   - Ads: **No ads**
   - Content rating: answer the questionnaire (answers in `../shared/listing-texts.md`) → Everyone
   - Target audience: **18+** (college students; not for children)
   - Data safety: answers in `../shared/listing-texts.md` (collects name/email/activity for app functionality; encrypted in transit; deletion in-app)
   - Account deletion URL: **https://skillswap-campus-e41d7.web.app/privacy** (deletion section)
   - Financial features: **None**

## Step 6 — Production release (after 14-day closed test)
1. **Release → Production → Create new release** → upload the same `app-release.aab`
2. Release notes: copy from `../shared/listing-texts.md`
3. Review → Start rollout (use staged rollout 20% → 100%)

## Files in this pack
- `app-release.aab` — the Play Store upload file (signed)
- `app-release.apk` — same app as APK (backup)
- `../shared/` — icon, feature graphic, screenshots, listing texts, reviewer access

🔑 The signing keystore is at `~/workspace/projects/skillswap-app/keystore/` — **never lose it**: without it you cannot update the app on Play Store.
