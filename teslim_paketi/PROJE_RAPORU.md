# AstraLift — Detaylı Proje Raporu

**Proje Adı:** AstraLift  
**Slogan:** *Per Aspera Ad Astra (Zorluklardan Yıldızlara)*  
**Platform:** Android & iOS (Flutter 3.50.1 / Dart 3.14.0)  
**Sürüm:** 1.0.0+1  
**Teslim Dosyası:** `AstraLift-v1.0.0.apk` (Android Release APK, 57 MB)  
**Kaynak Kod Deposu:** https://github.com/Nurettin-Yavuz/AstraLift

---

## 1. Proje Özeti ve Amacı

AstraLift, klasik antrenman defteri yaklaşımını oyunlaştırılmış (gamified) sezonluk rütbe sistemiyle birleştiren çapraz platform bir mobil fitness takip uygulamasıdır. Uygulamanın temel amacı, sporcuların yalnızca set/tekrar/ağırlık kaydı tutmasını değil; harcadıkları emeği somut bir sezonluk hacim puanına, rütbe basamaklarına ve paylaşılabilir kişisel rekor (PR) başarılarına dönüştürerek antrenman disiplinini sürdürülebilir kılmaktır.

---

## 2. Mimari Yapı ve Tasarım Sistemi

Uygulama, bakım ve ölçeklenebilirliği kolaylaştırmak amacıyla **Feature-First (Özellik Odaklı) Katmanlı Mimari** ile geliştirilmiştir. Kod tabanı toplam **46 kaynak Dart dosyası** (~16.776 satır kod) ve **6 test dosyasından** (38 test senaryosu) oluşmaktadır.

### Dizin Yapısı
- `lib/core/` — Uygulama genelinde paylaşılan katmanlar:
  - `constants/` — Uygulama metinleri, Supabase yapılandırması ve 105 hareketlik evrensel egzersiz kütüphanesi (`ExerciseLibrary`)
  - `models/` — `UserProfile` ve `ExerciseLog` / `WorkoutSet` veri modelleri
  - `services/` — `AuthService`, `DatabaseService`, `RankService`, `NotificationService`, `RestTimerManager`
  - `security/` — Oturum koruma bileşeni (`AuthGuard`), kimlik yardımcıları (`auth_helpers.dart`) ve girdi doğrulama/sanitizasyon (`InputValidator`)
  - `errors/` — Dart 3 `sealed class` tabanlı tip güvenli `Result<T>` (`Success` / `Failure`) ve kullanıcı dostu Türkçe hata hiyerarşisi (`AppFailure`)
  - `theme/` — Tasarım tokenları (`AppTokens`), açık/koyu tema tanımları (`AppTheme`), tema yöneticisi (`ThemeManager`) ve offline gömülü tipografi yardımcısı (`AppFonts`)
  - `widgets/` — Yeniden kullanılabilir çekirdek bileşenler (`AppButton`, `AppCard`, `AppTextField`, `AppSectionHeader`, `AppEmptyState`, `AppErrorState`)
  - `utils/` — Yapılandırılmış günlükleme (`AppLogger`) ve ekran yaşam döngüsü takibi (`ScreenLogger`)
- `lib/features/` — Özellik bazlı ekran modülleri:
  - `splash/` — Açılış ekranı ve akıllı yönlendirme
  - `onboarding/` — 3 adımlı özel çizimli tanıtım akışı
  - `auth/` — Giriş, kayıt, e-posta doğrulama, şifre sıfırlama ve profil tamamlama
  - `home/` — 4 sekmeli ana yapı (`AnaSayfaTab`, `HareketlerTab`, `SiralamaTab`, `ProfilTab`), egzersiz log modalı, PR kutlama diyaloğu ve PR hikaye kartı üreticisi
  - `profile/` — Profil ayarları ve uygulama içi geri bildirim ekranı
  - `premium/` — Abonelik ve Pro plan ekranı (`PremiumPaywallScreen`)

