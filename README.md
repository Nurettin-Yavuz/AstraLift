# AstraLift - Supabase Entegrasyon Kılavuzu

Bu kılavuz, AstraLift Flutter uygulamasına entegre edilen Supabase altyapısının (Kimlik Doğrulama, PostgreSQL Veritabanı, Gerçek Zamanlı Akışlar) detaylarını, yapılan kod değişikliklerini ve platform ayarlarını içermektedir.

---

## 📋 Genel Özeti ve Proje Bilgileri
- **Veritabanı ve Kimlik Doğrulama:** Supabase (PostgreSQL)
- **Giriş Yöntemleri:** E-posta/Şifre, Google ile Giriş, Apple ile Giriş.
- **Proje Kod Analizi Durumu:** `No issues found!` (Tamamen temiz, sıfır hata).
- **Veritabanı Yapısı:**
  - `profiles`: Kullanıcı profilleri, rütbeler, haftalık hacim ve pr kayıtları.
  - `kilo_history`: Kullanıcıların kilo değişim geçmişi.
  - `exercise_logs`: Günlük girilen egzersiz setleri ve kilo/tekrar verileri.
  - `feedback`: Dilek & şikayet bildirim kutusu.

---

## 📁 Sayfa Sayfa Yapılan Değişiklikler

### 1. Giriş Noktası & İlklendirme
- **[lib/main.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/main.dart)**
  - Uygulama başlatılırken `WidgetsFlutterBinding.ensureInitialized()` çağrısının hemen ardına `Supabase.initialize()` eklenerek Supabase istemcisi ilklendirildi.

### 2. Açılış Ekranı (Splash Screen)
- **[lib/features/splash/splash_screen.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/features/splash/splash_screen.dart)**
  - SharedPreferences üzerinden onboarding durum kontrolü bittikten sonraki yönlendirme mantığı güncellendi.
  - **Akış:** Onboarding tamamlanmamışsa -> `OnboardingEkrani`'na yönlendirilir. Onboarding tamamlanmışsa, `Supabase.instance.client.auth.currentSession` kontrol edilir. Kullanıcı oturum açmışsa doğrudan `AnaEkran`'a, açmamışsa `GirisEkrani`'na yönlendirilir.

### 3. Giriş Ekranı (Login Screen)
- **[lib/features/auth/giris_ekrani.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/features/auth/giris_ekrani.dart)**
  - **Tasarım:** Siyah arka plan üzerine neon mavi ve mor dairesel gradyan haleleri eklenerek estetik bir premium tema oluşturuldu.
  - **Özellikler:** 
    - E-posta ve şifre giriş form doğrulama (Validation).
    - Şifre göster/gizle butonu.
    - Şifre sıfırlama (Şifremi Unuttum) e-posta gönderimi.
    - Google ile Giriş ve Apple ile Giriş butonları.
    - **Apple Butonu Kuralı:** Apple ile giriş yerel olarak sadece iOS cihazlarında çalıştığı için, bu buton sadece iOS platformunda görünür yapıldı.

### 4. Kayıt Ekranı (Sign Up Screen)
- **[lib/features/auth/kayit_ekrani.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/features/auth/kayit_ekrani.dart)**
  - **Tasarım:** Giriş ekranıyla uyumlu mor neon temalı form yapısı.
  - **Özellikler:** 
    - Ad Soyad (en az 2 kelime olma şartı), E-posta, Şifre ve Şifre Tekrar form kontrolleri.
    - Başarılı kayıt sonrasında kullanıcının profil bilgilerini otomatik veritabanı tetikleyicisi (`handle_new_user`) üzerinden `profiles` tablosuna ekler ve kullanıcıyı `AnaEkran`'a yönlendirir.

### 5. Ana Ekran (Home Screen)
- **[lib/features/home/home_screen.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/features/home/home_screen.dart)**
  - Giriş yapan kullanıcının bilgilerini dinamik olarak çekecek hale getirildi.
  - `DatabaseService().streamUserProfile(uid)` akışı dinlenerek veriler (isim, avatar, rütbe, hacim) anlık olarak güncellenir.
  - **Öğeler:**
    - Kullanıcının adının baş harfini içeren gradyan halkalı profil resmi/avatarı.
    - "HOŞ GELDİN, [KULLANICI_ADI]" başlığı.
    - Oyunlaştırılmış rütbe sistemi tasarımı ve bir sonraki rütbeye ilerleme çubuğu.
    - Güvenli çıkış yapan ve giriş ekranına yönlendiren "Çıkış Yap" butonu.

