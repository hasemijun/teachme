import 'package:flutter/widgets.dart';

/// The two languages the app can show: Filipino (Tagalog) and English.
enum AppLang {
  fil('fil', 'Filipino'),
  en('en', 'English');

  const AppLang(this.code, this.label);
  final String code;
  final String label;

  static AppLang fromCode(String? code) =>
      code == AppLang.en.code ? AppLang.en : AppLang.fil;
}

/// A piece of text in both languages.
class Tr {
  final String fil;
  final String en;
  const Tr(this.fil, this.en);

  String of(AppLang lang) => lang == AppLang.en ? en : fil;
}

/// Holds the selected language. Saving it is done by whoever listens
/// (see main.dart), so this stays free of database code.
class LangController extends ValueNotifier<AppLang> {
  LangController(super.value);
}

/// Makes the current language available to every screen. Screens that call
/// [L.of] rebuild automatically when the language changes.
class LangScope extends InheritedNotifier<LangController> {
  const LangScope({
    super.key,
    required LangController controller,
    required super.child,
  }) : super(notifier: controller);

  static LangController controllerOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LangScope>()!.notifier!;
}

/// Small helper used by the screens: `final s = L.of(context);`
/// then `s.t('Filipino text', 'English text')` or `s.pick(tr)`.
class L {
  final AppLang lang;
  final LangController _controller;
  const L._(this.lang, this._controller);

  static L of(BuildContext context) {
    final c = LangScope.controllerOf(context);
    return L._(c.value, c);
  }

  bool get isEnglish => lang == AppLang.en;

  String t(String fil, String en) => isEnglish ? en : fil;

  String pick(Tr text) => text.of(lang);

  void set(AppLang lang) => _controller.value = lang;
}

const _weekdaysFil = [
  'Lunes', 'Martes', 'Miyerkules', 'Huwebes', 'Biyernes', 'Sabado', 'Linggo',
];
const _weekdaysEn = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
];
const _monthsFil = [
  'Enero', 'Pebrero', 'Marso', 'Abril', 'Mayo', 'Hunyo',
  'Hulyo', 'Agosto', 'Setyembre', 'Oktubre', 'Nobyembre', 'Disyembre',
];
const _monthsEn = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// "Lunes, 24 Hulyo" / "Monday, 24 July".
String longDate(DateTime d, AppLang lang) {
  final en = lang == AppLang.en;
  final day = (en ? _weekdaysEn : _weekdaysFil)[d.weekday - 1];
  final month = (en ? _monthsEn : _monthsFil)[d.month - 1];
  return '$day, ${d.day} $month';
}