### Tipografi ve Tema Altyapısı
- **Offline Gömülü Fontlar:** İnternet bağlantısına gerek kalmadan tüm Türkçe karakterleri (`İ, Ğ, Ş, Ç, Ö, Ü`) sorunsuz destekleyen **Barlow Condensed** (6 ağırlık, atletik başlıklar) ve **Nunito** (Variable + Italic, gövde metinleri) fontları `assets/fonts/` içine gömülmüştür.
- **Açık ve Koyu Tema:** `ThemeManager` üzerinden yönetilen ve `SharedPreferences` ile kalıcı saklanan açık/koyu tema desteği mevcuttur.

---

## 3. Kullanılan Paketler ve Görevleri

### Uygulama Bağımlılıkları (`dependencies`)

| Paket | Sürüm | Projede Kullanım Amacı |
| :--- | :--- | :--- |
| `supabase_flutter` | `^2.8.0` | PostgreSQL veritabanı işlemleri, PKCE akışlı kimlik doğrulama ve Realtime veri akışları |
| `google_sign_in` | `^7.2.0` | Android ve iOS cihazlarda yerel Google ID Token ile tek dokunuşta oturum açma |
| `sign_in_with_apple` | `^8.0.0` | iOS platformunda yerel Apple ID ile kimlik doğrulama (yalnızca iOS'ta görünür) |
| `shared_preferences` | `^2.5.5` | Onboarding tamamlanma durumu, tema tercihi ve bildirim açma/kapatma ayarlarının yerel saklanması |
| `flutter_local_notifications` | `^22.0.1` | Haftalık antrenman/dinlenme hatırlatıcıları ve set arası arka plan dinlenme sayacı bildirimleri |
| `timezone` | `^0.11.0` | `Europe/Istanbul` saat dilimine göre kesin zamanlı yerel bildirim planlaması |
| `image_picker` | `^1.1.2` | Profil fotoğrafı için cihaz kamerası veya galerisinden görsel seçimi |
| `share_plus` | `^13.1.0` | Üretilen PR ve rütbe hikaye kartlarının Instagram, WhatsApp ve diğer uygulamalara paylaşılması |
| `path_provider` | `^2.1.6` | Dışa aktarılan yüksek çözünürlüklü PNG kartlarının geçici dizine (`getTemporaryDirectory`) yazılması |
| `flutter_localizations` | SDK | Uygulama genelinde `tr_TR` Türkçe yerelleştirme ve tarih/saat biçimlendirme |
| `cupertino_icons` | `^1.0.8` | iOS tasarım diline uyumlu ikon desteği |

### Geliştirme ve Derleme Paketleri (`dev_dependencies` & `dependency_overrides`)

| Paket | Sürüm | Görevi |
| :--- | :--- | :--- |
| `flutter_test` | SDK | Birim (unit) ve arayüz (widget) testlerinin çalıştırılması |
| `flutter_lints` | `^6.0.0` | Dart/Flutter kod kalitesi ve statik analiz kuralları |
| `flutter_launcher_icons` | `^0.14.3` | `assets/images/astralift_logo.png` üzerinden Android ve iOS uygulama ikonlarının üretilmesi |
| `device_info_plus` / `package_info_plus` / `sign_in_with_apple` | `^13.1.0` / `^10.1.0` / `^8.1.0` | Geçişli bağımlılıkların modern Built-in Kotlin ve Android Gradle 9.x ile uyumlu derlenmesi (`dependency_overrides`) |

---

## 4. Uygulama Özellikleri (Modül Bazlı)

### 4.1. Açılış (Splash) ve Tanıtım (Onboarding)
- **Akıllı Başlangıç Yönlendirmesi:** `AcilisEkrani`, yerel depolamadaki onboarding durumunu ve Supabase aktif oturumunu kontrol eder. Kullanıcı ilk kez açıyorsa `OnboardingEkrani`'na, oturumu yoksa `GirisEkrani`'na, oturumu varsa doğrudan `AnaEkran`'a yönlendirir.
- **3 Adımlı Onboarding:** *Arena Ekosistemi*, *Rütbe ve İlerleme* ve *Gerçek Güç* başlıkları altında özel `CustomPainter` vektör çizimleri (dambıl, yıldız, onay) ve akıcı parçacık/parlama animasyonları sunar.

### 4.2. Kimlik Doğrulama, Güvenlik ve Profil Kurulumu
- **Çoklu Giriş Seçenekleri:** E-posta/şifre, Google ile Giriş ve (iOS cihazlarda) Apple ile Giriş desteklenir. Sosyal girişlerde isim alanı boş gelirse e-posta ön ekinden otomatik kullanıcı adı türetilir.
- **Form Doğrulama ve Sanitizasyon:** `InputValidator` sınıfı e-posta formatı, kayıt sırasında harf+rakam içeren minimum şifre uzunluğu, ad-soyad (en az iki kelime) ve sayısal ölçü aralıklarını (boy, kilo, ağırlık, tekrar) doğrular.
- **Oturum Koruması ve Kurtarma:** `AuthGuard` yetkisiz erişimleri engeller; `PASSWORD_RECOVERY` olayında kullanıcı doğrudan `SifreSifirlamaEkrani`'na yönlendirilir.
- **Profil Tamamlama:** İlk kayıttan sonra kullanıcı avatarını, boyunu, kilosunu ve haftanın hangi günlerinde hangi kas gruplarını çalışacağını seçerek kişisel programını oluşturur.

### 4.3. Ana Sayfa (Günlük Takip ve Sezon Özeti)
- **Sezonluk Rütbe Kartı:** Kullanıcının mevcut rütbesi, aktif sezon numarası (ör. `2026-S8`), sezon toplam hacmi, bir sonraki rütbeye kalan kilogram miktarı, yüzde ilerleme çubuğu, sezon bitiş tarihi ve bir önceki sezonun rütbe rozeti tek kartta gösterilir.
- **Yatay Takvim Şeridi:** Günler arasında hızlı geçiş yapılabilir; seçilen günün antrenman mı yoksa dinlenme günü mü olduğu ve hedef kas grupları vurgulanır.
- **Günlük Özet ve Haftalık Program:** Seçilen gün kaydedilen egzersizler set/tekrar/ağırlık detaylarıyla listelenir; seri (streak) sayacı ve haftalık kas grubu dağılımı takip edilir.

### 4.4. Evrensel Hareket Kütüphanesi, Log Girişi ve Dinlenme Sayacı
- **105 Hareketlik Kütüphane (`ExerciseLibrary`):** 9 farklı kategori (**Göğüs, Sırt, Bacak, Omuz, Biceps, Triceps, Karın, Kardiyo, Kalistenik**) altında toplam 105 egzersiz yer alır.
- **Akıllı Arama ve Program Favorileri:** Kullanıcı anlık metin araması yapabilir, kas grubuna göre filtreleyebilir ve yıldız ikonuyla sevdiği hareketleri kendi antrenman programına ekleyebilir.
- **Egzersiz Log Modalı (`EgzersizLogModal`):** Bir harekete dokunulduğunda açılan modalda kullanıcının o hareketteki **son antrenman kaydı** referans olarak canlı gösterilir. Sınırsız set ekleme/silme, kilo/tekrar girişi ve set tamamlama işareti bulunur.
- **Anlık PR Algılama ve Kutlama:** Kaydedilen ağırlık kullanıcının önceki kişisel rekorunu (PR) aştığında sistem bunu otomatik algılar ve `PrKutlamaDiyalog` ile kullanıcıyı kutlayarak tek dokunuşla paylaşım kartına yönlendirir.
- **Entegre Dinlenme Sayacı (`RestTimerManager`):** Set tamamlandığında seçilen süreye göre (varsayılan 90 saniye) uygulama genelinde çalışan geri sayım başlatılır ve arka plan bildirimiyle senkronize edilir.

### 4.5. 16 Kademeli Sezonluk Rütbe Sistemi ve Sıralama (Arena)
- **Hacim Odaklı Puanlama (`RankService`):** Rütbe ilerlemesi sezonluk toplam hacim (`Σ kilo x tekrar`) üzerinden hesaplanır.
- **45 Günlük Sezon Döngüsü:** 1 Ocak 2026 epoch tarihinden itibaren her 45 günde bir yeni sezon başlar (`2026-S1`, `2026-S2`...). Sezon sıfırlandığında önceki sezonun bitiş rütbesi profile rozet olarak işlenir.
- **Hile Önleme Sınırı:** Tek bir antrenman oturumunda eklenebilecek maksimum hacim artışı `100.000 kg` ile sınırlandırılmıştır (`clampVolumeDelta`).
- **Liderlik Tablosu (`SiralamaTab`):** Kullanıcılar hem genel rütbe sıralamasında hem de kas grubu ve egzersiz bazlı PR liderlik tablolarında rekabet eder.

| Rütbe Grubu | Kademeler ve Minimum Sezon Hacmi (kg) |
| :--- | :--- |
| **Bronze** | Bronze 1: `0` · Bronze 2: `1.250` · Bronze 3: `3.750` |
| **Silver** | Silver 1: `7.500` · Silver 2: `17.500` · Silver 3: `30.000` |
| **Gold** | Gold 1: `50.000` · Gold 2: `87.500` · Gold 3: `125.000` |
| **Diamond** | Diamond 1: `187.500` · Diamond 2: `250.000` · Diamond 3: `325.000` |
| **Nova** | Nova 1: `412.500` · Nova 2: `500.000` · Nova 3: `625.000` |
| **Astra (Zirve)** | Astra: `750.000+` |

### 4.6. Bildirim Sistemi (`NotificationService`)
Uygulama, `flutter_local_notifications` ve `timezone` (`Europe/Istanbul`) altyapısı üzerine kurulu kapsamlı bir yerel bildirim motoruna sahiptir:
- **Haftalık Program Bazlı Akıllı Planlama:** Kullanıcının haftalık programına göre 7 gün otomatik planlanır:
  - **Antrenman Günleri (Saat 09:00):** `"SPOR VAKTİ!"` başlığıyla o gün çalışılacak kas grupları ve 10 farklı motivasyon mesajından rastgele seçilen bir metin gönderilir.
  - **Dinlenme Günleri (Saat 12:00):** `"DİNLENME GÜNÜ"` başlığıyla 4 farklı toparlanma mesajından biri gönderilir.
- **Kesin Zamanlama ve Pil Uyumluluğu:** Android'de `astralift_reminders` kanalı, `BigTextStyleInformation` ve `AndroidScheduleMode.exactAllowWhileIdle` kullanılarak cihaz uyku modundayken bile haftalık tekrar eden (`DateTimeComponents.dayOfWeekAndTime`) bildirimlerin zamanında düşmesi sağlanır.
- **Set Arası Dinlenme Sayacı Bildirimi:** `RestTimerManager` başlatıldığında `astralift_rest_timer` kanalı üzerinden (ID: 777) süre dolumu için sesli ve titreşimli `"Dinlenme Süresi Bitti!"` bildirimi zamanlanır. Kullanıcı uygulamadan çıksa bile süre bitiminde uyarılır; sayaç erken durdurulursa bildirim otomatik iptal edilir.
- **İzin ve Tercih Yönetimi:** Android ve iOS için platforma özel bildirim izinleri istenir; kullanıcı profil ayarlarından tek anahtarla tüm bildirimleri açıp kapatabilir.

### 4.7. Sosyal Paylaşım ve PR Hikaye Kartı Üreticisi (`PrStoryGeneratorScreen`)
Kullanıcıların kırdıkları kişisel rekorları (PR) veya ulaştıkları yeni rütbeleri sosyal medyada paylaşabilmeleri için uygulama içi bir görsel kart stüdyosu geliştirilmiştir:
- **Çift Paylaşım Modu:** Hem egzersiz bazlı **PR Rekoru** (ör. *Bench Press — 110 KG*) hem de **Yeni Rütbe** paylaşımını destekler.
- **4 Neon Tema Seçeneği:** *Cyberpunk Moru*, *Neon Mavisi*, *Ateş Kırmızısı* ve *Altın Astra*. Rütbe paylaşım modunda kullanıcının rütbesine uygun tema otomatik seçilir.
- **Özelleştirme:** Kart üzerinde *Rütbemi Göster* ve *Logo Göster* seçenekleri anlık olarak açılıp kapatılabilir; kullanıcının Base64 veya URL tabanlı profil fotoğrafı karta işlenir.
- **3x Yüksek Çözünürlüklü Dışa Aktarım:** Kart bileşeni `RepaintBoundary` üzerinden `pixelRatio: 3.0` ile net PNG görüntüsüne dönüştürülür, `path_provider` ile geçici dizine (`astralift_pr_share.png`) yazılır ve `share_plus` üzerinden Instagram Hikaye, WhatsApp veya sistem paylaşım menüsüyle doğrudan paylaşılır.

### 4.8. Profil, Ayarlar, Geri Bildirim ve Premium
- **Profil ve Kilo Geçmişi:** Profil sekmesinde kullanıcı istatistikleri, tüm zamanların en yüksek rütbesi (`peakRank`), PR listesi ve tarih bazlı `kilo_history` değişim grafiği yer alır.
- **Profil Ayarları (`ProfilAyarlariEkrani`):** Görünen ad (Supabase Auth + veritabanı senkronize), avatar (`image_picker`), boy, kilo, haftalık antrenman programı, açık/koyu tema ve bildirim tercihleri tek ekrandan güncellenebilir.
- **Uygulama İçi Geri Bildirim (`GeriBildirimEkrani`):** Kullanıcılar *Dilek*, *Şikayet*, *Öneri* ve *Hata Bildirimi* kategorilerinde doğrudan Supabase `feedback` tablosuna kayıt bırakabilir.
- **Premium Ekranı (`PremiumPaywallScreen`):** Aylık ve yıllık (%47 tasarruflu) Pro plan karşılaştırmasını sunan abonelik arayüzü entegre edilmiştir.

---

## 5. Veritabanı Yapısı ve Hibrit Senkronizasyon (Supabase PostgreSQL)

| Tablo | İçerik ve Görevi |
| :--- | :--- |
| `profiles` | Kullanıcı kimliği, ad, e-posta, avatar, boy, kilo, haftalık program, favori hareketler, aktif/önceki/zirve rütbeler, sezon hacmi, PR kayıtları ve seri (`streakCount`) bilgileri |
| `exercise_logs` | Tarih bazlı egzersiz kayıtları, set listesi (`kilo`, `tekrar`), oturum hacmi ve kişisel rekor hesaplamaları |
| `kilo_history` | Kullanıcının kilo güncellemelerinin tarih damgalı geçmişi |
| `feedback` | Kullanıcıların gönderdiği dilek, şikayet, öneri ve hata kayıtları |

**Hibrit Senkronizasyon:** `DatabaseService`, Supabase Realtime akışlarına ek olarak yerel bir yayın mekanizması (`_changeNotifier`) kullanır. Profil güncelleme veya egzersiz kaydı gibi yerel yazma işlemleri tamamlandığında ilgili ekran akışları sayfa yenilemeye gerek kalmadan anında güncellenir.

---

## 6. Hata Yönetimi ve Test Doğrulaması

- **Güvenli Hata Eşleme (`Result<T>` & `AppFailure`):** Ağ (`SocketException`, `TimeoutException`), kimlik doğrulama (`AuthException`), veritabanı (`PostgrestException`), depolama (`StorageException`) ve doğrulama hataları ham teknik detay veya SQL bilgisi sızdırmadan anlaşılır Türkçe mesajlara dönüştürülür. Ayrıca `main.dart` içinde global `FlutterError.onError` ve `PlatformDispatcher.instance.onError` yakalayıcıları yer alır.
- **Otomatik Testler:** `flutter test` ile çalıştırılan **38/38** birim ve widget testi başarıyla geçmektedir:
  - `RankService` (45 günlük sezon kademeleri, hacim hesaplama, hile limiti, ilerleme oranı)
  - `InputValidator` (e-posta, şifre, ad-soyad, aralık sınırlandırma ve metin temizleme)
  - `Result` / `AppFailure` (tüm istisna türlerinin güvenli Türkçe hata dönüşümleri)
  - `ExerciseLibrary` (arama ve program günü filtreleme)
  - Çekirdek UI bileşenleri (`AppCard`, `AppTextField`, `AppEmptyState`, `AppErrorState`, `AppSectionHeader`) ve `AcilisEkrani` açık/koyu tema smoke testleri
- **Android Release Derlemesi:** Gradle 9.5.0, Android Gradle Plugin 9.3.1 ve Kotlin 2.4.20 yapılandırması ile `flutter build apk --release` komutu hatasız tamamlanmış, ikon fontları otomatik tree-shaking ile %99+ oranında küçültülmüştür.

---

## 7. Uygulama Ekran Görüntüleri

Ekran görüntüleri `ekran_goruntuleri/` klasöründe yüksek çözünürlüklü PNG formatında yer almaktadır:

| Ekran | Açıklama | Görsel |
| :--- | :--- | :--- |
| **1. Açılış (Splash)** | Marka kimliği ve oturum/onboarding yönlendirmesi | ![Açılış Ekranı](ekran_goruntuleri/01_acilis_ekrani.png) |
| **2. Tanıtım (Onboarding)** | Arena ekosistemi, rütbe ilerlemesi ve PR takibi tanıtımı | ![Onboarding Ekranı](ekran_goruntuleri/02_onboarding_arena.png) |
| **3. Giriş Ekranı** | E-posta/şifre doğrulamalı giriş ve Google ile oturum açma | ![Giriş Ekranı](ekran_goruntuleri/03_giris_ekrani.png) |
| **4. Kayıt Ekranı** | Form doğrulamalı yeni hesap oluşturma akışı | ![Kayıt Ekranı](ekran_goruntuleri/04_kayit_ekrani.png) |
| **5. Profil Tamamlama** | Boy, kilo ve haftalık kas grubu programı seçimi | ![Profil Tamamlama](ekran_goruntuleri/05_profil_tamamlama.png) |
| **6. Ana Sayfa** | Sezonluk rütbe ilerlemesi, günlük takvim ve antrenman özeti | ![Ana Sayfa](ekran_goruntuleri/06_ana_sayfa.png) |
| **7. Hareket Kütüphanesi** | 105 egzersizlik kategori filtreli ve aramalı liste | ![Hareket Kütüphanesi](ekran_goruntuleri/07_hareket_kutuphanesi.png) |
| **8. PR Hikaye Kartı** | Kişisel rekorlar için 4 neon temalı paylaşım kartı | ![PR Hikaye Kartı](ekran_goruntuleri/08_pr_hikaye_karti.png) |

---

## 8. APK Kurulum Adımları

1. `teslim_paketi/AstraLift-v1.0.0.apk` dosyasını bir Android cihaza aktarın.
2. Cihaz ayarlarından **Bilinmeyen kaynaklardan uygulama yükleme** iznini onaylayarak APK kurulumunu tamamlayın.
3. Uygulamayı açarak yeni hesap oluşturabilir veya Google hesabınızla giriş yaparak tüm özellikleri test edebilirsiniz.
