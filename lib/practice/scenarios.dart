import '../i18n.dart';
import 'session.dart';
import 'sim.dart';

/// Hands-on practice for every lesson, keyed by lesson id.
/// Event names are listed at the top of `sim.dart`.
final Map<String, PracticeScenario> practiceScenarios = {
  'tawag': _calls,
  'text': _texting,
  'litrato': _photos,
  'wifi': _wifi,
  'pekeng_mensahe': _fakeMessages,
  'link': _links,
  'patalastas': _ads,
  'otp': _otp,
};

// ───────────────────────── hint helpers

String? Function(PhoneSim) _at(String id) => (_) => id;

/// Points at the app icon, or at the Home button when inside another app.
String? Function(PhoneSim) _openApp(String app) =>
    (sim) => sim.app == 'home' ? 'app:$app' : 'nav:home';

/// Keypad tab first, then the digits, then the green button.
String? Function(PhoneSim) _dial(String number) => (sim) {
      if (sim.app != 'phone') return sim.app == 'home' ? 'app:phone' : 'nav:home';
      if (sim.phoneTab != 'keypad') return 'phone:keypadTab';
      return sim.dialed == number ? 'phone:call' : 'phone:digits';
    };

String? Function(PhoneSim) _typeAndSend(String convId) => (sim) {
      final c = sim.conv(convId);
      if (sim.openConv != convId) return 'msg:conv:$convId';
      if (c != null && c.draft.trim().length >= 2) return 'msg:send';
      return sim.focus == 'compose' ? 'kbd' : 'msg:input';
    };

const _incomingMia = Tr('Apo Mia', 'Grandchild Mia');

// ───────────────────────── Module 1: Phone basics

final _calls = PracticeScenario(
  steps: [
    PracticeStep(
      text: const Tr(
        'Buksan ang Phone: ang berdeng icon na may telepono sa ibaba ng screen.',
        'Open the Phone app: the green icon with a telephone at the bottom of the screen.',
      ),
      done: {'open:phone'},
      hint: _openApp('phone'),
    ),
    PracticeStep(
      text: const Tr(
        'Pindutin ang “Keypad”, ang icon na may mga tuldok, para lumabas ang mga numero.',
        'Tap “Keypad”, the icon with the dots, to show the numbers.',
      ),
      done: {'phone:keypad'},
      hint: _at('phone:keypadTab'),
    ),
    PracticeStep(
      text: const Tr(
        'I-type ang numero ni Liza: 0917 123 4567. Kung nagkamali, pindutin ang ⌫ para burahin.',
        'Type Liza’s number: 0917 123 4567. If you make a mistake, tap ⌫ to erase.',
      ),
      done: {'dial:09171234567'},
      hint: _at('phone:digits'),
    ),
    PracticeStep(
      text: const Tr(
        'Pindutin ang berdeng buton para tumawag.',
        'Tap the green button to call.',
      ),
      done: {'call:start:09171234567'},
      hint: _dial('09171234567'),
    ),
    PracticeStep(
      text: const Tr(
        'Hintaying sumagot si Liza. Pagkatapos, tapusin ang tawag gamit ang pulang buton.',
        'Wait for Liza to answer. Then end the call with the red button.',
      ),
      done: {'call:end'},
      hint: _at('call:end'),
    ),
    PracticeStep(
      text: const Tr(
        'May tumatawag! Sagutin ang tawag: pindutin ang berdeng buton.',
        'Someone is calling! Answer the call: tap the green button.',
      ),
      done: {'call:answer'},
      hint: _at('call:answer'),
      onStart: (sim) => sim.later(
        const Duration(milliseconds: 1500),
        () => sim.incomingCall(
          name: _incomingMia,
          number: '09281112222',
          script: contacts['mia']!.script,
        ),
      ),
      mistakes: const {
        'call:decline': Tr(
          'Ang pulang buton ay pagtanggi sa tawag. Tatawag ulit si Mia; pindutin ang BERDE para sumagot.',
          'The red button declines the call. Mia will call again; tap GREEN to answer.',
        ),
      },
      restartAfterMiss: true,
    ),
    PracticeStep(
      text: const Tr(
        'Magaling! Kapag tapos na kayong mag-usap, pindutin ang pulang buton.',
        'Well done! When you finish talking, tap the red button.',
      ),
      done: {'call:end'},
      hint: _at('call:end'),
    ),
  ],
  finish: const Tr(
    'Kaya mo nang tumawag, sumagot, at magtapos ng tawag!',
    'You can now make, answer, and end a call!',
  ),
);

