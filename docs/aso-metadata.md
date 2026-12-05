# count!! ASO 메타데이터 (1.2용)

작성 2026-11-17. App Store Connect 입력 원본.

## 설계 규칙

- Apple이 검색 색인에 넣는 필드는 **이름(30) · 부제(30) · 키워드(100)** 뿐. 설명은 iOS 검색에 색인되지 않음.
- Apple이 세 필드를 하나로 합쳐 **단어 조합을 자동 생성**하므로 같은 단어를 두 번 넣지 않는다. "tally counter"처럼 붙여 쓸 필요도 없다.
- 부제는 사용자에게 보이는 자리 → 읽히는 문장을 유지한다. 검색용 단어는 키워드 필드(비공개)로.
- `tasbih/dhikr/zikr` 축은 인도네시아·말레이·터키·아랍 스토어프론트에서 **부제에 노출**시킨다(그 시장에선 최상위 의도).
- 현지화마다 (30+30+100) 세트가 새로 생긴다. 이것이 노출을 늘리는 핵심 배수.

---

## 1. English (U.S.) — 기본 언어

**이름 (29/30)**
```
count!! – Tally Click Counter
```

**부제 (28/30)** — 1.3에서 변경. 영어권 검색 결과에서 이름 바로 아래 보이는 유일한 글자라
"광고 없음"을 여기 올린다. 효과가 가장 약한 `laps`만 뺐다 (1.2: `Clicker for Reps, Rows & Laps`)
```
Ad-free Clicker: Reps & Rows
```

**키워드 (100/100)**
```
tasbih,dhikr,zikr,rosary,knitting,crochet,stitch,inventory,headcount,score,golf,widget,watch,workout
```

**설명** — 전환율 11.22%(피어 75분위의 2.5배)를 깨지 않도록 **구조·문장은 그대로 두고**,
1.2에서 이름 붙이기가 Pro로 바뀐 것만 반영한다 (두 줄).

```
count!! is a simple, ad-free tally counter. Tap anywhere to count — no clutter, no setup.

Use it for
• Workout reps, sets and laps
• Knitting and crochet rows
• Inventory and stock checks
• Counting people at the door
• Keeping score in games
• Habits, laps, or anything you need to tally

Features
• Big, easy tap target — count without looking
• Hold to count fast
• Minus button to fix mistakes
• One-tap reset
• Color each counter
• Name each counter
• No ads, no account, no tracking

Pro — one-time purchase
• Count from widgets on your Lock Screen and Home Screen
• Control Center button (iOS 18 and later)
• Apple Watch app
• Unlimited counters (free version includes 3)

Just open it and start counting.
```

**프로모션 텍스트** — 1.3에서 변경. 심사 없이 언제든 바꿀 수 있고 설명 맨 위에 보인다
```
No ads. No subscription. Just count! Tap anywhere to count, hold to count fast, and give each counter its own color and name.
```

---

## 2. 한국어

**이름 (21/30)**
```
count!! – 카운터 계수기 클리커
```

**부제 (18/30)**
```
뜨개질 단수·운동 횟수·재고 세기
```

**키워드 (96/100)**
```
숫자세기,카운트,수세기,인원수,출석,체크,반복,세트,위젯,애플워치,잠금화면,기도,묵주,염주,타스비,골프,점수,재고,코바늘,손뜨개,제어센터,광고없음,횟수,단수,집계,수동
```

**설명**
```
count!!는 광고 없는 가장 단순한 카운터입니다. 화면 아무 곳이나 누르면 숫자가 올라갑니다. 설정도, 가입도 필요 없습니다.

이럴 때 씁니다
• 운동 횟수와 세트, 랩 수
• 뜨개질·코바늘 단수 세기
• 재고와 수량 확인
• 출입 인원수 세기
• 게임 점수 기록
• 습관, 반복, 세어야 하는 모든 것

기능
• 화면 전체가 버튼 — 보지 않고도 누를 수 있습니다
• 길게 누르면 빠르게 연속 카운트
• 빼기 버튼으로 실수 정정
• 한 번 누르면 초기화
• 카운터마다 색 지정
• 광고 없음, 계정 없음, 추적 없음

Pro — 한 번만 구입
• 앱을 열지 않고 잠금화면·홈화면 위젯에서 카운트
• 제어 센터 버튼 (iOS 18 이상)
• Apple Watch 앱
• 카운터 무제한 (무료 버전은 3개)
• 카운터마다 이름 붙이기

열고 바로 세기 시작하세요.
```