---

## ⚡️ Servis Altyapısı (Auth & Database Services)

### 1. Kimlik Doğrulama Servisi
- **[lib/core/services/auth_service.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/core/services/auth_service.dart)**
  - Supabase Auth SDK'sı üzerine kurulan ve uygulamanın tüm kimlik doğrulama akışını yöneten sınıf.
  - `authStateChanges`: Kullanıcının oturum açma/kapatma durumunu gerçek zamanlı dinleyen Stream.
  - `signInWithEmail(email, password)`: E-posta ve şifre ile oturum açma.
  - `signUpWithEmail(email, password, displayName)`: Yeni üyelik oluşturup kullanıcının görünen adını `user_metadata` alanına kaydetme.
  - `signInWithGoogle()`: Google ile Giriş akışı (Web platformunda pop-up açar, Mobil platformda yerel ID Token kullanarak giriş yapar).
  - `signInWithApple()`: Apple ID ile Giriş yerel akışı.
  - `sendPasswordResetEmail(email)`: Şifre sıfırlama linki gönderme.
  - `signOut()`: Oturumları kapatma ve temizleme.
  - **İsim Çıkarma Mantığı:** Google/Apple ile girişte eğer kullanıcı adı metadata'da boş gelirse, otomatik olarak e-postanın başı (örn: `nurettinyvz42@gmail.com` ise `nurettinyvz42`) kullanıcı adı olarak atanır.

### 2. Veritabanı Servisi
- **[lib/core/services/database_service.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/core/services/database_service.dart)**
  - Supabase veritabanındaki `profiles`, `kilo_history`, `exercise_logs` ve `feedback` tablolarını yöneten servis.
  - **Hibrit Senkronizasyon (Local Change Notifier):** Supabase Realtime özelliğine ek olarak, yerel yazma işlemlerinde (`completeProfile`, `updateProfile`, `saveExerciseLog` vb.) akışları anında tetikleyen bir yayın mekanizması kuruldu. Bu sayede veritabanındaki tüm güncellemeler sayfayı değiştirmeye gerek kalmadan **anında ve senkron** olarak arayüze yansır.

---

## ⚙️ Platform Ayarları ve Hata Çözümleri

### Android Yapılandırması
1. **Google ile Giriş İzni:**
   - Google ile girişin çalışabilmesi için Google Web Client ID ve Server Client ID bilgileri yerel giriş akışına tanımlandı.
   - Firebase bağımlılıkları (`google-services` eklentileri) `android/build.gradle.kts` ve `android/app/build.gradle.kts` dosyalarından tamamen kaldırıldı.

### iOS Yapılandırması
1. **Google Giriş URL Şeması (Info.plist):**
   - Google ile giriş sonrası geri dönüşlerde iOS'un hata vermesini önlemek için [ios/Runner/Info.plist](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/ios/Runner/Info.plist) dosyasına URL Scheme olarak Google Client ID'si eklendi.
2. **Xcode Proje Dosyası Temizliği:**
   - `GoogleService-Info.plist` dosyası diskten tamamen silindi ve `ios/Runner.xcodeproj/project.pbxproj` dosyasındaki tüm dosya ve kaynak referansları temizlendi.
3. **Apple Giriş Simülatör Hata Çözümü:**
   - iOS Simülatöründe Apple ile Giriş yaparken alınan "Error 1000" hatasını çözmek için simülatörün **Settings -> Sign in** ekranından bir Apple ID ile giriş yapılmalıdır.

---

## 🗺️ Yol Haritası & Yapılacaklar (Roadmap & To-Do)

### ✅ Faz 1: Profil & Veritabanı Altyapısı — TAMAMLANDI
- [x] **Supabase Entegrasyonu:** PostgreSQL tabanlı veritabanı bağlandı.
- [x] **Kullanıcı Kaydı & Rütbe Başlangıcı:** Her yeni kullanıcı `Bronze 1` ile başlıyor.
- [x] **Profil Tamamlama Ekranı:** Kilo, boy, antrenman sıklığı ve haftalık kas programı seçimi.
- [x] **4 Sekmeli Bottom Navigation:** Ana Sayfa / Egzersizler / Sıralama / Profil.
- [x] **Lakaplı Bildirim Sistemi:** 100 dark mizahi lakapla haftalık antrenman bildirimleri.