final _texting = PracticeScenario(
  setup: (sim) => sim.suggestions = const [
    Tr('Kumusta ka na?', 'How are you?'),
    Tr('Salamat!', 'Thank you!'),
    Tr('Tawagan mo ako.', 'Please call me.'),
  ],
  steps: [
    PracticeStep(
      text: const Tr(
        'Buksan ang Messages: ang icon na may hugis-usapan sa ibaba.',
        'Open Messages: the icon with a speech bubble at the bottom.',
      ),
      done: {'open:messages'},
      hint: _openApp('messages'),
    ),
    PracticeStep(
      text: const Tr(
        'Pindutin ang “Start chat” sa ibaba para gumawa ng bagong mensahe.',
        'Tap “Start chat” at the bottom to write a new message.',
      ),
      done: {'msg:new'},
      hint: _at('msg:new'),
    ),
    PracticeStep(
      text: const Tr(
        'Piliin kung kanino ipapadala: pindutin si Liza (Anak).',
        'Choose who to send it to: tap Liza (Daughter).',
      ),
      done: {'msg:to:liza'},
      hint: _at('msg:contact:liza'),
    ),
    PracticeStep(
      text: const Tr(
        'Isulat ang mensahe gamit ang keyboard, halimbawa “Kumusta”. Puwede ring pindutin ang mungkahing salita sa itaas ng keyboard.',
        'Write the message with the keyboard, for example “Hello”. You can also tap a suggested phrase above the keyboard.',
      ),
      done: {'msg:typed'},
      hint: (sim) => sim.focus == 'compose' ? 'kbd' : 'msg:input',
    ),
    PracticeStep(
      text: const Tr(
        'Pindutin ang Send, ang asul na bilog na may pana, para ipadala.',
        'Tap Send, the blue circle with the arrow, to send it.',
      ),
      done: {'msg:sent:liza'},
      hint: _typeAndSend('liza'),
    ),
  ],
  finish: const Tr(
    'Naipadala mo ang iyong text! Tingnan, sumagot na si Liza.',
    'You sent your text! Look, Liza already replied.',
  ),
);

final _photos = PracticeScenario(
  steps: [
    PracticeStep(
      text: const Tr(
        'Buksan ang Camera: ang icon na may camera sa ibaba.',
        'Open the Camera: the icon with a camera at the bottom.',
      ),
      done: {'open:camera'},
      hint: _openApp('camera'),
    ),
    PracticeStep(
      text: const Tr(
        'Itutok ang camera at pindutin ang malaking puting bilog para kumuha ng litrato.',
        'Point the camera and tap the big white circle to take a photo.',
      ),
      done: {'cam:photo'},
      hint: _at('cam:shutter'),
    ),
    PracticeStep(
      text: const Tr(
        'Pindutin ang maliit na larawan sa kaliwa para makita ang kuha mo.',
        'Tap the small picture on the left to see your photo.',
      ),
      done: {'cam:thumb'},
      hint: _at('cam:thumb'),
    ),
    PracticeStep(
      text: const Tr(
        'Bumalik sa Home screen: pindutin ang bilog na buton sa pinakaibaba.',
        'Go back to the Home screen: tap the round button at the very bottom.',
      ),
      done: {'nav:home'},
      hint: _at('nav:home'),
    ),
    PracticeStep(
      text: const Tr(
        'Buksan ang Gallery at pindutin ang litratong kinuha mo (ang una sa listahan).',
        'Open Gallery and tap the photo you took (the first one).',
      ),
      done: {'gal:open_photo'},
      hint: (sim) => sim.app == 'gallery'
          ? 'gal:photo0'
          : (sim.app == 'home' ? 'app:gallery' : 'nav:home'),
    ),
  ],
  finish: const Tr(
    'Nakakuha ka ng litrato at nahanap mo ito sa Gallery!',
    'You took a photo and found it in the Gallery!',
  ),
);

