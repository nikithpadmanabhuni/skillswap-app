# Amazon Appstore — steps for Sir (FREE, ~15 minutes)

Amazon Appstore publishing is completely free. Muse cannot create the account for you (your Amazon login + identity) — everything else is ready in this folder.

## Step 1 — Create the free developer account (5 min)
1. Open: https://developer.amazon.com/apps-and-games
2. Sign in with your Amazon account (or create one with hjkg67773@gmail.com)
3. Click **Create your free account** / **Sign up** → accept the Amazon Developer Services Agreement
4. Company/developer name: **Nikith Padmanabhuni**
5. Skip tax/payment setup (app is free — choose "free app" options; bank details not needed for free apps)

## Step 2 — Add the app (10 min)
1. Developer Console → **Add a New App → Android**
2. App title: **SkillSwap Campus**
3. Category: **Education**
4. Upload `app-release.apk` from this folder
5. Upload icon `../shared/icon-512.png` (512×512) and screenshots from `../shared/screenshots/`
6. Short + full description: copy from `../shared/listing-texts.md`
7. Price: **Free** · Countries: **All** (or India first)
8. Privacy policy URL: **https://skillswap-campus-e41d7.web.app/privacy**
9. Support email: **hjkg67773@gmail.com**
10. Submit for review (Amazon usually reviews in 1–3 days)

## Notes
- Amazon Appstore works on Fire tablets and Android phones with the Amazon Appstore app installed.
- Use the **APK** (not the AAB) for Amazon.
- When you update the app later, upload the new APK with a higher version number — same signing key (`~/workspace/projects/skillswap-app/keystore/`).
