# لعبة زاوية — iOS

تطبيق آيفون للعبة «زاوية» يفتح النسخة الحية من اللعبة داخل التطبيق:
https://omardevelper062.github.io/zawya-game/

- تسجيل الدخول والتقدّم ولوحة الصدارة (Firebase) تنحفظ على الجهاز وتبقى بعد إغلاق التطبيق.
- الروابط الخارجية (يوتيوب وغيره) تنفتح في Safari.
- بدون إنترنت تظهر شاشة عربية مع زر «إعادة المحاولة».
- اسحب من طرف الشاشة للرجوع/التقدّم، واسحب لتحت للتحديث.

## البناء والتثبيت

1. ملف `.github/workflows/build-ipa.yml` يبني نسخة غير موقّعة على GitHub Actions
   (macos-15) ويحزمها في `zawya-game.ipa` كـ artifact وrelease.
   ملاحظة: تطبيق Muse على GitHub ما عنده صلاحية workflows، فهذا الملف يُلصق
   من متصفح عمر: في المستودع **Add file ← Create new file**، الاسم
   `.github/workflows/build-ipa.yml`، والصق محتوى الملف، ثم **Commit**.
   أول ما ينحفظ يبدأ البناء تلقائيًا (ويشتغل أيضًا مع كل push على `main`).
2. نزّل `zawya-game.ipa` من تبويب **Releases** (أو من artifact البناء).
3. ثبّته على الآيفون عبر **Sideloadly** أو **AltStore** بحساب Apple ID الشخصي،
   وفعّل وضع المطوّر والوثوق بالتطبيق مثل ما عملت مع «عنوان قطر».
   التوقيع المجاني ينتهي بعد 7 أيام ويحتاج تجديدًا عبر Sideloadly.

## ملاحظة تسجيل الدخول

تسجيل الدخول بـ Google داخل WKWebView قد يقيّده Google أحيانًا
(رسالة «هذا المتصفح أو التطبيق قد لا يكون آمنًا»). إذا صار هيك، استخدم
**تسجيل الدخول بالبريد الإلكتروني** داخل اللعبة — يشتغل وينحفظ عادي.

---

## Technical (English)

SwiftUI + WKWebView wrapper around the live Zawya game, iOS 16+, version 1.0,
bundle ID `com.omaryakan.zawyagame`, display name «لعبة زاوية».

- `ZawyaGame/ContentView.swift` — `WKWebView` with JavaScript enabled,
  `WKWebsiteDataStore.default()` (persistent cookies/localStorage, so the
  Firebase session and progress persist), `allowsInlineMediaPlayback`,
  back/forward swipe gestures, pull-to-refresh, estimated-progress bar,
  Arabic offline/error view with retry. Link-activated navigations to hosts
  other than `omardevelper062.github.io` and the Firebase/Google auth hosts
  (`accounts.google.com`, `*.firebaseapp.com`, `*.googleapis.com`,
  `*.gstatic.com`) open in Safari; `target="_blank"` / `window.open()` to
  internal/auth hosts load in the same web view (Firebase popup flow),
  external ones go to Safari. Non-http(s) schemes (`mailto:`, `tel:`) are
  handed to the system.
- `ZawyaGame.xcodeproj` — hand-written project + shared scheme (same pattern
  as qatar-address-ios), `GENERATE_INFOPLIST_FILE = YES` with `INFOPLIST_KEY_*`
  for display name, orientations (portrait + landscape on iPhone) and status
  bar style. No permission usage descriptions: the app needs none.
- `.github/workflows/build-ipa.yml` — macos-15 runner, generates the 1024×1024
  icon programmatically (dark navy, gold Z, blue ring — game palette),
  builds unsigned (`CODE_SIGNING_ALLOWED=NO`), packages `Payload/ZawyaGame.app`
  into `zawya-game.ipa`, uploads it as an artifact and a GitHub release asset.
  The Muse GitHub App has no `workflows` permission, so this file must be
  created once from Omar's browser (see Arabic steps above).

Google sign-in inside WKWebView may be restricted by Google
("this browser or app may not be secure"); email/password login in the game
is the fallback and persists normally.