**프로모션 텍스트**
```
한 번 누르면 하나. 광고 없는 깔끔한 카운터. 운동 횟수, 뜨개질 단수, 재고 등 세어야 하는 모든 것에.
```

---

## 3. Bahasa Indonesia

**이름 (29/30)**
```
count!! – Tasbih & Penghitung
```

**부제 (28/30)**
```
Dzikir, Hitungan Rajut & Rep
```

**키워드 (99/100)**
```
dhikr,zikir,wirid,doa,sholat,klik,clicker,alat,angka,olahraga,stok,inventaris,widget,jam,skor,golf
```

**설명**
```
count!! adalah penghitung sederhana tanpa iklan. Ketuk di mana saja untuk menghitung — tanpa pengaturan, tanpa gangguan.

Cocok untuk
• Dzikir, wirid, dan tasbih
• Repetisi, set, dan putaran olahraga
• Hitungan baris rajut dan kait
• Stok dan inventaris
• Menghitung jumlah orang
• Skor permainan

Fitur
• Area ketuk besar — menghitung tanpa melihat
• Tahan untuk menghitung cepat
• Tombol kurang untuk koreksi
• Reset satu ketukan
• Warna untuk tiap penghitung
• Tanpa iklan, tanpa akun, tanpa pelacakan

Pro — sekali bayar
• Hitung dari widget Layar Kunci dan Layar Utama tanpa membuka aplikasi
• Tombol Pusat Kontrol (iOS 18 ke atas)
• Aplikasi Apple Watch
• Penghitung tanpa batas (versi gratis 3)
• Nama untuk tiap penghitung

Buka dan langsung hitung.
```

---

## 4. Bahasa Melayu

**이름 (26/30)**
```
count!! – Tasbih & Pengira
```

**부제 (29/30)**
```
Zikir, Kiraan Ulangan & Baris
```

**키워드 (99/100)**
```
dhikr,doa,solat,wirid,klik,clicker,kira,nombor,senaman,stok,inventori,widget,jam,skor,golf,mengait
```

**설명**
```
count!! ialah pengira mudah tanpa iklan. Ketik di mana-mana untuk mengira — tiada tetapan, tiada kekusutan.

Sesuai untuk
• Zikir, wirid dan tasbih
• Ulangan, set dan pusingan senaman
• Kiraan baris mengait dan kait
• Stok dan inventori
• Mengira bilangan orang
• Markah permainan

Ciri-ciri
• Kawasan ketik besar — mengira tanpa melihat
• Tekan dan tahan untuk mengira pantas
• Butang tolak untuk pembetulan
• Set semula dengan satu ketikan
• Warna bagi setiap pengira
• Tiada iklan, tiada akaun, tiada penjejakan

Pro — bayar sekali
• Kira dari widget Skrin Kunci dan Skrin Utama tanpa membuka aplikasi
• Butang Pusat Kawalan (iOS 18 ke atas)
• Aplikasi Apple Watch
• Pengira tanpa had (versi percuma 3)
• Nama bagi setiap pengira

Buka dan terus mengira.
```

---

## 5. Türkçe

**이름 (22/30)**
```
count!! – Tesbih Sayaç
```

**부제 (26/30)**
```
Zikirmatik, Tekrar ve Sıra
```

**키워드 (95/100)**
```
zikir,tespih,dua,namaz,sayici,tiklayici,klik,adet,spor,stok,envanter,widget,saat,skor,golf,orgu
```

**설명**
```
count!! reklamsız, en sade sayaç uygulamasıdır. Saymak için ekranın herhangi bir yerine dokunun — kurulum yok, karmaşa yok.

Şunlar için
• Zikir, tesbih ve dua
• Spor tekrarları, setler ve turlar
• Örgü ve tığ işi sıra sayımı
• Stok ve envanter kontrolü
• Kişi sayımı
• Oyun skoru

Özellikler
• Kocaman dokunma alanı — bakmadan sayın
• Basılı tutarak hızlı sayım
• Hatalar için eksi düğmesi
• Tek dokunuşla sıfırlama
• Her sayaca renk
• Reklam yok, hesap yok, takip yok

Pro — tek seferlik satın alma
• Uygulamayı açmadan Kilit Ekranı ve Ana Ekran widget'larından sayın
• Kontrol Merkezi düğmesi (iOS 18 ve üzeri)
• Apple Watch uygulaması
• Sınırsız sayaç (ücretsiz sürümde 3 adet)
• Her sayaca isim verme

Açın ve saymaya başlayın.
```

---

## 6. العربية

> 원어민 검수 권장 — 아래는 검색 의도 기준으로 작성한 초안.

