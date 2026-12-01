// Lesson content in Filipino and English. Seeded into the local SQLite database.
//
// Bump [kContentVersion] after editing anything below. On the next launch the
// app re-seeds modules and lessons; user accounts and progress are kept.
//
// Every text has a Filipino version (`fil`) and an English version (`en`).
// The app shows whichever language the user picked. Each lesson's hands-on
// practice (on a pretend phone) is in lib/practice/scenarios.dart.
const int kContentVersion = 3;

/// One walkthrough step. [fil] and [en] are `[title, text]`.
Map<String, Object> _step(
  String icon, {
  required List<String> fil,
  required List<String> en,
}) {
  assert(fil.length == 2 && en.length == 2);
  return {
    'icon': icon,
    'title': fil[0],
    'text': fil[1],
    'title_en': en[0],
    'text_en': en[1],
  };
}

Map<String, Object> _lesson(
  String id,
  String moduleId,
  int sort,
  String icon, {
  required String title,
  required String titleEn,
  required List<Map<String, Object>> steps,
}) =>
    {
      'id': id,
      'module_id': moduleId,
      'sort': sort,
      'title': title,
      'title_en': titleEn,
      'icon': icon,
      'steps': steps,
    };

const List<Map<String, Object>> seedModules = [
  {
    'id': 'basic',
    'title': 'Mga Pangunahing Gamit ng Cellphone',
    'title_en': 'Phone Basics',
    'subtitle': 'Tawag, text, litrato, at Wi-Fi',
    'subtitle_en': 'Calls, text messages, photos, and Wi-Fi',
    'icon': 'phone_android',
    'sort': 1,
  },
  {
    'id': 'safety',
    'title': 'Kaligtasan Online',
    'title_en': 'Staying Safe Online',
    'subtitle': 'Iwasan ang scam at pekeng mensahe',
    'subtitle_en': 'Avoid scams and fake messages',
    'icon': 'shield',
    'sort': 2,
  },
];