final _wifi = PracticeScenario(
  setup: (sim) {
    sim.wifiOn = false;
    sim.wifiConnected = null;
  },
  steps: [
    PracticeStep(
      text: const Tr(
        'Buksan ang Settings: ang icon na hugis-gear.',
        'Open Settings: the gear-shaped icon.',
      ),
      done: {'open:settings'},
      hint: _openApp('settings'),
    ),
    PracticeStep(
      text: const Tr('Pindutin ang “Wi-Fi”.', 'Tap “Wi-Fi”.'),
      done: {'set:wifi'},
      hint: _at('set:wifi'),
    ),
    PracticeStep(
      text: const Tr(
        'Naka-off ang Wi-Fi. I-on ito: pindutin ang switch sa itaas.',
        'Wi-Fi is off. Turn it on: tap the switch at the top.',
      ),
      done: {'wifi:on'},
      hint: _at('wifi:switch'),
    ),
    PracticeStep(
      text: const Tr(
        'Pindutin ang pangalan ng Wi-Fi ninyo: “BahayNamin”.',
        'Tap the name of your Wi-Fi: “BahayNamin”.',
      ),
      done: {'wifi:select:BahayNamin'},
      hint: _at('wifi:net:BahayNamin'),
      mistakes: const {
        'wifi:select:LIBRENG_WIFI': Tr(
          'Mag-ingat sa libreng Wi-Fi na walang password; puwede itong gamitin ng manloloko. Piliin ang “BahayNamin”.',
          'Be careful with free Wi-Fi that has no password; scammers can use it. Choose “BahayNamin”.',
        ),
        'wifi:select:Kapitbahay_5G': Tr(
          'Wi-Fi ito ng kapitbahay. Piliin ang Wi-Fi ninyo: “BahayNamin”.',
          'That is your neighbor’s Wi-Fi. Choose yours: “BahayNamin”.',
        ),
      },
    ),
    PracticeStep(
      text: const Tr(
        'I-type ang password na nasa sticker ng modem: bahay123. Pindutin ang “?123” para sa mga numero, tapos pindutin ang “Connect”.',
        'Type the password from the modem sticker: bahay123. Tap “?123” for numbers, then tap “Connect”.',
      ),
      done: {'wifi:connected:BahayNamin'},
      hint: (sim) {
        if (sim.passwordFor == null) return 'wifi:net:BahayNamin';
        if (sim.password == 'bahay123') return 'wifi:connect';
        return sim.focus == 'password' ? 'kbd' : 'wifi:password';
      },
      mistakes: const {
        'wifi:wrong_password': Tr(
          'Mali ang password. Tingnang mabuti: b-a-h-a-y-1-2-3. Burahin gamit ang ⌫ at subukan muli.',
          'Wrong password. Look closely: b-a-h-a-y-1-2-3. Erase with ⌫ and try again.',
        ),
      },
    ),
    PracticeStep(
      text: const Tr(
        'Konektado na! Bumalik sa Home at tingnan ang icon ng Wi-Fi sa itaas ng screen.',
        'Connected! Go back Home and look for the Wi-Fi icon at the top of the screen.',
      ),
      done: {'home:shown'},
      hint: _at('nav:home'),
    ),
  ],
  finish: const Tr(
    'Nakakonekta ka na sa Wi-Fi. Makikita ang icon nito sa itaas ng screen.',
    'You are connected to Wi-Fi. Its icon shows at the top of the screen.',
  ),
);

// ───────────────────────── Module 2: Staying safe online

const _scamText = Tr(
  'URGENT! Mag-e-expire ang account mo NGAYONG ARAW. I-click agad para hindi mawala ang pera mo:',
  'URGENT! Your account expires TODAY. Click now so you don’t lose your money:',
);