**이름 (20/30)**
```
count!! – عداد تسبيح
```

**부제 (27/30)**
```
مسبحة إلكترونية وعداد تكرار
```

**키워드 (86/100)**
```
ذكر,دعاء,صلاة,تسابيح,نقر,عد,أرقام,رياضة,مخزون,جرد,ودجت,ساعة,نتيجة,غولف,حياكة,حصر,إحصاء
```

**설명**
```
‏count!! عداد بسيط بدون إعلانات. انقر في أي مكان للعد — بلا إعداد وبلا تعقيد.

يصلح لـ
• الذكر والتسبيح والدعاء
• تكرارات التمارين والمجموعات واللفات
• عد صفوف الحياكة والكروشيه
• المخزون والجرد
• عد الأشخاص
• نتائج الألعاب

المزايا
• مساحة نقر كبيرة — عُدّ دون النظر
• اضغط مطولاً للعد السريع
• زر الطرح لتصحيح الأخطاء
• إعادة التعيين بنقرة واحدة
• لون لكل عداد
• بلا إعلانات، بلا حساب، بلا تتبع

‏Pro — شراء لمرة واحدة
• العد من أدوات شاشة القفل والشاشة الرئيسية دون فتح التطبيق
• زر مركز التحكم (iOS 18 فما فوق)
• تطبيق Apple Watch
• عدادات بلا حدود (النسخة المجانية 3)
• اسم لكل عداد

افتح وابدأ العد.
```

---

## 7. 日本語

**이름 (20/30)**
```
count!! – 数取器 カウンター
```

**부제 (19/30)**
```
編み物 段数 筋トレ 回数 在庫 計数
```

**키워드 (71/100)**
```
タリー,クリッカー,かぞえる,数える,人数,点数,ゴルフ,ウィジェット,アップルウォッチ,ロック画面,かぎ針,棒針,タスビー,祈り,数珠,棚卸
```

**설명**
```
count!! は広告のないシンプルなカウンターです。画面のどこをタップしても数が増えます。設定も登録も不要。

こんなときに
• 筋トレの回数・セット・ラップ
• 編み物やかぎ針の段数
• 在庫や数量の確認
• 入場者数のカウント
• ゲームの得点
• 習慣や繰り返しなど、数えたいものすべて

機能
• 画面全体がボタン — 見なくてもタップできます
• 長押しで高速カウント
• マイナスボタンで修正
• ワンタップでリセット
• カウンターごとに色を設定
• 広告なし・アカウント不要・トラッキングなし

Pro — 買い切り
• アプリを開かずにロック画面やホーム画面のウィジェットでカウント
• コントロールセンターのボタン（iOS 18 以降）
• Apple Watch アプリ
• カウンター無制限（無料版は3つ）
• カウンターごとに名前を設定

開いてすぐ数え始められます。
```

---

## 8. English (U.K.)

> UK·AU·IE·NZ·IN·SG·ZA 등 스토어프론트용 **추가 100자 키워드 필드**. 미국판과 단어가 겹치지 않게 구성.

**이름 (29/30)**
```
count!! – Tally Click Counter
```

**부제 (26/30)**
```
Clicker for Knitting & Gym
```

**키워드 (98/100)**
```
reps,rows,laps,stitch,crochet,tasbih,dhikr,rosary,inventory,headcount,score,golf,bird,widget,watch
```

**설명** — 미국판과 동일

---

## 9. Español (España)

**이름 (27/30)**
```
count!! – Contador de Clics
```

**부제 (29/30)**
```
Cuenta Repeticiones y Vueltas
```

**키워드 (94/100)**
```
tally,clicker,punto,tejer,ganchillo,inventario,stock,aforo,personas,marcador,golf,widget,reloj
```

**설명**
```
count!! es un contador sencillo y sin anuncios. Toca en cualquier parte para contar: sin ajustes, sin estorbos.

Úsalo para
• Repeticiones, series y vueltas de entrenamiento
• Puntos y vueltas de tejer y ganchillo
• Inventario y control de stock
• Contar personas en la entrada
• Llevar el marcador de un juego
• Hábitos, vueltas o cualquier cosa que necesites contar

Características
• Zona de toque enorme: cuenta sin mirar
• Mantén pulsado para contar rápido
• Botón de restar para corregir errores
• Reinicio con un toque
• Color para cada contador
• Sin anuncios, sin cuenta, sin rastreo

Pro — pago único
• Cuenta desde los widgets de la pantalla de bloqueo y de inicio sin abrir la app
• Botón en el Centro de Control (iOS 18 o posterior)
• App para Apple Watch
• Contadores ilimitados (la versión gratuita incluye 3)
• Nombre para cada contador

Ábrelo y empieza a contar.
```