final List<Map<String, Object>> seedLessons = [
  // ───────────── Module 1: Mga Pangunahing Gamit / Phone Basics ─────────────
  _lesson(
    'tawag',
    'basic',
    1,
    'call',
    title: 'Pagtawag at Pagsagot ng Tawag',
    titleEn: 'Making and Answering Calls',
    steps: [
      _step(
        'call',
        fil: [
          'Hanapin ang Phone',
          'Hanapin sa screen ang icon na may drawing ng telepono. Karaniwan itong kulay berde at may nakasulat na “Phone” o “Telepono”.',
        ],
        en: [
          'Find the Phone App',
          'Look on the screen for the icon with a picture of a telephone. It is usually green and labeled “Phone”.',
        ],
      ),
      _step(
        'touch_app',
        fil: [
          'Pindutin ang Phone',
          'Pindutin ito nang isang beses lamang gamit ang daliri. Hindi kailangang diinan o ilang beses pindutin.',
        ],
        en: [
          'Tap the Phone App',
          'Tap it once with your finger. You do not need to press hard or tap it many times.',
        ],
      ),
      _step(
        'dialpad',
        fil: [
          'Ilagay ang Numero',
          'Pindutin ang icon na may mga tuldok (dial pad). Pagkatapos, pindutin ang mga numero ng taong tatawagan.',
        ],
        en: [
          'Enter the Number',
          'Tap the icon with the dots (the dial pad). Then tap the numbers of the person you want to call.',
        ],
      ),
      _step(
        'phone_in_talk',
        fil: [
          'Pindutin ang Berdeng Buton',
          'Pindutin ang berdeng buton na may telepono para tumawag. Hintayin na sumagot ang tinatawagan.',
        ],
        en: [
          'Tap the Green Button',
          'Tap the green button with the telephone to make the call. Wait for the other person to answer.',
        ],
      ),
      _step(
        'call_end',
        fil: [
          'Pagsagot at Pagtatapos ng Tawag',
          'Kapag may tumatawag, pindutin o i-swipe ang berdeng buton para sumagot. Pindutin ang pulang buton para tapusin ang tawag.',
        ],
        en: [
          'Answering and Ending a Call',
          'When someone calls you, tap or swipe the green button to answer. Tap the red button to end the call.',
        ],
      ),
    ],
  ),
  _lesson(
    'text',
    'basic',
    2,
    'sms',
    title: 'Pagpapadala ng Text Message',
    titleEn: 'Sending a Text Message',
    steps: [
      _step(
        'message',
        fil: [
          'Buksan ang Messages',
          'Hanapin at pindutin ang icon na “Messages” o “Mensahe”. Dito makikita ang lahat ng text message.',
        ],
        en: [
          'Open Messages',
          'Find and tap the “Messages” icon. This is where all your text messages are.',
        ],
      ),
      _step(
        'add_circle',
        fil: [
          'Gumawa ng Bagong Mensahe',
          'Pindutin ang buton na may “+” o nakasulat na “Start chat” para gumawa ng bagong mensahe.',
        ],
        en: [
          'Start a New Message',
          'Tap the button with a “+” or the words “Start chat” to write a new message.',
        ],
      ),
      _step(
        'dialpad',
        fil: [
          'Ilagay ang Numero',
          'I-type ang numero ng padadalhan, o piliin ang pangalan nito sa listahan ng contacts.',
        ],
        en: [
          'Enter the Number',
          'Type the number of the person you are sending to, or choose their name from your contacts.',
        ],
      ),
      _step(
        'edit',
        fil: [
          'Isulat ang Mensahe',
          'Pindutin ang kahon sa ibaba na may nakasulat na “Text message”. Lalabas ang keyboard. I-type ang mensahe.',
        ],
        en: [
          'Write the Message',
          'Tap the box at the bottom that says “Text message”. The keyboard will appear. Type your message.',
        ],
      ),
      _step(
        'send',
        fil: [
          'Pindutin ang Send',
          'Pindutin ang icon na hugis pana o papel na eroplano para ipadala ang mensahe.',
        ],
        en: [
          'Tap Send',
          'Tap the icon shaped like an arrow or a paper airplane to send the message.',
        ],
      ),
    ],
  ),
  _lesson(
    'litrato',
    'basic',
    3,
    'camera_alt',
    title: 'Pagkuha ng Litrato',
    titleEn: 'Taking a Photo',
    steps: [
      _step(
        'camera_alt',
        fil: [
          'Buksan ang Camera',
          'Hanapin at pindutin ang icon na “Camera”. Magiging parang salamin ang screen kung saan makikita ang kukunan.',
        ],
        en: [
          'Open the Camera',
          'Find and tap the “Camera” icon. The screen becomes like a window showing what you will take a picture of.',
        ],
      ),
      _step(
        'phone_android',
        fil: [
          'Itutok ang Camera',
          'Itutok ang likod ng cellphone sa gustong kunan. Hawakan nang matatag para hindi malabo ang litrato.',
        ],
        en: [
          'Point the Camera',
          'Point the back of the phone at what you want to take a picture of. Hold it steady so the photo is not blurry.',
        ],
      ),
      _step(
        'camera_alt',
        fil: [
          'Pindutin ang Bilog',
          'Pindutin ang malaking bilog sa ibaba ng screen para kumuha ng litrato.',
        ],
        en: [
          'Tap the Circle',
          'Tap the big circle at the bottom of the screen to take the photo.',
        ],
      ),
      _step(
        'photo_library',
        fil: [
          'Tingnan ang Litrato',
          'Pindutin ang maliit na larawan sa gilid para makita ang kuha. Makikita rin ang lahat ng litrato sa “Gallery” o “Photos”.',
        ],
        en: [
          'Look at the Photo',
          'Tap the small picture at the side to see your photo. All your photos are also in “Gallery” or “Photos”.',
        ],
      ),
    ],
  ),
  _lesson(
    'wifi',
    'basic',
    4,
    'wifi',
    title: 'Pagkonekta sa Wi-Fi',
    titleEn: 'Connecting to Wi-Fi',
    steps: [
      _step(
        'settings',
        fil: [
          'Buksan ang Settings',
          'Hanapin at pindutin ang icon na “Settings” o “Mga Setting”. Karaniwang hugis-gear ito.',
        ],
        en: [
          'Open Settings',
          'Find and tap the “Settings” icon. It usually looks like a gear.',
        ],
      ),
      _step(
        'wifi',
        fil: [
          'Piliin ang Wi-Fi',
          'Hanapin at pindutin ang “Wi-Fi” o “Network at Internet”.',
        ],
        en: [
          'Choose Wi-Fi',
          'Find and tap “Wi-Fi” or “Network & internet”.',
        ],
      ),
      _step(
        'wifi',
        fil: [
          'Piliin ang Pangalan ng Wi-Fi',
          'I-on muna ang Wi-Fi kung nakapatay. Pagkatapos, pindutin ang pangalan ng Wi-Fi ninyo. Madalas nakasulat ito sa sticker ng modem o router.',
        ],
        en: [
          'Choose Your Wi-Fi Name',
          'Turn Wi-Fi on first if it is off. Then tap the name of your Wi-Fi. It is often written on a sticker on the modem or router.',
        ],
      ),
      _step(
        'lock',
        fil: [
          'Ilagay ang Password',
          'I-type ang password ng Wi-Fi. Karaniwang nasa sticker din ito ng modem, o itanong sa may-ari ng internet. Pindutin ang “Connect”.',
        ],
        en: [
          'Enter the Password',
          'Type the Wi-Fi password. It is usually on the modem sticker too, or ask the owner of the internet connection. Tap “Connect”.',
        ],
      ),
      _step(
        'check_circle',
        fil: [
          'Tiyaking Nakakonekta',
          'Kapag nakakonekta na, lalabas ang icon ng Wi-Fi sa itaas ng screen at makikita ang salitang “Connected”.',
        ],
        en: [
          'Check That You Are Connected',
          'Once connected, the Wi-Fi icon appears at the top of the screen and you will see the word “Connected”.',
        ],
      ),
    ],
  ),

  // ───────────── Module 2: Kaligtasan Online / Staying Safe Online ─────────────
  _lesson(
    'pekeng_mensahe',
    'safety',
    5,
    'warning',
    title: 'Pagkilala sa Pekeng Mensahe',
    titleEn: 'Spotting Fake Messages',
    steps: [
      _step(
        'warning',
        fil: [
          'May Pekeng Mensahe',
          'May mga taong nagpapadala ng pekeng text o chat para makakuha ng pera o personal na impormasyon. Tinatawag itong scam.',
        ],
        en: [
          'Fake Messages Exist',
          'Some people send fake texts or chats to get money or personal information. This is called a scam.',
        ],
      ),
      _step(
        'schedule',
        fil: [
          'Mag-ingat sa Pagmamadali',
          'Madalas sabihin ng scam: “Mag-e-expire na ang account mo ngayon!” o “Kumilos agad o mawawala ang pera mo!” Sinadya ito para mataranta kayo at hindi makapag-isip.',
        ],
        en: [
          'Be Careful When Rushed',
          'Scams often say: “Your account expires today!” or “Act now or you will lose your money!” This is done on purpose so you panic and do not think.',
        ],
      ),
      _step(
        'card_giftcard',
        fil: [
          'Mag-ingat sa Napakagandang Alok',
          'Mag-ingat sa mensaheng nagsasabing nanalo kayo ng premyo o may libreng pera, lalo na kung hindi kayo sumali sa anumang paligsahan.',
        ],
        en: [
          'Be Careful With Offers That Are Too Good',
          'Be careful with messages saying you won a prize or free money, especially if you did not join any contest.',
        ],
      ),
      _step(
        'block',
        fil: [
          'Huwag Agad Sumagot o Mag-click',
          'Huwag pindutin ang link at huwag ibigay ang personal na detalye. Tumigil muna at huminga nang malalim.',
        ],
        en: [
          'Do Not Reply or Click Right Away',
          'Do not tap the link and do not give your personal details. Stop first and take a deep breath.',
        ],
      ),
      _step(
        'people',
        fil: [
          'Magtanong Bago Kumilos',
          'Ipakita ang mensahe sa anak, apo, o kapamilya. Kung sinasabing galing ito sa bangko o kumpanya, tawagan ang opisyal nilang numero, hindi ang numerong nasa mensahe.',
        ],
        en: [
          'Ask Before You Act',
          'Show the message to your child, grandchild, or another family member. If it says it is from a bank or company, call their official number, not the number in the message.',
        ],
      ),
    ],
  ),
  _lesson(
    'link',
    'safety',
    6,
    'link',
    title: 'Mga Kahina-hinalang Link',
    titleEn: 'Suspicious Links',
    steps: [
      _step(
        'link',
        fil: [
          'Ano ang Link?',
          'Ang link ay address ng website na maaaring pindutin. Karaniwan itong nagsisimula sa “http” o “www”. Ang pekeng link ay maaaring magdala sa pekeng website.',
        ],
        en: [
          'What Is a Link?',
          'A link is a website address you can tap. It usually starts with “http” or “www”. A fake link can take you to a fake website.',
        ],
      ),
      _step(
        'block',
        fil: [
          'Huwag Pindutin ang Hindi Kilalang Link',
          'Huwag pindutin ang link mula sa taong hindi ninyo kilala, o mula sa mensaheng hindi ninyo inaasahan.',
        ],
        en: [
          'Do Not Tap Unknown Links',
          'Do not tap links from people you do not know, or from messages you were not expecting.',
        ],
      ),
      _step(
        'search',
        fil: [
          'Tingnan ang Kakaibang Address',
          'Ang pekeng link ay madalas may kakaibang baybay o dagdag na salita, halimbawa “bangko-verify123.xyz”. Kung hindi sigurado, huwag pindutin.',
        ],
        en: [
          'Look for Strange Addresses',
          'Fake links often have odd spelling or extra words, for example “bank-verify123.xyz”. If you are not sure, do not tap it.',
        ],
      ),
      _step(
        'verified_user',
        fil: [
          'Gamitin ang Opisyal na App',
          'Kung kailangang tingnan ang account sa bangko o e-wallet, buksan ang opisyal na app na naka-install na sa cellphone, hindi ang link sa mensahe.',
        ],
        en: [
          'Use the Official App',
          'If you need to check your bank or e-wallet account, open the official app already installed on your phone, not the link in the message.',
        ],
      ),
      _step(
        'help',
        fil: [
          'Kapag Napindot na ang Link',
          'Huwag maglagay ng password o OTP. Isara ang page, at sabihan agad ang kapamilya o ang bangko.',
        ],
        en: [
          'If You Already Tapped the Link',
          'Do not enter a password or OTP. Close the page, and tell a family member or your bank right away.',
        ],
      ),
    ],
  ),
  _lesson(
    'patalastas',
    'safety',
    7,
    'campaign',
    title: 'Mga Patalastas at Alok Online',
    titleEn: 'Online Ads and Offers',
    steps: [
      _step(
        'campaign',
        fil: [
          'Ano ang Patalastas Online?',
          'Ang patalastas o ad ay mga larawan o video na lumalabas sa Facebook, YouTube, at iba pang app. May totoo, pero may ilan ding panloloko.',
        ],
        en: [
          'What Is an Online Ad?',
          'Ads are pictures or videos that appear on Facebook, YouTube, and other apps. Some are real, but some are scams.',
        ],
      ),
      _step(
        'card_giftcard',
        fil: [
          'Mag-ingat sa “Libre” at “Sobrang Mura”',
          'Kung masyadong maganda para maging totoo, maaaring peke ito. Halimbawa: libreng cellphone, o gamot na nakagagaling daw sa lahat ng sakit.',
        ],
        en: [
          'Be Careful With “Free” and “Very Cheap”',
          'If it sounds too good to be true, it may be fake. For example: a free phone, or a medicine that supposedly cures every illness.',
        ],
      ),
      _step(
        'credit_card',
        fil: [
          'Ang Totoong Premyo ay Hindi Humihingi ng Bayad',
          'Huwag magpadala ng pera para makuha ang premyo. Ang totoong premyo ay hindi hinihingian ng bayad bago ibigay.',
        ],
        en: [
          'Real Prizes Do Not Ask for Payment',
          'Do not send money to get a prize. A real prize never asks you to pay before you receive it.',
        ],
      ),
      _step(
        'lock',
        fil: [
          'Huwag Ibigay ang Detalye ng Card',
          'Huwag ilagay ang numero ng ATM, credit card, o iba pang personal na detalye sa hindi kilalang website o ad.',
        ],
        en: [
          'Do Not Give Your Card Details',
          'Do not enter your ATM or credit card number, or other personal details, on an unknown website or ad.',
        ],
      ),
      _step(
        'search',
        fil: [
          'Suriin Bago Magtiwala',
          'Hindi laging tama ang nakikita sa Facebook, YouTube, o sinasabi ng AI. Magtanong muna sa kapamilya o sa mapagkakatiwalaang tao bago maniwala.',
        ],
        en: [
          'Check Before You Trust',
          'What you see on Facebook or YouTube, or what an AI says, is not always right. Ask a family member or someone you trust before believing it.',
        ],
      ),
    ],
  ),
  _lesson(
    'otp',
    'safety',
    8,
    'vpn_key',
    title: 'OTP, Password, at Abiso ng Account',
    titleEn: 'OTPs, Passwords, and Account Alerts',
    steps: [
      _step(
        'lock',
        fil: [
          'Ano ang OTP?',
          'Ang OTP ay pansamantalang numero na ipinapadala sa cellphone para patunayang kayo ang gumagamit ng account. Ginagamit ito sa bangko at e-wallet.',
        ],
        en: [
          'What Is an OTP?',
          'An OTP (one-time PIN) is a temporary number sent to your phone to prove that you are the one using the account. Banks and e-wallets use it.',
        ],
      ),
      _step(
        'vpn_key',
        fil: [
          'Huwag Ibigay ang OTP Kaninuman',
          'Sikreto ang OTP. Huwag itong sabihin o ipadala kahit kanino, kahit sabihing galing sa bangko o sa kumpanya.',
        ],
        en: [
          'Never Give Your OTP to Anyone',
          'Your OTP is a secret. Do not say it or send it to anyone, even if they say they are from the bank or a company.',
        ],
      ),
      _step(
        'block',
        fil: [
          'Hindi Hihingin ng Bangko ang Password',
          'Hindi hihingin ng tunay na bangko o e-wallet ang inyong password o OTP sa text, chat, o tawag.',
        ],
        en: [
          'Banks Will Not Ask for Your Password',
          'A real bank or e-wallet will never ask for your password or OTP by text, chat, or phone call.',
        ],
      ),
      _step(
        'report_problem',
        fil: [
          'Pekeng Abiso ng Account',
          'May mga pekeng abiso na nagsasabing “na-block ang account mo” o “may kahina-hinalang transaksyon”. Huwag agad maniwala o mag-click.',
        ],
        en: [
          'Fake Account Alerts',
          'Some fake alerts say “your account has been blocked” or “there is a suspicious transaction”. Do not believe them or click right away.',
        ],
      ),
      _step(
        'call',
        fil: [
          'Tawagan ang Opisyal na Numero',
          'Kung nag-aalala, tawagan ang opisyal na hotline na nasa likod ng inyong card o sa opisyal na app o website. Humingi rin ng tulong sa kapamilya.',
        ],
        en: [
          'Call the Official Number',
          'If you are worried, call the official hotline on the back of your card or in the official app or website. Ask a family member for help too.',
        ],
      ),
    ],
  ),
];

