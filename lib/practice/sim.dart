import 'dart:async';

import 'package:flutter/foundation.dart';

import '../i18n.dart';

/// State of the pretend phone used for practice. Nothing here touches the
/// real phone: calls, texts, Wi-Fi and websites are all make-believe.
///
/// Every user action reports an event string (see [onEvent]) such as
/// `open:phone`, `dial:09171234567` or `msg:link:scam`. Practice scenarios
/// listen for these to check each step.
class PhoneSim extends ChangeNotifier {
  PhoneSim() {
    conversations = [
      SimConversation(
        id: 'liza',
        name: contacts['liza']!.name,
        number: contacts['liza']!.number,
        messages: [
          SimMessage(const Tr('Ma, kumain na po kayo?', 'Mom, have you eaten?')),
          SimMessage(const Tr('Oo anak, salamat.', 'Yes dear, thank you.'),
              fromMe: true),
        ],
        autoReply: const Tr('Mabuti po, Ma! Salamat sa text.',
            'Good to hear, Mom! Thanks for the text.'),
      ),
      SimConversation(
        id: 'mia',
        name: contacts['mia']!.name,
        number: contacts['mia']!.number,
        messages: [
          SimMessage(const Tr('Lola, dadalaw po kami sa Linggo!',
              'Grandma, we will visit on Sunday!')),
        ],
      ),
    ];
  }

  /// Reports what the user just did. Set by the practice session.
  void Function(String event)? onEvent;

  /// Language for text the phone inserts on its own (suggestions).
  AppLang lang = AppLang.fil;

  // ── navigation
  String app = 'home';

  // ── phone
  String phoneTab = 'recents'; // 'recents' | 'keypad'
  String dialed = '';
  SimCall? call;
  String _appBeforeCall = 'home';

  // ── messages
  late List<SimConversation> conversations;
  String? openConv;
  bool pickingContact = false;
  final Set<String> _typedEmitted = {};

  // ── camera & gallery
  int photos = 0;
  bool flash = false;
  bool cameraViewer = false;
  int? galleryViewer;

  // ── settings / Wi-Fi
  bool wifiPage = false;
  bool wifiOn = true;
  String? wifiConnected = 'BahayNamin';
  String? passwordFor;
  String password = '';
  bool passwordError = false;
  static const wifiPasswords = {'BahayNamin': 'bahay123', 'Kapitbahay_5G': '?'};
  static const openNetworks = {'LIBRENG_WIFI'};

  // ── browser
  bool adVisible = false;
  bool cardFormVisible = false;

  // ── keyboard
  String? focus; // 'compose' | 'password'
  bool shift = false;
  bool numbers = false;
  List<Tr> suggestions = const [];

  // ── overlays
  SimNotice? notice;
  Tr? toast;
  String? highlight;

  final List<Timer> _timers = [];
  Timer? _ticker;
  Timer? _toastTimer;
  bool _disposed = false;

  // ───────────────────────── helpers

  void _emit(String event) => onEvent?.call(event);

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// Runs [f] after [d] unless the phone has been closed.
  void later(Duration d, void Function() f) {
    _timers.add(Timer(d, () {
      if (!_disposed) f();
    }));
  }

