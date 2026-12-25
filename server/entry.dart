// অনলাইন সার্ভার (Supabase Edge Function) এই ফাইল থেকে বানানো JS চালায়।
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';
import 'package:khelaghor/engine/engine.dart';

@JS('khelaServe')
external set _serve(JSFunction f);

void main() {
  final r = Random.secure();
  String f(String q) => jsonEncode(serve(jsonDecode(q) as S, r));
  _serve = f.toJS;
}