### ✅ Faz 2: Profil Ayarları Ekranı — TAMAMLANDI
- [x] **Ayarlar Butonu:** Profil sekmesinin sağ üst köşesine ⚙️ ikonu eklendi.
- [x] **İsim Değiştirme:** Kullanıcı görünen adını güncelleyebilecek — Supabase Auth + Veritabanı senkronize çalışıyor.
- [x] **Kilo Güncelleme:** Mevcut kilo zamanla değiştirilebilecek; kilo geçmişi tarih bazlı `kilo_history` tablosunda saklanıp anlık grafiksel olarak çizdiriliyor.
- [x] **Boy Güncelleme:** Profildeki boy bilgisini düzenleme.
- [x] **Bildirim Kapatma/Açma:** Tüm antrenman bildirimlerini tek tuşla açıp kapatma.
- [x] **Antrenman Programı Güncelleme:** Haftalık antrenman günleri ve çalışılacak kas programını yeniden düzenleme imkânı sunuldu.

### ✅ Faz 3: Evrensel Hareket Kütüphanesi — TAMAMLANDI
- [x] **Kapsamlı Hareket Veritabanı:** Egzersizler sekmesinde tam kapsamlı evrensel kütüphane oluşturuldu.
- [x] **Akıllı Arama Çubuğu:** Kullanıcı hareket adı yazınca anlık filtreleme yapılıyor.
- [x] **Log Girişi:** Harekete tıklayınca set × tekrar × kilo girilecek modal/sheet açılıyor.
- [x] **Supabase'e Kayıt:** Veriler `exercise_logs` tablosuna kaydediliyor.

### ✅ Faz 4: Ana Sayfa Günlük Takip Sistemi — TAMAMLANDI
- [x] **Yatay Gün Şeridi:** Ana sayfada Pt–Pz günleri için kaydırılabilir takvim şeridi eklendi.
- [x] **Güne Tıklayınca Hareketler:** Seçilen günde kaydedilen tüm egzersizler set/kilo detaylarıyla listeleniyor.
- [x] **Günlük Antrenman Özeti:** O günün toplam set sayısı, toplam kaldırılan kilo ve tamamlanan egzersiz sayısı kartlarla gösteriliyor.

### ✅ Faz 5: Sezonluk Rütbeler & İlerleme Sistemi — TAMAMLANDI
- [x] **16 Basamaklı Kozmik Rütbeler:**
  * `Bronze 1-2-3` → `Silver 1-2-3` → `Gold 1-2-3` → `Diamond 1-2-3` → `Nova 1-2-3` → `Astra` (Zirve, tek)
- [x] **Hacim Odaklı Puanlama (Volume Metric):** 
  * Rütbe hesaplaması sezonluk toplam hacim (kilo × tekrar toplamı) üzerinden hesaplanır.
- [x] **45 Günlük Sezon Döngüsü (Season Reset):** 
  * 45 günde bir sezon şeklinde rütbe tırmanışı sıfırlanır. Geçen sezonu bitirdiği rütbe profiline `"GEÇEN SEZON rozeti"` olarak eklenir.
- [x] **Rütbe İlerleme Çubuğu:**
  * Bir sonraki rütbeye ulaşması için gereken kaldırış miktarını gösteren ilerleme çubuğu entegre edildi.

### 📹 Faz 6: Videolu Kanıt & Topluluk Sistemi
- [ ] **Videolu Kanıt Yükleme:** Kaldırış kaydederken video veya sosyal medya linki ekleme.
- [ ] **Topluluk Hakemliği:** "Nizami" / "Geçersiz" oylama — hile önleyici sistem.

### 🤝 Faz 7: Arena Rekabeti & Sosyal Paylaşım
- [ ] **Arena Düellosu:** Kullanıcılar kaldırış hacmi veya güç oranı üzerinden birbirine meydan okuyabilir.
- [x] **PR Hikaye Kartı Üretici:** Tek tıkla neon temalı Instagram/WhatsApp paylaşım görseli oluşturma.