  void showToast(Tr text) {
    toast = text;
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(milliseconds: 2500), () {
      toast = null;
      _changed();
    });
    _changed();
  }

  void notNeeded() => showToast(const Tr(
      'Hindi ito kailangan sa pagsasanay na ito.',
      'You don’t need this for this practice.'));

  void setHighlight(String? id) {
    if (highlight == id) return;
    highlight = id;
    _changed();
  }

  void showNotice(SimNotice n) {
    notice = n;
    _changed();
  }

  SimConversation? conv(String id) {
    for (final c in conversations) {
      if (c.id == id) return c;
    }
    return null;
  }

  static String formatNumber(String digits) {
    if (digits.length == 11 && digits.startsWith('09')) {
      return '${digits.substring(0, 4)} ${digits.substring(4, 7)} '
          '${digits.substring(7)}';
    }
    if (digits.length == 10 && digits.startsWith('02')) {
      return '(02) ${digits.substring(2, 6)} ${digits.substring(6)}';
    }
    return digits;
  }

  static SimContact? contactByNumber(String number) {
    for (final c in contacts.values) {
      if (c.number == number) return c;
    }
    return null;
  }

  // ───────────────────────── navigation

  void _resetApp(String a) {
    switch (a) {
      case 'phone':
        phoneTab = 'recents';
      case 'messages':
        openConv = null;
        pickingContact = false;
      case 'camera':
        cameraViewer = false;
      case 'gallery':
        galleryViewer = null;
      case 'settings':
        wifiPage = false;
        passwordFor = null;
    }
  }

  void openApp(String a) {
    if (call != null) return;
    _resetApp(a);
    app = a;
    focus = null;
    if (a == 'messages' && notice?.app == 'messages') notice = null;
    _changed();
    _emit('open:$a');
  }

  void _showHome() {
    app = 'home';
    focus = null;
    _resetApp('messages');
    _resetApp('camera');
    _resetApp('gallery');
    _resetApp('settings');
    _emit('home:shown');
  }

  void goHome() {
    if (call != null) {
      showToast(const Tr('Tapusin muna ang tawag.', 'End the call first.'));
      return;
    }
    _showHome();
    _changed();
    _emit('nav:home');
  }

  void back() {
    if (call != null) {
      showToast(const Tr('Tapusin muna ang tawag.', 'End the call first.'));
      return;
    }
    if (focus != null) {
      focus = null;
    } else if (passwordFor != null) {
      passwordFor = null;
    } else if (app == 'messages' && (openConv != null || pickingContact)) {
      openConv = null;
      pickingContact = false;
    } else if (app == 'camera' && cameraViewer) {
      cameraViewer = false;
    } else if (app == 'gallery' && galleryViewer != null) {
      galleryViewer = null;
    } else if (app == 'settings' && wifiPage) {
      wifiPage = false;
    } else if (app == 'phone' && phoneTab == 'keypad') {
      phoneTab = 'recents';
    } else if (app != 'home') {
      _showHome();
    }
    _changed();
    _emit('nav:back');
  }

  void recents() {
    notNeeded();
    _emit('nav:recents');
  }

  void tapNotification() {
    final n = notice;
    if (n == null || call != null) return;
    notice = null;
    app = n.app;
    focus = null;
    _resetApp(n.app);
    if (n.convId != null) {
      openConv = n.convId;
      conv(n.convId!)?.unread = false;
    }
    _changed();
    _emit('notif:open');
    _emit('open:${n.app}');
    if (n.convId != null) _emit('msg:open:${n.convId}');
  }

  // ───────────────────────── phone & calls

  void openKeypad() {
    phoneTab = 'keypad';
    _changed();
    _emit('phone:keypad');
  }

  void showRecents() {
    phoneTab = 'recents';
    _changed();
  }

  void pressDigit(String d) {
    if (dialed.length >= 13) return;
    dialed += d;
    _changed();
    _emit('dial:$dialed');
  }

  void deleteDigit() {
    if (dialed.isEmpty) return;
    dialed = dialed.substring(0, dialed.length - 1);
    _changed();
    _emit('dial:$dialed');
  }

  void startCall() {
    if (dialed.isEmpty) {
      showToast(const Tr('I-type muna ang numero.', 'Type the number first.'));
      return;
    }
    final number = dialed;
    final contact = contactByNumber(number);
    _appBeforeCall = app;
    call = SimCall(
      name: contact?.name ?? Tr(formatNumber(number), formatNumber(number)),
      number: number,
      status: CallStatus.dialing,
      script: contact?.script,
    );
    _changed();
    _emit('call:start:$number');
    later(const Duration(seconds: 2), () {
      if (call?.number == number && call?.status == CallStatus.dialing) {
        call!.status = CallStatus.connected;
        _startTicker();
        _changed();
        _emit('call:connected');
      }
    });
  }

  /// Makes the phone ring. Used by scenarios.
  void incomingCall({
    required Tr name,
    required String number,
    Tr? script,
    bool otpOption = false,
  }) {
    if (call != null) return;
    _appBeforeCall = app;
    focus = null;
    call = SimCall(
      name: name,
      number: number,
      status: CallStatus.incoming,
      script: script,
      otpOption: otpOption,
    );
    _changed();
    _emit('call:incoming');
  }

  void answerCall() {
    if (call?.status != CallStatus.incoming) return;
    call!.status = CallStatus.connected;
    _startTicker();
    _changed();
    _emit('call:answer');
  }

  void declineCall() {
    if (call?.status != CallStatus.incoming) return;
    call = null;
    app = _appBeforeCall;
    _changed();
    _emit('call:decline');
  }

  void endCall() {
    if (call == null || call!.status == CallStatus.incoming) return;
    call = null;
    _ticker?.cancel();
    dialed = '';
    app = _appBeforeCall;
    _changed();
    _emit('call:end');
  }

  void sayOtp() => _emit('call:say_otp');

  void callExtra() => notNeeded();

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (call?.status == CallStatus.connected) {
        call!.seconds++;
        _changed();
      }
    });
  }

  // ───────────────────────── messages

  void startChat() {
    pickingContact = true;
    openConv = null;
    _changed();
    _emit('msg:new');
  }

  void pickContact(String id) {
    final c = contacts[id]!;
    if (conv(id) == null) {
      conversations.insert(
        0,
        SimConversation(id: id, name: c.name, number: c.number, messages: []),
      );
    }
    pickingContact = false;
    openConv = id;
    focus = 'compose';
    numbers = false;
    _changed();
    _emit('msg:to:$id');
  }

  void openConversation(String id) {
    openConv = id;
    conv(id)?.unread = false;
    _changed();
    _emit('msg:open:$id');
  }

  void focusCompose() {
    focus = 'compose';
    numbers = false;
    _changed();
    _emit('msg:focus');
  }

  void sendMessage() {
    final c = openConv == null ? null : conv(openConv!);
    if (c == null || c.draft.trim().isEmpty) return;
    c.messages.add(SimMessage(Tr(c.draft.trim(), c.draft.trim()), fromMe: true));
    c.draft = '';
    focus = null;
    _typedEmitted.remove(c.id);
    _changed();
    _emit('msg:sent:${c.id}');
    final reply = c.autoReply;
    if (reply != null) {
      later(const Duration(milliseconds: 1800), () {
        c.messages.add(SimMessage(reply));
        _changed();
      });
    }
  }

  void tapLink(String convId) => _emit('msg:link:$convId');

  void deleteConversation(String id) {
    conversations.removeWhere((c) => c.id == id);
    openConv = null;
    focus = null;
    showToast(const Tr('Nabura ang mensahe.', 'Message deleted.'));
    _emit('msg:delete:$id');
  }

  void reportSpam(String id) {
    conversations.removeWhere((c) => c.id == id);
    openConv = null;
    focus = null;
    showToast(const Tr('Naiulat bilang spam at nabura.',
        'Reported as spam and deleted.'));
    _emit('msg:report:$id');
  }

  // ───────────────────────── camera & gallery

  void takePhoto() {
    photos++;
    flash = true;
    _changed();
    later(const Duration(milliseconds: 160), () {
      flash = false;
      _changed();
    });
    _emit('cam:photo');
  }

  void openThumbnail() {
    if (photos == 0) {
      showToast(const Tr('Wala pang litrato. Pindutin muna ang bilog.',
          'No photo yet. Tap the circle first.'));
      return;
    }
    cameraViewer = true;
    _changed();
    _emit('cam:thumb');
  }

  /// Index 0 is the newest photo the user took (if any).
  void openPhoto(int i) {
    galleryViewer = i;
    _changed();
    _emit(photos > 0 && i == 0 ? 'gal:open_photo' : 'gal:sample');
  }

  // ───────────────────────── settings / Wi-Fi

  void openWifi() {
    wifiPage = true;
    _changed();
    _emit('set:wifi');
  }

  void setWifi(bool on) {
    wifiOn = on;
    if (!on) wifiConnected = null;
    _changed();
    _emit(on ? 'wifi:on' : 'wifi:off');
  }

  void selectNetwork(String ssid) {
    if (!wifiOn || wifiConnected == ssid) return;
    if (!openNetworks.contains(ssid)) {
      passwordFor = ssid;
      password = '';
      passwordError = false;
      focus = 'password';
      numbers = false;
    }
    _changed();
    _emit('wifi:select:$ssid');
  }

  void focusPassword() {
    focus = 'password';
    _changed();
  }

  void cancelPassword() {
    passwordFor = null;
    focus = null;
    _changed();
  }

  void connectWifi() {
    final ssid = passwordFor;
    if (ssid == null) return;
    if (password == wifiPasswords[ssid]) {
      wifiConnected = ssid;
      passwordFor = null;
      focus = null;
      _changed();
      _emit('wifi:connected:$ssid');
    } else {
      passwordError = true;
      _changed();
      _emit('wifi:wrong_password');
    }
  }

  // ───────────────────────── browser

  void closeAd() {
    adVisible = false;
    _changed();
    _emit('ad:close');
  }

  void claimAd() => _emit('ad:claim');

  void showCardForm() {
    cardFormVisible = true;
    _changed();
  }

  void cancelForm() {
    cardFormVisible = false;
    _changed();
    _emit('form:cancel');
  }

  void submitForm() => _emit('form:submit');

  // ───────────────────────── keyboard

  void typeChar(String ch) {
    var c = ch;
    if (shift && !numbers) {
      c = c.toUpperCase();
      shift = false;
    }
    _insert(c);
  }

  void useSuggestion(Tr s) {
    if (focus != 'compose') return;
    final conv = this.conv(openConv ?? '');
    if (conv == null) return;
    final text = s.of(lang);
    conv.draft = conv.draft.trim().isEmpty ? text : '${conv.draft.trim()} $text';
    _changed();
    _checkTyped(conv);
  }

  void _insert(String c) {
    if (focus == 'compose') {
      final conv = this.conv(openConv ?? '');
      if (conv == null) return;
      conv.draft += c;
      _changed();
      _checkTyped(conv);
    } else if (focus == 'password') {
      password += c;
      passwordError = false;
      _changed();
    }
  }

  void _checkTyped(SimConversation c) {
    if (c.draft.trim().length >= 2 && _typedEmitted.add(c.id)) {
      _emit('msg:typed');
    }
  }

  void backspace() {
    if (focus == 'compose') {
      final c = conv(openConv ?? '');
      if (c == null || c.draft.isEmpty) return;
      c.draft = c.draft.substring(0, c.draft.length - 1);
    } else if (focus == 'password') {
      if (password.isEmpty) return;
      password = password.substring(0, password.length - 1);
    }
    _changed();
  }

  void toggleShift() {
    shift = !shift;
    _changed();
  }

  void toggleNumbers() {
    numbers = !numbers;
    _changed();
  }

  void keyboardDone() {
    if (focus == 'password') {
      connectWifi();
      return;
    }
    focus = null;
    _changed();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final t in _timers) {
      t.cancel();
    }
    _ticker?.cancel();
    _toastTimer?.cancel();
    super.dispose();
  }
}

