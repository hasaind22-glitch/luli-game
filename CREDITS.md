# لولي — أرصدة الأصوات (Sound Credits)

أصوات المرحلة الثانية الاحترافية (v0.13.0، أُضيفت 2026-12-11). كل صوت
قُصّ ووُحّدت جهارته (loudnorm) وحُوّل إلى Ogg Vorbis ‏48kHz أحادي قبل
إدخاله اللعبة. الملفات في `audio/pro_*.ogg`.

## المصادر والتراخيص

### rubberduck — حزم CC0 على OpenGameArt
- «80 CC0 creature SFX» — https://opengameart.org/content/80-cc0-creature-sfx — CC0 1.0
- «80 CC0 creture SFX #2» — https://opengameart.org/content/80-cc0-creture-sfx-2 — CC0 1.0
- «80 CC0 RPG SFX» — https://opengameart.org/content/80-cc0-rpg-sfx — CC0 1.0

### n4 — «Basic Sound Effects» على OpenGameArt
- https://opengameart.org/content/basic-sound-effects — CC0 1.0

### Gunshot Sounds (Tabasco / Vincent Sevedge) على OpenGameArt
- https://opengameart.org/content/gunshot-sounds
- صفحة OpenGameArt تعرض الترخيص CC0، لكن ملف `creativecommons.txt`
  داخل الحزمة نفسها يقول: Copyright (c) 2009 Vincent Sevedge،
  Creative Commons Attribution 3.0 Unported (CC BY 3.0). نلتزم بالأشد:
  يُنسب العمل إلى Vincent Sevedge هنا، وهو ما يفي بشرط النسبة في الحالتين.

## خريطة الملفات