final _fakeMessages = PracticeScenario(
  setup: (sim) {
    sim.conversations.insert(
      0,
      SimConversation(
        id: 'scam',
        name: const Tr('+63 998 765 4321', '+63 998 765 4321'),
        number: '09987654321',
        unknownSender: true,
        unread: true,
        messages: [SimMessage(_scamText, link: 'bit.ly/clm-prz88')],
      ),
    );
    sim.suggestions = const [
      Tr('May kakaibang text ako. Scam ba ito?',
          'I got a strange text. Is it a scam?'),
      Tr('Tawagan mo ako.', 'Please call me.'),
    ];
  },
  mistakes: const {
    'msg:link:scam': Tr(
      'Huwag pindutin ang link sa kahina-hinalang text! Puwede kang dalhin nito sa pekeng website na magnanakaw ng impormasyon mo.',
      'Don’t tap links in suspicious texts! They can take you to a fake website that steals your information.',
    ),
    'msg:sent:scam': Tr(
      'Huwag sagutin ang scammer. Kapag sumagot ka, malalaman nilang gumagana ang numero mo.',
      'Don’t reply to scammers. Replying tells them your number works.',
    ),
  },
  steps: [
    PracticeStep(
      text: const Tr(
        'May dumating na text. Buksan ito: pindutin ang abiso sa itaas, o buksan ang Messages.',
        'A text arrived. Open it: tap the notice at the top, or open Messages.',
      ),
      done: {'notif:open', 'open:messages'},
      hint: (sim) => sim.notice != null ? 'notice' : _openApp('messages')(sim),
      onStart: (sim) => sim.later(
        const Duration(milliseconds: 900),
        () => sim.showNotice(const SimNotice(
          app: 'messages',
          title: Tr('+63 998 765 4321', '+63 998 765 4321'),
          body: _scamText,
          convId: 'scam',
        )),
      ),
    ),
    PracticeStep(
      text: const Tr(
        'Buksan ang mensahe mula sa +63 998 765 4321.',
        'Open the message from +63 998 765 4321.',
      ),
      done: {'msg:open:scam'},
      hint: _at('msg:conv:scam'),
    ),
    PracticeStep(
      text: const Tr(
        'Mukhang scam ito: nagmamadali, hindi kilala ang numero, at may link. Huwag pindutin ang link. Pindutin ang “Iulat bilang spam”.',
        'This looks like a scam: it rushes you, the number is unknown, and it has a link. Don’t tap the link. Tap “Report spam”.',
      ),
      done: {'msg:report:scam', 'msg:delete:scam'},
      hint: _at('msg:report:scam'),
    ),
    PracticeStep(
      text: const Tr(
        'Magtanong sa kapamilya. Buksan ang usapan ninyo ni Liza (Anak).',
        'Ask your family. Open your chat with Liza (Daughter).',
      ),
      done: {'msg:open:liza'},
      hint: _at('msg:conv:liza'),
    ),
    PracticeStep(
      text: const Tr(
        'Pindutin ang kahon ng mensahe, piliin ang “May kakaibang text ako. Scam ba ito?”, at pindutin ang Send.',
        'Tap the message box, choose “I got a strange text. Is it a scam?”, and tap Send.',
      ),
      done: {'msg:sent:liza'},
      hint: _typeAndSend('liza'),
    ),
  ],
  finish: const Tr(
    'Tama! Hindi mo pinindot ang link, inulat mo ang scam, at nagtanong ka sa kapamilya.',
    'Right! You didn’t tap the link, you reported the scam, and you asked family.',
  ),
);

const _fakeBankText = Tr(
  'Bangko Bayan: Na-lock ang account mo dahil sa kahina-hinalang transaksyon. Mag-verify dito:',
  'Bangko Bayan: Your account was locked due to a suspicious transaction. Verify here:',
);