/// Help / FAQ entries. `q`/`a` are Filipino, `q_en`/`a_en` are English.
const List<Map<String, String>> faqs = [
  {
    'q': 'Paano gamitin ang TeachMe?',
    'a': 'Sa “Simula”, pumili ng aralin sa listahan at sundan ang mga hakbang. Ang aralin na kulay asul ang susunod mong aralin. Pindutin ang “Pakinggan” para marinig ang paliwanag.',
    'q_en': 'How do I use TeachMe?',
    'a_en': 'On “Home”, choose a lesson from the list and follow the steps. The blue lesson is the one to do next. Tap “Listen” to hear the explanation.',
  },
  {
    'q': 'Paano palitan ang wika?',
    'a': 'Pindutin ang buton ng wika (EN o FIL) sa itaas ng screen, o pumunta sa “Profile” sa ibaba. Puwedeng pumili ng Filipino o English.',
    'q_en': 'How do I change the language?',
    'a_en': 'Tap the language button (EN or FIL) at the top of the screen, or go to “Profile” at the bottom. You can choose Filipino or English.',
  },
  {
    'q': 'Paano palakihin o paliitin ang mga titik at buton?',
    'a': 'Pumunta sa “Profile” sa ibaba, sa bahaging “Laki ng Display”. Pindutin ang + para lumaki o − para lumiit. I-on ang “Awtomatiko” para ibalik sa laki na bagay sa screen ng inyong cellphone.',
    'q_en': 'How do I make the text and buttons bigger or smaller?',
    'a_en': 'Go to “Profile” at the bottom, under “Display Size”. Tap + to make things bigger or − to make them smaller. Turn on “Automatic” to go back to the size that suits your phone’s screen.',
  },
  {
    'q': 'Paano ako makakapakinig sa aralin?',
    'a': 'Pindutin ang buton na “Pakinggan” sa loob ng aralin. Kung walang tunog, tiyaking hindi naka-mute ang cellphone at nakataas ang volume.',
    'q_en': 'How can I listen to a lesson?',
    'a_en': 'Tap the “Listen” button inside the lesson. If there is no sound, make sure the phone is not muted and the volume is up.',
  },
  {
    'q': 'Ano ang “Pagsasanay”?',
    'a': 'Sa dulo ng bawat aralin, may pagsasanay sa isang pekeng cellphone sa loob ng app. Gagawin mo ang mga hakbang na parang totoo: tumawag, mag-text, kumuha ng litrato, at iwasan ang scam. Walang totoong tawag, text, o bayad na mangyayari. Pindutin ang “Tulong” kung hindi alam ang susunod na gagawin.',
    'q_en': 'What is “Practice”?',
    'a_en': 'At the end of each lesson, you practice on a pretend phone inside the app. You do the steps for real: call, text, take a photo, and avoid scams. No real calls, texts, or payments happen. Tap “Hint” if you don’t know what to do next.',
  },
  {
    'q': 'Paano ko uulitin ang aralin?',
    'a': 'Pindutin ang “Ulitin mula sa simula” sa ilalim ng aralin. Puwede ring pindutin ang pabalik na arrow para sa nakaraang hakbang.',
    'q_en': 'How do I repeat a lesson?',
    'a_en': 'Tap “Start over” at the bottom of the lesson. You can also tap the back arrow to go to the previous step.',
  },
  {
    'q': 'Saan makikita ang progreso ko?',
    'a': 'Pindutin ang “Progreso” sa ibaba ng screen. Doon makikita kung aling aralin ang tapos na at ang iskor mo sa pagsasanay.',
    'q_en': 'Where can I see my progress?',
    'a_en': 'Tap “Progress” at the bottom of the screen. It shows which lessons are finished and your practice scores.',
  },
  {
    'q': 'Ano ang “Bisita” o guest?',
    'a': 'Puwedeng gamitin ang TeachMe nang walang account. Nase-save ang progreso habang naka-login bilang bisita, pero mabubura ito kapag nag-logout. Para hindi mawala, gumawa ng account sa “Profile”.',
    'q_en': 'What is a guest?',
    'a_en': 'You can use TeachMe without an account. Your progress is saved while you stay signed in as a guest, but it is erased when you log out. To keep it, create an account in “Profile”.',
  },
  {
    'q': 'Paano kung nakalimutan ko ang PIN?',
    'a': 'Humingi ng tulong sa kapamilya, o gumawa ng bagong account gamit ang ibang pangalan.',
    'q_en': 'What if I forget my PIN?',
    'a_en': 'Ask a family member for help, or create a new account with a different name.',
  },
  {
    'q': 'Totoo ba ang lahat ng sinasabi ng TeachMe?',
    'a': 'Ang TeachMe ay gabay lamang sa pag-aaral. Hindi nito kayang suriin ang lahat ng mensahe o link. Magtanong pa rin sa kapamilya kung hindi sigurado.',
    'q_en': 'Is everything TeachMe says always right?',
    'a_en': 'TeachMe is only a learning guide. It cannot check every message or link. Still ask a family member if you are not sure.',
  },
];