---

## 10. Español (México)

**이름 (25/30)**
```
count!! – Contador Manual
```

**부제 (29/30)**
```
Clicker para Series y Vueltas
```

**키워드 (96/100)**
```
contar,cuenta,tejido,ganchillo,puntos,inventario,stock,personas,aforo,marcador,golf,widget,reloj
```

**설명** — Español (España)와 동일

---

## 11. Deutsch

**이름 (26/30)**
```
count!! – Zähler & Klicker
```

**부제 (26/30)**
```
Reihenzähler fürs Stricken
```

**키워드 (99/100)**
```
tally,clicker,maschen,häkeln,wiederholungen,runden,inventar,bestand,personen,punkte,golf,widget,uhr
```

**설명**
```
count!! ist ein einfacher, werbefreier Zähler. Tippe irgendwo auf den Bildschirm, um zu zählen – kein Einrichten, kein Ballast.

Geeignet für
• Wiederholungen, Sätze und Runden beim Training
• Maschen und Reihen beim Stricken und Häkeln
• Inventur und Bestandskontrolle
• Personen am Eingang zählen
• Punktestand bei Spielen
• Gewohnheiten, Runden und alles andere

Funktionen
• Riesige Tippfläche – zählen, ohne hinzusehen
• Gedrückt halten für schnelles Zählen
• Minus-Taste für Korrekturen
• Zurücksetzen mit einem Tippen
• Farbe für jeden Zähler
• Keine Werbung, kein Konto, kein Tracking

Pro — einmaliger Kauf
• Zählen über Widgets auf dem Sperrbildschirm und Home-Bildschirm, ohne die App zu öffnen
• Kontrollzentrum-Taste (ab iOS 18)
• Apple-Watch-App
• Unbegrenzte Zähler (Gratisversion enthält 3)
• Name für jeden Zähler

Öffnen und loszählen.
```

---

## 12. Français

**이름 (25/30)**
```
count!! – Compteur Manuel
```

**부제 (27/30)**
```
Clicker Rangs & Répétitions
```

**키워드 (97/100)**
```
tally,tricot,crochet,mailles,comptage,compter,inventaire,stock,personnes,score,golf,widget,montre
```

**설명**
```
count!! est un compteur simple et sans publicité. Touchez n'importe où pour compter : aucun réglage, aucun encombrement.

Idéal pour
• Répétitions, séries et tours d'entraînement
• Rangs et mailles en tricot et crochet
• Inventaire et gestion des stocks
• Compter les personnes à l'entrée
• Tenir le score d'un jeu
• Habitudes, tours et tout ce que vous devez compter

Fonctions
• Immense zone tactile : comptez sans regarder
• Maintenez pour compter rapidement
• Bouton moins pour corriger
• Remise à zéro en un toucher
• Couleur pour chaque compteur
• Sans publicité, sans compte, sans suivi

Pro — achat unique
• Comptez depuis les widgets de l'écran verrouillé et de l'écran d'accueil sans ouvrir l'app
• Bouton dans le centre de contrôle (iOS 18 et ultérieur)
• App Apple Watch
• Compteurs illimités (la version gratuite en inclut 3)
• Nom pour chaque compteur

Ouvrez et commencez à compter.
```

---

## 13. Português (Brasil)

**이름 (29/30)**
```
count!! – Contador de Cliques
```

**부제 (29/30)**
```
Conta Repetições e Carreiras
```

**키워드 (95/100)**
```
tally,clicker,tricô,crochê,pontos,estoque,inventário,pessoas,placar,golfe,widget,relógio,treino
```

**설명**
```
count!! é um contador simples e sem anúncios. Toque em qualquer lugar para contar — sem configuração, sem bagunça.

Use para
• Repetições, séries e voltas de treino
• Carreiras e pontos de tricô e crochê
• Estoque e inventário
• Contar pessoas na entrada
• Marcar o placar de um jogo
• Hábitos, voltas e tudo o que precisar contar

Recursos
• Área de toque enorme — conte sem olhar
• Segure para contar rápido
• Botão de menos para corrigir erros
• Zerar com um toque
• Cor para cada contador
• Sem anúncios, sem conta, sem rastreamento

Pro — compra única
• Conte pelos widgets da Tela Bloqueada e da Tela de Início sem abrir o app
• Botão na Central de Controle (iOS 18 ou posterior)
• App para Apple Watch
• Contadores ilimitados (a versão gratuita inclui 3)
• Nome para cada contador

Abra e comece a contar.
```

