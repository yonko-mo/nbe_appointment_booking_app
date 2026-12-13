# Security rules tests

Tests `../firestore.rules` on the local Firestore emulator. Nothing here reaches
a real Firebase project: every project ID starts with `demo-`.

Requires Node.js, the Firebase CLI and Java 21 or later.

```
npm install
npm test
```

If the system Java is older, Android Studio ships a newer one. In PowerShell:

```
$env:Path = "C:\Program Files\Android\Android Studio\jbr\bin;$env:Path"
npm test
```

The emulator's clock cannot be set, so tests of fixed moments (the booking
window, Cairo midnight, summer time) load the same rules with only the body of
`now()` replaced.
