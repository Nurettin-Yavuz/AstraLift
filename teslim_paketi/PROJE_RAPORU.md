# AstraLift — Proje Raporu

**Proje Adı:** AstraLift  
**Platform:** Android / iOS (Flutter 3.50 / Dart 3.14)  
**Sürüm:** 1.0.0+1  
**Teslim Dosyası:** `AstraLift-v1.0.0.apk` (Release APK, 57 MB)  
**Depo:** https://github.com/Nurettin-Yavuz/AstraLift

---

## 1. Proje Özeti ve Amacı

AstraLift, bireysel antrenman takibini oyunlaştırılmış sezonluk rütbe sistemiyle birleştiren çapraz platform (Flutter) bir mobil fitness uygulamasıdır. Kullanıcıların yalnızca set ve ağırlık kaydı tutmasını değil, yaptıkları toplam antrenman hacmini (kilo x tekrar) somut bir ilerlemeye dönüştürerek spor alışkanlığını sürdürülebilir kılmayı hedefler.

---

## 2. Mimari ve Kullanılan Teknolojiler

Uygulama **Feature-First** katmanlı mimari yapısında geliştirilmiştir (`lib/core` ve `lib/features` ayrımı). Toplam **46 kaynak Dart dosyası** ve **6 test dosyası** (38 test senaryosu) içerir.

| Katman / Alan | Kullanılan Teknoloji ve Yaklaşım |
| :--- | :--- |
| **Arayüz ve Framework** | Flutter (Dart 3), özel tasarım tokenları (`AppTokens`), açık ve koyu tema desteği (`ThemeManager`) |
| **Tipografi** | Gömülü offline Türkçe karakter destekli fontlar (`Barlow Condensed` ve `Nunito`) |
| **Arka Uç ve Veritabanı** | Supabase (PostgreSQL, PKCE tabanlı Auth, Realtime akışlar) |
| **Kimlik Doğrulama** | E-posta/Şifre, Google ile Giriş, iOS için Apple ile Giriş, E-posta doğrulama ve şifre sıfırlama |
| **Hata ve Güvenlik Yönetimi** | Tip güvenli `Result<T>` / `AppFailure` yapısı, `AuthGuard` oturum koruması, `InputValidator` girdi doğrulama |
| **Yerel Depolama ve Bildirim** | `shared_preferences`, `flutter_local_notifications` ve `timezone` ile zamanlanmış antrenman/dinlenme bildirimleri |
| **Paylaşım** | `share_plus` ve `path_provider` ile PR (kişisel rekor) hikaye kartı dışa aktarma |

---

## 3. Temel Özellikler

- **Kimlik Doğrulama ve Profil Kurulumu:** E-posta, Google ve Apple (iOS) ile giriş; boy, kilo, haftalık antrenman günü ve kas grubu programı oluşturma.
- **Günlük Antrenman Takibi:** Ana sayfada yatay takvim şeridi, seçilen güne ait hedef kas grupları, set/tekrar/ağırlık kayıtları, günlük hacim özeti ve seri (streak) takibi.
- **Evrensel Hareket Kütüphanesi:** 9 kas ve kategori grubunda (Göğüs, Sırt, Bacak, Omuz, Biceps, Triceps, Karın, Kardiyo, Kalistenik) toplam **105 egzersiz**, anlık arama ve programa favori ekleme.
- **Dinlenme Sayacı:** Setler arasında arka plan bildirim destekli geri sayım yöneticisi (`RestTimerManager`).
- **16 Kademeli Sezonluk Rütbe Sistemi:** `Bronze 1-3`, `Silver 1-3`, `Gold 1-3`, `Diamond 1-3`, `Nova 1-3` ve zirvede `Astra` kademeleri. Puanlama sezonluk toplam hacim (`kilo x tekrar`) üzerinden hesaplanır; sezonlar 45 günlük döngülerle yenilenir ve önceki sezon rütbesi profilde rozet olarak saklanır. Tek seferlik hacim artışları hile önleme amacıyla üst sınırla doğrulanır.
- **PR Hikaye Kartı Üreticisi:** Kişisel rekorlar (PR) veya rütbe başarıları için farklı neon tema seçenekleriyle sosyal medyada paylaşılabilir görsel kart üretimi.
- **Profil ve Ayarlar:** Fiziksel ölçü güncelleme, tarih bazlı kilo geçmişi grafiği, haftalık programı düzenleme, tema seçimi, bildirim açma/kapatma ve uygulama içi geri bildirim gönderimi.

---

## 4. Veritabanı Yapısı (Supabase PostgreSQL)

| Tablo | Görevi |
| :--- | :--- |
| `profiles` | Kullanıcı bilgileri, fiziksel ölçüler, haftalık program, aktif/geçmiş sezon rütbeleri, toplam hacim ve seri bilgileri |
| `exercise_logs` | Tarih bazlı egzersiz kayıtları, set/tekrar/ağırlık verileri ve kişisel rekor (PR) takibi |
| `kilo_history` | Kullanıcının zaman içindeki kilo değişim kayıtları |
| `feedback` | Uygulama içinden iletilen öneri ve hata bildirimleri |

Veritabanı servisinde Supabase Realtime akışlarına ek olarak yerel değişiklik yayıncısı (hibrit senkronizasyon) kullanılmış, böylece kullanıcı işlemlerinin arayüze gecikmesiz yansıması sağlanmıştır.

---

## 5. Uygulama Ekran Görüntüleri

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
| **8. PR Hikaye Kartı** | Kişisel rekorlar için özelleştirilebilir paylaşım kartı | ![PR Hikaye Kartı](ekran_goruntuleri/08_pr_hikaye_karti.png) |

---

## 6. Test ve Kalite Doğrulaması

- **Birim ve Widget Testleri:** `flutter test` ile çalıştırılan **38 testin tamamı (38/38)** başarıyla geçmiştir. Testler `RankService` sezon/rütbe hesaplamalarını, `InputValidator` doğrulamalarını, `Result`/`AppFailure` hata eşlemelerini, `ExerciseLibrary` filtrelemesini, çekirdek UI bileşenlerini ve açılış ekranı tema kontrollerini kapsar.
- **Derleme ve APK Üretimi:** Android tarafında Gradle 9.5.0 / Android Gradle Plugin 9.3.1 / Kotlin 2.4.20 yapılandırması ile `flutter build apk --release` komutu hatasız tamamlanmıştır.

---

## 7. APK Kurulum Bilgisi

1. `teslim_paketi/AstraLift-v1.0.0.apk` dosyasını bir Android cihaza aktarın.
2. Cihazda **Bilinmeyen kaynaklardan uygulama yükleme** iznini onaylayarak kurulumu tamamlayın.
3. Uygulamayı açarak yeni hesap oluşturabilir veya Google hesabınızla giriş yapabilirsiniz.