class SimContact {
  final String id;
  final Tr name;
  final String number;
  final int color;

  /// What this contact says when you call them (shown on the call screen).
  final Tr? script;
  const SimContact(this.id, this.name, this.number, this.color, {this.script});
}

const Map<String, SimContact> contacts = {
  'liza': SimContact(
    'liza',
    Tr('Liza (Anak)', 'Liza (Daughter)'),
    '09171234567',
    0xFFE57373,
    script: Tr('“Hello, Ma! Narinig ko kayo. Kumusta po?”',
        '“Hi, Mom! I can hear you. How are you?”'),
  ),
  'mia': SimContact(
    'mia',
    Tr('Apo Mia', 'Grandchild Mia'),
    '09281112222',
    0xFF64B5F6,
    script: Tr('“Lola! Gusto ko lang pong mangumusta.”',
        '“Grandma! I just wanted to say hi.”'),
  ),
  'hotline': SimContact(
    'hotline',
    Tr('Bangko Bayan Hotline', 'Bangko Bayan Hotline'),
    '0288881234',
    0xFF26A69A,
    script: Tr(
        '“Bangko Bayan po ito. Ligtas po ang account ninyo. Hindi po kami '
            'humihingi ng OTP o password.”',
        '“This is Bangko Bayan. Your account is safe. We never ask for '
            'your OTP or password.”'),
  ),
};

class SimMessage {
  final Tr text;
  final bool fromMe;

  /// A pretend web address shown as a link inside the message.
  final String? link;
  SimMessage(this.text, {this.fromMe = false, this.link});
}

class SimConversation {
  final String id;
  final Tr name;
  final String number;
  final List<SimMessage> messages;
  final bool unknownSender;
  final Tr? autoReply;
  bool unread;
  String draft = '';

  SimConversation({
    required this.id,
    required this.name,
    required this.number,
    required this.messages,
    this.unknownSender = false,
    this.autoReply,
    this.unread = false,
  });
}

enum CallStatus { incoming, dialing, connected }

class SimCall {
  final Tr name;
  final String number;
  CallStatus status;
  int seconds = 0;
  final Tr? script;

  /// Shows a "Say the OTP" button (the trap in the OTP lesson).
  final bool otpOption;

  SimCall({
    required this.name,
    required this.number,
    required this.status,
    this.script,
    this.otpOption = false,
  });
}

class SimNotice {
  final String app;
  final Tr title;
  final Tr body;
  final String? convId;
  const SimNotice({
    required this.app,
    required this.title,
    required this.body,
    this.convId,
  });
}