| ملف اللعبة | المصدر | الاستعمال |
|---|---|---|
| `pro_shot.ogg` | `sks.wav` (Gunshot Sounds) أول طلقة مقصوصة | طلقة البندقية |
| `pro_hit.ogg` | `creature_hurt_01.ogg` (RPG SFX) | إصابة عدو |
| `pro_spider_alert.ogg` | `bug_01.ogg` (creature SFX) | تنبيه/هجوم العنكبوت |
| `pro_spider_die.ogg` | `bug_06.ogg` (creature SFX #2) | موت العنكبوت |
| `pro_ghost_wail.ogg` | `scream_01.ogg` (creature SFX) + صدى | عويل الشبح عند المطاردة |
| `pro_ghost_lunge.ogg` | `breath_02.ogg` (creature SFX #2) + صدى | اندفاع الشبح |
| `pro_ghost_die.ogg` | `alien_08.ogg` (creature SFX #2) + صدى | موت الشبح |
| `pro_walker_alert.ogg` | `roar_04.ogg` (creature SFX #2) | زمجرة المشّاء/الضخم |
| `pro_walker_hit.ogg` | `grunt_06.ogg` (creature SFX #2) | إصابة الضخم (الضربة الأولى) |
| `pro_walker_die.ogg` | `die_02.ogg` (creature SFX #2) | موت المشّاء |
| `pro_brute_die.ogg` | `die_04.ogg` (creature SFX #2) | موت الضخم |
| `pro_walker_step.ogg` | `stomp_01.ogg` (creature SFX #2) | خطوات ثقيلة أثناء المطاردة |
| `pro_lurker_alert.ogg` | `attack_05.ogg` (creature SFX #2) | تنبيه الكامن |
| `pro_lurker_lunge.ogg` | `attack_02.ogg` (creature SFX #2) | هجوم الكامن |
| `pro_lurker_die.ogg` | `die_01.ogg` (creature SFX #2) | موت الكامن |
| `pro_bat_swoop.ogg` | `alien_11.ogg` (creature SFX #2) | صرير انقضاض الخفاش |
| `pro_bat_die.ogg` | `bug_11.ogg` (creature SFX #2) | موت الخفاش |
| `pro_oar_splash.ogg` | ~~`splash1.mp3`~~ استُبدل في v0.14.1 بتسجيل مجداف حقيقي (انظر أسفل) | مجداف بالماء |
| `pro_boat_creak.ogg` | `wood_04.ogg` (RPG SFX) | صرير خشب القارب |
| `pro_thread_creak.ogg` | `wood_02.ogg` (RPG SFX) | صرير خيط العنكبوت |

بقية أصوات اللعبة (موسيقى البيانو، الأجواء، الواجهة…) مولّدة
داخلياً بسكربتات المشروع (`gen_music.py` / `gen_sfx*.py`).

## المرحلة الثالثة (أُضيفت 2026-12-11)

نباح الكلب صار تسجيلاً حقيقياً (لا مولّداً)، وأُضيفت أصوات ثلاثة أعداء
جدد: الوحش المهاجم (charger)، والساقط من السقف (dropper)، والباصق
(spitter). كل صوت قُصّ ووُحّدت جهارته (loudnorm، نحو ‎-15 LUFS مثل
أصوات المرحلة الثانية) وحُوّل إلى Ogg Vorbis ‏48kHz أحادي.

### مصادر المرحلة الثالثة وتراخيصها

- «Dog barking mono» — Brandon Morris — https://opengameart.org/content/dog-barking-mono
  — ترخيص مزدوج OGA-BY 3.0 / CC0 1.0، ونستعمله بموجب CC0 (مع ذكر
  المؤلف هنا). تسجيل ميداني بمسجّل Tascam محمول، أزال المؤلف ضجيج
  الخلفية وأبقى نباح الكلب؛ قصصنا أول نباحين من `dog_barking_mono.wav`.
- حزم rubberduck أعلاه نفسها (CC0 1.0): «80 CC0 creature SFX»
  و«80 CC0 creture SFX #2» — ملفات لم تُستعمل في المرحلة الثانية.

| ملف اللعبة | الملف الأصلي والمصدر | الترخيص | الاستعمال |
|---|---|---|---|
| `pro_bark.ogg` | `dog_barking_mono.wav` (Dog barking mono — Brandon Morris، OpenGameArt) أول نباحين | CC0 1.0 (مزدوج مع OGA-BY 3.0) | نباح الكلب الحقيقي |
| `pro_charger_alert.ogg` | `nose.ogg` (80 CC0 creature SFX) | CC0 1.0 | شخير/تنبيه الوحش المهاجم |
| `pro_charger_attack.ogg` | `monster_04.ogg` (80 CC0 creature SFX) | CC0 1.0 | هدير هجوم الوحش المهاجم |
| `pro_charger_hit.ogg` | `grunt_08.ogg` (80 CC0 creture SFX #2) | CC0 1.0 | إصابة الوحش المهاجم |
| `pro_charger_die.ogg` | `die_03.ogg` (80 CC0 creture SFX #2) | CC0 1.0 | موت الوحش المهاجم |
| `pro_dropper_alert.ogg` | `scream_02.ogg` (80 CC0 creature SFX) | CC0 1.0 | صرخة تنبيه الساقط |
| `pro_dropper_attack.ogg` | `alien_07.ogg` (80 CC0 creture SFX #2) | CC0 1.0 | انقضاض/هجوم الساقط |
| `pro_dropper_die.ogg` | `bug_10.ogg` (80 CC0 creture SFX #2) | CC0 1.0 | موت الساقط |
| `pro_spitter_spit.ogg` | `spit_02.ogg` (80 CC0 creature SFX) | CC0 1.0 | إطلاق بصقة الباصق |
| `pro_spitter_splat.ogg` | `slime_08.ogg` (80 CC0 creture SFX #2) | CC0 1.0 | ارتطام البصقة |
| `pro_spitter_die.ogg` | `burble_02.ogg` (80 CC0 creature SFX) | CC0 1.0 | موت الباصق |

## v0.14.1 — صوت تجديف ماء حقيقي

محمد قال إن صوت التجديف السابق (رشة مركّبة + صرير خشب على مؤقّت
ثابت) يشبه الطبول وطلب تجديف ماء حقيقياً. البديل: ثلاث ضربات مجداف
مختلفة مسجلة ميدانياً، تُشغَّل واحدة بكل دورة تجديف متزامنة مع إطار
غمس المجداف بالأنميشن، بالتناوب حتى لا يتكرر نفس الصوت.

- «Water - Paddle Strokes» — EpicWizard — Freesound
  https://freesound.org/people/EpicWizard/packs/17730/
  — Creative Commons 0 (CC0 1.0). تسجيل ميداني بمسجّل Zoom H4 في
  Okanagan, BC — ضربات مجداف حقيقية في الماء.

| ملف اللعبة | الملف الأصلي والمصدر | الترخيص | الاستعمال |
|---|---|---|---|
| `pro_oar_splash.ogg` | `Water_Paddle_med_013.wav` (EpicWizard، Freesound) | CC0 1.0 | ضربة تجديف 1 |
| `pro_oar2.ogg` | `Water_Paddle_med_002.wav` (EpicWizard، Freesound) | CC0 1.0 | ضربة تجديف 2 |
| `pro_oar3.ogg` | `Water_Paddle_soft_021.wav` (EpicWizard، Freesound) | CC0 1.0 | ضربة تجديف 3 |

## v0.14.2 — موسيقى حزينة جديدة

محمد طلب موسيقى جميلة بطابع حزين باللعبة والمراحل. اللحن الرئيسي
(الخريطة والقوائم والفصل الثاني) واللحن الليلي (الفصل الأول) كلاهما
CC0 من OpenGameArt، مع قصّ الصمت الختامي ودمج نهاية كل مقطع ببدايته
(crossfade) حتى يكون التكرار سلساً بلا قفزة، وتوحيد جهارة
(loudnorm نحو ‎-14 LUFS) وتحويل إلى Ogg Vorbis ‏48kHz ستيريو.
الانتقال بين اللحنين تلاشٍ متبادل (crossfade) داخل اللعبة.

- «The longing» — Ruhinre — https://opengameart.org/content/the-longing
  — CC0 1.0. مقطع حزين متكرر (melancholic loop).
- «Emotional piano loop» — extenz —
  https://opengameart.org/content/emotional-piano-loop — CC0 1.0.
  حلقة بيانو حزينة.

| ملف اللعبة | الملف الأصلي والمصدر | الترخيص | الاستعمال |
|---|---|---|---|
| `music_theme.ogg` | `longing.ogg` (The longing — Ruhinre، OpenGameArt) | CC0 1.0 | اللحن الرئيسي: الخريطة والقوائم والفصل الثاني |
| `music_night.ogg` | `Piano Loop.wav` (Emotional piano loop — extenz، OpenGameArt) | CC0 1.0 | لحن الفصل الأول الليلي |

الموسيقى السابقة (`music_loop.ogg` / `music_sad_piano.ogg`) مولّدة
داخلياً بسكربتات المشروع ولم تعد تُشغَّل.

## كهف المرحلة 18 (v0.15.0، أُضيف 2026-12-11)

أجواء الكهف (`audio/pro_cave_amb.ogg`) مزيج من تسجيلين ميدانيين حقيقيين
بترخيص CC0 1.0 من OpenGameArt، قُصّا ومُزجا مع تلاشٍ عند الطرفين
للتكرار السلس ووُحّدت جهارتهما (loudnorm) وحُوّلا Ogg ‏48kHz:

- «Crickets Ambient Noise - loopable» — Wolfgang_ (Ted Kerr) —
  https://opengameart.org/content/crickets-ambient-noise-loopable — CC0 1.0
  (صراصير/حشرات ليل حقيقية)
- «Dripping water loop» — Independent.nu —
  https://opengameart.org/content/dripping-water-loop — CC0 1.0
  (قطرات ماء كهف حقيقية)

## الفصل الثالث «الجبال» (v0.18.0، أُضيف 2026-12-12)

- رسوم النسر (`assets/eagle/`) مولّدة داخلياً بسكربت المشروع
  `gen_eagle.py` (PIL، أسلوب الظلال) — لا أصول خارجية.
- موسيقى الفصل الثالث: اللحن الرئيسي الحزين نفسه (`music_theme.ogg`،
  CC0 كما أعلاه) مع رفع أجواء الرياح الموجودة (`amb_wind_loop.ogg`)
  وخفض الصراصير — لا ملفات صوت جديدة. صرخة النسر تستعمل
  `pro_bat_swoop.ogg` بطبقة أخفض، وموته `pro_bat_die.ogg` بطبقة أخفض
  (مصدرهما موثق في قسم أصوات الأعداء أعلاه).

## الجبال السوداء المطعّمة والكلب الملون (v0.18.2)

- خلفية الفصل الثالث «الجبال» (الخريطة والمراحل): سلاسل سوداء بأسلوب
  ظلال اللعبة مع ملمس (طبقات صخر، ثلج غير منتظم الحواف، حصى،
  سفوح صنوبر)، مولّدة داخلياً بسكربت المشروع `gen_mountains.py`
  (PIL/numpy) — بطلب محمد («بالطابع الاسود وليس صور حقيقه.. مطعمه»).
  صورة أنابورنا الحقيقية من v0.18.1 حُذفت نهائياً ولم تعد مستعملة.
- الكلب الملون (`assets/dog/`): من «Husky Sprites» — Hellkipz /
  Shepardskin، عبر OpenGameArt:
  https://opengameart.org/content/husky-sprites
  الترخيص: **CC0 1.0** — http://creativecommons.org/publicdomain/zero/1.0/
  المعالجة (`gen_dog.py`): قلب الاتجاه ليواجه يميناً، إعادة تلوين من
  الأسود/الأبيض إلى لوحة أنس ولولي الدافئة (سرج بني غامق، بطن كريمي)
  مع طوق أحمر، وتقسيم الصفوف إلى وقوف/مشي/ركض/جلوس/نباح/قفز.
  حركة الحفر مشتقة من إطارات الجلوس بميلان الأنف لأسفل (لا صف حفر
  في المصدر)، والسباحة تستعمل إطارات الركض بإيقاع أبطأ.

## العنكبوت العملاق — زعيم الفصل الثالث (v0.20.0، أُضيف 2026-12-12)

بطلب محمد: نهاية الفصل الثالث صارت قتال زعيم «العنكبوت العملاق»
بالتعاون مع الكلب بدل سيناريو الخطف المكرر — الكلب يستدرجه بنباحه
ليصطدم بصخرة فينكشف كيسه المتوهّج، ثم يأسر العنكبوت الكلب بشبكته
فيحرّره أنس بضرب الخيوط، ثم يغضب ويسرع، وعند هزيمته ينهار ثم ينهض
جريحاً ويخطف لولي ويطير بها نحو الكهوف بأجنحة حريرية.

- رسم العنكبوت العملاق وساحة العشّ (صخور، شباك، شرنقة لولي، أجنحة
  حريرية) مولّد داخلياً بالكود في `game.gd` (`_build_boss_arena` /
  `_build_boss_spider`) بأسلوب الظلال الأسود المطعّم مع لمسات ملوّنة
  (بنفسجي/قرمزي) — لا أصول خارجية جديدة.
- لا ملفات صوت جديدة: كل الأصوات إعادة استعمال موثقة أعلاه بطبقات
  مختلفة — زمجرة الزعيم وصرخته (`pro_walker_alert.ogg` /
  `pro_ghost_wail.ogg` بطبقة منخفضة)، اصطدامه بالصخرة
  (`sfx_rumble.wav` + `pro_walker_hit.ogg`)، إصابة نقطة الضعف
  (`pro_hit.ogg` + `pro_spider_die.ogg` بطبقة منخفضة)، ارتداد الرصاص
  عن الدرع (`sfx_clank.wav`)، بصقة الشبكة وأسر الكلب
  (`pro_spitter_spit.ogg` / `pro_spitter_splat.ogg`)، انهياره
  (`pro_brute_die.ogg` بطبقة منخفضة)، ونباح الكلب الحقيقي
  (`pro_bark.ogg`). مصادرها وتراخيصها (CC0) موثقة في أقسامها أعلاه.
- موسيقى القتال: لحن الفصل الأول الليلي الداكن نفسه
  (`music_night.ogg`، CC0 كما أعلاه) يحلّ محل اللحن الرئيسي أثناء
  القتال ثم يعود اللحن الرئيسي عند لمّ الشمل — لا ملف جديد.

## العنكبوت العملاق المصدري والقلوب كأرواح (v0.21.0، أُضيف 2026-12-12)

بطلب محمد: «العنكبوت الاخير اخذي عنكبوت من مصادر ولا ترسميه اريد
حركاته واصواته حقيقه واقعيه . باسلوب لولي» — فاستُبدل العنكبوت
المرسوم بالكود في v0.20.0 بعنكبوت مصدري متحرك، والقلوب المجموعة
صارت مخزون أرواح احتياطية محفوظاً (بداية 3، حد 9).

### رسم العنكبوت وحركاته
- «Spider» — Quaternius، من حزمة «LowPoly Animated Easy Enemies»:
  https://quaternius.itch.io/animated-easy-enemies
  (نسخة GLB عبر Poly Pizza: https://poly.pizza/m/yRYJiAJyiM)
  الترخيص: **CC0 1.0** — https://creativecommons.org/publicdomain/zero/1.0/
- المعالجة: رُندر النموذج جانبياً (Orthographic) في Godot من حركاته
  الحقيقية نفسها — Walk ‏(12 إطاراً)، Idle ‏(12)، Attack ‏(10)،
  Jump ‏(10، للانقضاض)، Death ‏(12، للانهيار) — إلى
  `assets/boss_spider/`، ثم قُلب ليواجه يميناً ودُرّج لونياً لأسلوب
  لولي (أسود مزرقّ بعيون قرمزية). لا رسم يدوي للعنكبوت؛ الأجنحة
  الحريرية وكيس نقطة الضعف المتوهج طبقات لعب فوقه كما قبل.
- تنازل صريح: النموذج Low-poly مُرندر، فحركاته حقيقية من المصدر
  لكن مظهره ليس فوتوغرافياً — هو أقرب مصدر CC0 متحرك كامل وُجد
  بأسلوب يليق بظلال لولي.

### أصوات العنكبوت العملاق (Freesound، كلها CC0 1.0)
قُصّت وخُفضت طبقتها (لعملاق) ووُحّدت جهارتها وحُوّلت Ogg ‏48kHz أحادي.

| ملف اللعبة | المصدر | الاستعمال |
|---|---|---|
| `pro_boss_scuttle.ogg` | «Spider_Scuttle.wav» — KL_Falcon — https://freesound.org/people/KL_Falcon/sounds/580511/ | جرجرة الأرجل أثناء المطاردة والانقضاض |
| `pro_boss_hiss.ogg` | «chitter.wav» — taure — https://freesound.org/people/taure/sounds/387068/ | فحيح/طقطقة قبل الهجوم وبصق الشبكة |
| `pro_boss_screech.ogg` | «Insect Animal Growl Chitter» — SecureSubset — https://freesound.org/people/SecureSubset/sounds/800277/ | صرخة البداية والاصطدام وإصابة الضعف والغضب والموت |
| `pro_boss_creep.ogg` | «creatures-scuttle-01.wav» — MinigunFiend — https://freesound.org/people/MinigunFiend/sounds/175228/ | زحف مخيف عند الغضب (المرحلة 3) |

## فراشات مرحلة 15 (v0.22.0)
- «Butterfly animation» (Blue Butterfly Animation) — Flixberry Entertainment:
  https://opengameart.org/content/butterfly-animation
  الترخيص: **CC-BY 4.0 / CC-BY 3.0** (المؤلف: لا حاجة للذكر، وإن ذُكر فباسم
  Flixberry Entertainment). استُخرجت إطارات رفرفة الأجنحة من ملف GIF
  المصدري إلى `assets/butterfly/fly0..7.png` ولُوّنت نسخ منها بألوان
  مختلفة داخل اللعبة؛ لا رسم يدوي للفراشات.