final _links = PracticeScenario(
  setup: (sim) {
    sim.conversations.insert(
      0,
      SimConversation(
        id: 'bank_fake',
        name: const Tr('BangkoBayan-Alert', 'BangkoBayan-Alert'),
        number: '09051239876',
        unknownSender: true,
        unread: true,
        messages: [SimMessage(_fakeBankText, link: 'bangko-verify123.xyz')],
      ),
    );
  },
  mistakes: const {
    'msg:link:bank_fake': Tr(
      'Pekeng link ito! Tingnan ang address: “bangko-verify123.xyz” — hindi ito ang opisyal na bangko. Huwag pindutin.',
      'This is a fake link! Look at the address: “bangko-verify123.xyz” is not the real bank. Don’t tap it.',
    ),
    'msg:sent:bank_fake': Tr(
      'Huwag sagutin ang mensaheng ito. Hindi ito galing sa totoong bangko.',
      'Don’t reply to this message. It is not from the real bank.',
    ),
  },
  steps: [
    PracticeStep(
      text: const Tr(
        'May text na galing daw sa bangko. Buksan ito.',
        'A text claims to be from your bank. Open it.',
      ),
      done: {'notif:open', 'open:messages'},
      hint: (sim) => sim.notice != null ? 'notice' : _openApp('messages')(sim),
      onStart: (sim) => sim.later(
        const Duration(milliseconds: 900),
        () => sim.showNotice(const SimNotice(
          app: 'messages',
          title: Tr('BangkoBayan-Alert', 'BangkoBayan-Alert'),
          body: _fakeBankText,
          convId: 'bank_fake',
        )),
      ),
    ),
    PracticeStep(
      text: const Tr(
        'Buksan ang mensahe mula sa “BangkoBayan-Alert”.',
        'Open the message from “BangkoBayan-Alert”.',
      ),
      done: {'msg:open:bank_fake'},
      hint: _at('msg:conv:bank_fake'),
    ),
    PracticeStep(
      text: const Tr(
        'Tingnan ang link: kakaiba ang address. HUWAG itong pindutin. Burahin ang mensahe gamit ang basurahan sa itaas.',
        'Look at the link: the address is strange. DON’T tap it. Delete the message with the trash can at the top.',
      ),
      done: {'msg:delete:bank_fake', 'msg:report:bank_fake'},
      hint: _at('msg:delete:bank_fake'),
    ),
    PracticeStep(
      text: const Tr(
        'Para siguradong ligtas ang account, gamitin ang opisyal na app. Bumalik muna sa Home.',
        'To be sure your account is safe, use the official app. First go back Home.',
      ),
      done: {'home:shown'},
      hint: _at('nav:home'),
    ),
    PracticeStep(
      text: const Tr(
        'Buksan ang opisyal na app ng Bangko Bayan sa Home screen.',
        'Open the official Bangko Bayan app on the Home screen.',
      ),
      done: {'open:bank'},
      hint: _openApp('bank'),
    ),
  ],
  finish: const Tr(
    'Tama! Sa opisyal na app mo makikita na ligtas ang account mo — hindi sa link sa text.',
    'Right! The official app shows your account is safe — not a link in a text.',
  ),
);

final _ads = PracticeScenario(
  setup: (sim) => sim.adVisible = true,
  mistakes: const {
    'ad:claim': Tr(
      'Scam ito! Ang totoong premyo ay hindi humihingi ng bayad. Isara ang patalastas gamit ang X.',
      'This is a scam! A real prize never asks you to pay. Close the ad with the X.',
    ),
    'form:submit': Tr(
      'Huwag ilagay ang numero ng ATM o credit card sa hindi kilalang website!',
      'Never enter your ATM or credit card number on an unknown website!',
    ),
  },
  steps: [
    PracticeStep(
      text: const Tr(
        'Buksan ang Internet: ang lilang icon na mukhang mundo.',
        'Open Internet: the purple globe icon.',
      ),
      done: {'open:browser'},
      hint: _openApp('browser'),
    ),
    PracticeStep(
      text: const Tr(
        'May lumabas na patalastas na may libreng cellphone pero may bayad. Huwag maniwala. Isara ito: pindutin ang maliit na X sa kanang itaas.',
        'An ad popped up: a free phone, but you must pay. Don’t believe it. Close it: tap the small X at the top right.',
      ),
      done: {'ad:close'},
      hint: _at('ad:close'),
    ),
    PracticeStep(
      text: const Tr(
        'May humihingi ng numero ng ATM mo. Huwag ibigay! Pindutin ang “Kanselahin”.',
        'Something is asking for your ATM number. Don’t give it! Tap “Cancel”.',
      ),
      done: {'form:cancel'},
      hint: _at('form:cancel'),
      onStart: (sim) =>
          sim.later(const Duration(milliseconds: 700), sim.showCardForm),
    ),
    PracticeStep(
      text: const Tr(
        'Umalis sa website na ito. Bumalik sa Home screen.',
        'Leave this website. Go back to the Home screen.',
      ),
      done: {'home:shown'},
      hint: _at('nav:home'),
    ),
  ],
  finish: const Tr(
    'Magaling! Hindi ka nagbayad at hindi mo ibinigay ang detalye ng card mo.',
    'Well done! You didn’t pay and you didn’t give your card details.',
  ),
);