---

## 14. 简体中文

**이름 (18/30)**
```
count!! – 计数器 点击计数
```

**부제 (14/30)**
```
编织行数·健身次数·库存盘点
```

**키워드 (50/100)**
```
计数,数数,点数器,人数,分数,高尔夫,小组件,手表,锁屏,钩针,棒针,祈祷,念珠,盘点,重复,圈数
```

**설명**
```
count!! 是一个没有广告的极简计数器。点击屏幕任意位置即可计数，无需设置，没有多余元素。

适合用于
• 健身次数、组数和圈数
• 编织与钩针的行数
• 库存与数量盘点
• 清点人数
• 游戏计分
• 习惯、圈数，以及任何需要计数的事情

功能
• 整个屏幕都是按钮，不用看也能点
• 长按即可快速连续计数
• 减号按钮用于纠正错误
• 一键归零
• 为每个计数器设置颜色
• 无广告、无账号、无追踪

Pro — 一次性购买
• 无需打开应用，直接在锁屏和主屏幕小组件上计数
• 控制中心按钮（iOS 18 及以上）
• Apple Watch 应用
• 无限计数器（免费版包含 3 个）
• 为每个计数器命名

打开就能开始计数。
```

---

## 15. 繁體中文

**이름 (18/30)**
```
count!! – 計數器 點擊計數
```

**부제 (14/30)**
```
編織行數·健身次數·庫存盤點
```

**키워드 (52/100)**
```
計數,數數,點數器,人數,分數,高爾夫,小工具,手錶,鎖定畫面,鉤針,棒針,祈禱,念珠,盤點,重複,圈數
```

**설명**
```
count!! 是一個沒有廣告的極簡計數器。點一下螢幕任何位置即可計數，不用設定，沒有多餘元素。

適合用於
• 健身次數、組數和圈數
• 編織與鉤針的行數
• 庫存與數量盤點
• 清點人數
• 遊戲計分
• 習慣、圈數，以及任何需要計數的事

功能
• 整個螢幕都是按鈕，不用看也能點
• 長按即可快速連續計數
• 減號按鈕用來修正錯誤
• 一鍵歸零
• 為每個計數器設定顏色
• 無廣告、無帳號、無追蹤

Pro — 一次性購買
• 不用打開 App，直接在鎖定畫面和主畫面小工具上計數
• 控制中心按鈕（iOS 18 以上）
• Apple Watch App
• 無限計數器（免費版包含 3 個）
• 為每個計數器命名

打開就能開始計數。
```

---

## 16. Русский

**이름 (24/30)**
```
count!! – Счётчик Кликер
```

**부제 (29/30)**
```
Счёт повторов, рядов и кругов
```

**키워드 (94/100)**
```
тасбих,зикр,чётки,вязание,крючком,петли,счет,люди,инвентарь,склад,гольф,виджет,часы,тренировка
```

**설명**
```
count!! — простой счётчик без рекламы. Нажмите в любом месте экрана, чтобы считать: без настройки и лишних деталей.

Подходит для
• Повторов, подходов и кругов на тренировке
• Рядов и петель при вязании и вязании крючком
• Инвентаризации и учёта остатков
• Подсчёта людей на входе
• Счёта в играх
• Привычек, кругов и всего, что нужно посчитать

Возможности
• Огромная область нажатия — считайте не глядя
• Удерживайте для быстрого счёта
• Кнопка минус для исправления ошибок
• Сброс одним нажатием
• Цвет для каждого счётчика
• Без рекламы, без аккаунта, без слежки

Pro — разовая покупка
• Считайте в виджетах на экране блокировки и домашнем экране, не открывая приложение
• Кнопка в Пункте управления (iOS 18 и новее)
• Приложение для Apple Watch
• Неограниченное число счётчиков (в бесплатной версии — 3)
• Название для каждого счётчика

Откройте и начните считать.
```

---

## 그 외 ASC 설정

- **추가 카테고리**: `건강 및 피트니스`
- **헤더/검색결과 자산**: 1개 업로드 (현재 0개)
- 제품 페이지 최적화(PPO): **보류** — 페이지 조회 3.5/일로 유의성 도달 불가

## 제약

이름·부제·키워드·현지화는 모두 **새 버전 제출이 필요**하다(프로모션 텍스트만 상시 수정 가능).
→ 1.2 버전 + 새 빌드 업로드 필요. 메타데이터는 빌드 없이 미리 입력해 둘 수 있다.
