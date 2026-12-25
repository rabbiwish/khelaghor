import '../lib/engine/naam.dart';

/// ভুল অক্ষরে বসানো শব্দ খোঁজে।
void main() {
  for (final l in Naam.letters) {
    for (final c in Naam.words(l)) {
      for (final w in c) {
        if (!Naam.starts(w, l)) print('$l: $w');
      }
    }
  }
}
