# খেলাঘর

এক Flutter অ্যাপে বারোটা খেলা: চোর-ডাকাত-পুলিশ-বাবু, লুডু, ষোলো গুটি, বাঘবন্দি, সাপলুডু, নাম-দেশ-ফুল-ফল, কাটাকুটি, ঘর দখল, কলব্রিজ, ২৯, দাবা ও ক্যারম। কম্পিউটারের সঙ্গে, এক ফোনে, বা অনলাইনে রুম কোড দিয়ে।

### [⬇ অ্যান্ড্রয়েড অ্যাপ নামাও (APK)](https://github.com/rabbiwish/khelaghor/releases/latest/download/khelaghor.apk)

আইফোন বা কম্পিউটারে: https://chor-dakat-police.vercel.app (আইফোনে Safari-তে খুলে Share, তারপর "Add to Home Screen")

## ভেতরে কী আছে

- `lib/engine/` খেলার নিয়ম (শুধু Dart)। অ্যাপ আর সার্ভার দুটোই এটা ব্যবহার করে।
- `lib/ui/` পর্দা, `lib/session.dart` অনলাইন সংযোগ।
- `server/` Vercel-এর গেম সার্ভার (`/api/khela`)। রুমগুলো Supabase প্রজেক্ট `chor-dakat-police`-এ; টেবিলের SQL সেখানকার migrations তালিকায় আছে।
- `KHELA_SECRET` Vercel-এর environment variable, আর তার SHA-256 Supabase-এর `game.kg_secret` টেবিলে।

## পরীক্ষা
    flutter test test/engine_test.dart
    flutter test test/ui_test.dart

## নতুন ভার্সন
1. `pubspec.yaml`-এ version বাড়ান (যেমন 1.0.1+2)।
2. `flutter build apk --release --target-platform android-arm,android-arm64`, তারপর APK-টা `build/khelaghor.apk` নামে কপি করুন।
3. `flutter build web --release`
4. `sh tool/pack.sh build/site.tgz`; `build/output` ফোল্ডারটাই Vercel-এর তৈরি প্যাকেট (`.vercel/output`)।

## হারানো যাবে না
`android/khelaghor.keystore` আর `android/key.properties`। এগুলো ছাড়া আগের ইনস্টল করা অ্যাপ আপডেট করা যাবে না। কাউকে দেবেন না।
