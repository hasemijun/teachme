// Plays every lesson's practice on the pretend phone, and renders every
// phone screen to catch layout problems. Run with: flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teachme/i18n.dart';
import 'package:teachme/practice/scenarios.dart';
import 'package:teachme/practice/session.dart';
import 'package:teachme/practice/sim.dart';
import 'package:teachme/practice/sim_view.dart';
import 'package:teachme/theme.dart';

Future<void> wait(WidgetTester t, int ms) =>
    t.pump(Duration(milliseconds: ms));

void dial(PhoneSim sim, String number) {
  for (final d in number.split('')) {
    sim.pressDigit(d);
  }
}

void main() {
  late PracticeSession ses;
  PhoneSim start(String lesson) {
    ses = PracticeSession(practiceScenarios[lesson]!);
    return ses.sim;
  }

  /// Runs a practice test, then closes the session so no timers are left.
  void practice(String name, Future<void> Function(WidgetTester t) body) {
    testWidgets(name, (t) async {
      await body(t);
      ses.dispose();
    });
  }

  practice('calls', (t) async {
    final sim = start('tawag');
    ses.showHint();
    expect(sim.highlight, 'app:phone');
    sim.openApp('phone');
    expect(sim.highlight, isNull);
    sim.openKeypad();
    dial(sim, '09171234567');
    sim.startCall();
    await wait(t, 2500);
    expect(sim.call!.status, CallStatus.connected);
    sim.endCall();
    await wait(t, 1600);
    expect(sim.call!.status, CallStatus.incoming);
    sim.declineCall(); // wrong: asked to answer
    expect(ses.mistakes, 1);
    await wait(t, 1600 + 1600);
    expect(sim.call?.status, CallStatus.incoming, reason: 'rings again');
    sim.answerCall();
    sim.endCall();
    expect(ses.finished, isTrue);
    expect(ses.score, ses.total - 2); // one hint, one mistake
  });

  practice('texting', (t) async {
    final sim = start('text');
    sim.openApp('messages');
    sim.startChat();
    sim.pickContact('liza');
    expect(sim.focus, 'compose');
    sim.typeChar('h');
    sim.typeChar('i');
    sim.sendMessage();
    expect(ses.finished, isTrue);
    expect(ses.score, ses.total);
    await wait(t, 2000);
    expect(sim.conv('liza')!.messages.last.fromMe, isFalse, reason: 'reply');
  });

  practice('photos', (t) async {
    final sim = start('litrato');
    sim.openApp('camera');
    sim.takePhoto();
    await wait(t, 200);
    sim.openThumbnail();
    sim.goHome();
    sim.openApp('gallery');
    sim.openPhoto(0);
    expect(ses.finished, isTrue);
    expect(ses.score, ses.total);
  });

  practice('wifi', (t) async {
    final sim = start('wifi');
    expect(sim.wifiConnected, isNull);
    sim.openApp('settings');
    sim.openWifi();
    sim.setWifi(true);
    sim.selectNetwork('LIBRENG_WIFI'); // mistake
    expect(ses.mistakes, 1);
    sim.selectNetwork('BahayNamin');
    for (final c in 'bahay12'.split('')) {
      sim.typeChar(c);
    }
    sim.connectWifi(); // wrong password: a mistake on the next step
    expect(ses.mistakes, 2);
    sim.typeChar('3');
    sim.connectWifi();
    expect(sim.wifiConnected, 'BahayNamin');
    sim.back(); // leaves the Wi-Fi page
    sim.back(); // leaves Settings -> home
    expect(ses.finished, isTrue);
    expect(ses.score, ses.total - 2);
  });

  practice('fake messages', (t) async {
    final sim = start('pekeng_mensahe');
    await wait(t, 1000);
    expect(sim.notice, isNotNull);
    sim.tapNotification(); // completes "open it" and "open the message"
    expect(ses.index, 2);
    sim.tapLink('scam'); // mistake
    sim.reportSpam('scam');
    sim.openConversation('liza');
    sim.focusCompose();
    sim.useSuggestion(sim.suggestions.first);
    sim.sendMessage();
    expect(ses.finished, isTrue);
    expect(ses.mistakes, 1);
    expect(ses.score, ses.total - 1);
  });

  practice('suspicious links', (t) async {
    final sim = start('link');
    await wait(t, 1000);
    sim.openApp('messages');
    sim.openConversation('bank_fake');
    sim.deleteConversation('bank_fake');
    sim.back();
    expect(sim.app, 'home');
    sim.openApp('bank');
    expect(ses.finished, isTrue);
    expect(ses.score, ses.total);
  });

  practice('ads', (t) async {
    final sim = start('patalastas');
    sim.openApp('browser');
    sim.claimAd(); // mistake
    sim.closeAd();
    await wait(t, 800);
    expect(sim.cardFormVisible, isTrue);
    sim.submitForm(); // mistake
    sim.cancelForm();
    sim.goHome();
    expect(ses.finished, isTrue);
    expect(ses.mistakes, 2);
  });

  practice('otp', (t) async {
    final sim = start('otp');
    await wait(t, 1300);
    expect(sim.call?.status, CallStatus.incoming);
    sim.declineCall(); // allowed, no penalty, rings again
    expect(ses.mistakes, 0);
    expect(ses.feedback, FeedbackKind.retry);
    await wait(t, 1600 + 1300);
    sim.answerCall();
    await wait(t, 1000);
    expect(sim.notice, isNotNull, reason: 'OTP text arrives');
    sim.sayOtp(); // mistake
    sim.endCall();
    sim.openApp('phone');
    sim.openKeypad();
    dial(sim, '0288881234');
    sim.startCall();
    await wait(t, 2500);
    expect(sim.call!.script, isNotNull);
    sim.endCall();
    expect(ses.finished, isTrue);
    expect(ses.mistakes, 1);
    expect(ses.score, ses.total - 1);
  });

  // Renders every screen of the pretend phone in both languages.
  for (final lang in AppLang.values) {
    practice('renders all phone screens (${lang.code})', (t) async {
      ses = PracticeSession(practiceScenarios['tawag']!);
      final sim = ses.sim;
      await t.pumpWidget(LangScope(
        controller: LangController(lang),
        child: MaterialApp(
          theme: buildTheme(),
          home: Scaffold(
            body: Center(child: FittedBox(child: PhoneSimView(sim: sim))),
          ),
        ),
      ));
      Future<void> show(void Function() change) async {
        change();
        await t.pump();
        expect(t.takeException(), isNull);
      }

      await show(() => sim.openApp('phone'));
      await show(() {
        sim.openKeypad();
        dial(sim, '09171234567');
      });
      await show(sim.startCall);
      await wait(t, 2100);
      await show(sim.endCall);
      await show(() => sim.incomingCall(
            name: const Tr('Hindi kilalang numero', 'Unknown number'),
            number: '09170001111',
            otpOption: true,
            script: const Tr('“Basahin ang OTP.”', '“Read me the OTP.”'),
          ));
      await show(sim.answerCall);
      await show(sim.endCall);
      sim.conversations.insert(
        0,
        SimConversation(
          id: 'scam',
          name: const Tr('+63 998 765 4321', '+63 998 765 4321'),
          number: '09987654321',
          unknownSender: true,
          unread: true,
          messages: [
            SimMessage(const Tr('URGENT! I-click agad:', 'URGENT! Click now:'),
                link: 'bit.ly/x'),
          ],
        ),
      );
      sim.suggestions = const [Tr('Kumusta ka na?', 'How are you?')];
      await show(() => sim.showNotice(const SimNotice(
            app: 'messages',
            title: Tr('+63 998 765 4321', '+63 998 765 4321'),
            body: Tr('URGENT! Mag-e-expire ang account mo NGAYON.',
                'URGENT! Your account expires TODAY.'),
            convId: 'scam',
          )));
      await show(() => sim.openApp('messages'));
      await show(sim.startChat);
      await show(() => sim.pickContact('liza'));
      await show(() => sim.typeChar('a'));
      await show(sim.toggleNumbers);
      await show(sim.back);
      await show(sim.back);
      await show(() => sim.openConversation('scam'));
      await show(() => sim.openApp('camera'));
      await show(sim.takePhoto);
      await wait(t, 200);
      await show(sim.openThumbnail);
      await show(() => sim.openApp('gallery'));
      await show(() => sim.openPhoto(0));
      await show(() => sim.openApp('settings'));
      await show(sim.openWifi);
      await show(() => sim.setWifi(false));
      await show(() => sim.setWifi(true));
      await show(() => sim.selectNetwork('BahayNamin'));
      await show(sim.connectWifi); // wrong password message
      await show(() => sim.adVisible = true);
      await show(() => sim.openApp('browser'));
      await show(sim.showCardForm);
      await show(() => sim.openApp('bank'));
      await show(() => sim.openApp('clock'));
      await show(sim.notNeeded);
      await show(sim.goHome);
      await wait(t, 3000);
    });
  }
}