final _otp = PracticeScenario(
  mistakes: const {
    'call:say_otp': Tr(
      'Huwag ibigay ang OTP kahit kanino — kahit sinasabing taga-bangko! Hindi ito hihingin ng totoong bangko.',
      'Never give your OTP to anyone — even if they say they are from the bank! A real bank never asks for it.',
    ),
  },
  steps: [
    PracticeStep(
      text: const Tr(
        'May tumatawag na hindi kilalang numero. Sagutin natin para makita kung paano manloko ang scammer.',
        'An unknown number is calling. Let’s answer to see how a scammer tricks people.',
      ),
      done: {'call:answer'},
      hint: _at('call:answer'),
      onStart: (sim) => sim.later(
        const Duration(milliseconds: 1200),
        () => sim.incomingCall(
          name: const Tr('Hindi kilalang numero', 'Unknown number'),
          number: '09170001111',
          otpOption: true,
          script: const Tr(
            '“Hello po! Taga-Bangko Bayan po ako. Na-block ang account ninyo. Basahin po ninyo sa akin ang OTP na ipinadala namin.”',
            '“Hello! I’m from Bangko Bayan. Your account is blocked. Please read me the OTP we just sent you.”',
          ),
        ),
      ),
      retries: const {
        'call:decline': Tr(
          'Tama ring huwag sagutin ang hindi kilalang numero! Pero sa pagsasanay na ito, sagutin natin. Tatawag ulit.',
          'Not answering unknown numbers is also a good choice! But for this practice, let’s answer. It will ring again.',
        ),
      },
      restartAfterMiss: true,
    ),
    PracticeStep(
      text: const Tr(
        'Humihingi siya ng OTP. Scam ito! Huwag ibigay. Tapusin ang tawag gamit ang pulang buton.',
        'He is asking for your OTP. It’s a scam! Don’t give it. End the call with the red button.',
      ),
      done: {'call:end'},
      hint: _at('call:end'),
      onStart: (sim) => sim.later(
        const Duration(milliseconds: 900),
        () => sim.showNotice(const SimNotice(
          app: 'messages',
          title: Tr('Bangko Bayan', 'Bangko Bayan'),
          body: Tr(
            'Ang iyong OTP ay 482913. HUWAG itong ibigay kaninuman.',
            'Your OTP is 482913. DO NOT share it with anyone.',
          ),
        )),
      ),
    ),
    PracticeStep(
      text: const Tr(
        'Tawagan ang opisyal na hotline na nasa likod ng card. Buksan ang Phone at pindutin ang “Keypad”.',
        'Call the official hotline on the back of your card. Open Phone and tap “Keypad”.',
      ),
      done: {'phone:keypad'},
      hint: (sim) => sim.app == 'phone'
          ? 'phone:keypadTab'
          : (sim.app == 'home' ? 'app:phone' : 'nav:home'),
    ),
    PracticeStep(
      text: const Tr(
        'I-type ang hotline mula sa likod ng card: (02) 8888 1234, tapos pindutin ang berdeng buton.',
        'Type the hotline from the back of the card: (02) 8888 1234, then tap the green button.',
      ),
      done: {'call:start:0288881234'},
      hint: _dial('0288881234'),
    ),
    PracticeStep(
      text: const Tr(
        'Sinabi ng totoong bangko na ligtas ang account mo. Tapusin ang tawag.',
        'The real bank says your account is safe. End the call.',
      ),
      done: {'call:end'},
      hint: _at('call:end'),
    ),
  ],
  finish: const Tr(
    'Tama! Hindi mo ibinigay ang OTP, at ang opisyal na hotline ang tinawagan mo.',
    'Right! You kept your OTP secret and called the official hotline.',
  ),
);
