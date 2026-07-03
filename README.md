# AstraLift - Supabase Entegrasyon Kilavuzu

Bu kilavuz, AstraLift Flutter uygulamasina entegre edilen Supabase altyapisinin (Kimlik Dogrulama, PostgreSQL Veritabani, Gercek Zamanli Akislar) detaylarini, yapilan kod degisikliklerini ve platform ayarlarini icermektedir.

---

## Genel Ozet ve Proje Bilgileri
- **Veritabani ve Kimlik Dogrulama:** Supabase (PostgreSQL)
- **Giris Yontemleri:** E-posta/Sifre, Google ile Giris, Apple ile Giris.
- **Proje Kod Analizi Durumu:** `No issues found!` (Tamamen temiz, sifir hata).
- **Veritabani Yapisi:**
  - `profiles`: Kullanici profilleri, rutbeler, haftalik hacim ve pr kayitlari.
  - `kilo_history`: Kullanicilarin kilo degisim gecmisi.
  - `exercise_logs`: Gunluk girilen egzersiz setleri ve kilo/tekrar verileri.
  - `feedback`: Dilek & sikayet bildirim kutusu.

---

## Sayfa Sayfa Yapilan Degisiklikler

### 1. Giris Noktasi & Ilklendirme
- **[lib/main.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/main.dart)**
  - Uygulama baslatilirken `WidgetsFlutterBinding.ensureInitialized()` cagrisinin hemen ardina `Supabase.initialize()` eklenerek Supabase istemcisi ilklendirildi.

### 2. Acilis Ekrani (Splash Screen)
- **[lib/features/splash/splash_screen.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/features/splash/splash_screen.dart)**
  - SharedPreferences uzerinden onboarding durum kontrolu bittikten sonraki yonlendirme mantigi guncellendi.
  - **Akis:** Onboarding tamamlanmamissa -> `OnboardingEkrani`'na yonlendirilir. Onboarding tamamlanmissa, `Supabase.instance.client.auth.currentSession` kontrol edilir. Kullanici oturum acmissa dogrudan `AnaEkran`'a, acmamissa `GirisEkrani`'na yonlendirilir.

### 3. Giris Ekrani (Login Screen)
- **[lib/features/auth/giris_ekrani.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/features/auth/giris_ekrani.dart)**
  - **Tasarim:** Siyah arka plan uzerine neon mavi ve mor dairsel gradyan haleleri eklenerek estetik bir premium tema olusturuldu.
  - **Ozellikler:**
    - E-posta ve sifre giris form dogrulama (Validation).
    - Sifre goster/gizle butonu.
    - Sifre sifirlama (Sifremi Unuttum) e-posta gonderimi.
    - Google ile Giris ve Apple ile Giris butonlari.
    - **Apple Butonu Kurali:** Apple ile giris yerel olarak sadece iOS cihazlarinda calistigi icin, bu buton sadece iOS platformunda gorunur yapildi.

### 4. Kayit Ekrani (Sign Up Screen)
- **[lib/features/auth/kayit_ekrani.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/features/auth/kayit_ekrani.dart)**
  - **Tasarim:** Giris ekraniyla uyumlu mor neon temali form yapisi.
  - **Ozellikler:**
    - Ad Soyad (en az 2 kelime olma sarti), E-posta, Sifre ve Sifre Tekrar form kontrolleri.
    - Basarili kayit sonrasinda kullanicinin profil bilgilerini otomatik veritabani tetikleyicisi (`handle_new_user`) uzerinden `profiles` tablosuna ekler ve kullaniciyi `AnaEkran`'a yonlendirir.

### 5. Ana Ekran (Home Screen)
- **[lib/features/home/home_screen.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/features/home/home_screen.dart)**
  - Giris yapan kullanicinin bilgilerini dinamik olarak cekecek hale getirildi.
  - `DatabaseService().streamUserProfile(uid)` akisi dinlenerek veriler (isim, avatar, rutbe, hacim) anlik olarak guncellenir.
  - **Ogeler:**
    - Kullanicinin adinin bas harfini iceren gradyan halkali profil resmi/avatari.
    - "HOS GELDIN, [KULLANICI_ADI]" basligi.
    - Oyunlastirilmis rutbe sistemi tasarimi ve bir sonraki rutbeye ilerleme cubugu.
    - Guvenli cikis yapan ve giris ekranina yonlendiren "Cikis Yap" butonu.

---

## Servis Altyapisi (Auth & Database Services)

### 1. Kimlik Dogrulama Servisi
- **[lib/core/services/auth_service.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/core/services/auth_service.dart)**
  - Supabase Auth SDK'si uzerine kurulan ve uygulamanin tum kimlik dogrulama akisini yoneten sinif.
  - `authStateChanges`: Kullanicinin oturum acma/kapatma durumunu gercek zamanli dinleyen Stream.
  - `signInWithEmail(email, password)`: E-posta ve sifre ile oturum acma.
  - `signUpWithEmail(email, password, displayName)`: Yeni uyelik olusturup kullanicinin gorunen adini `user_metadata` alanina kaydetme.
  - `signInWithGoogle()`: Google ile Giris akisi (Web platformunda pop-up acar, Mobil platformda yerel ID Token kullanarak giris yapar).
  - `signInWithApple()`: Apple ID ile Giris yerel akisi.
  - `sendPasswordResetEmail(email)`: Sifre sifirlama linki gonderme.
  - `signOut()`: Oturumlari kapatma ve temizleme.
  - **Isim Cikarma Mantigi:** Google/Apple ile giriste eger kullanici adi metadata'da bos gelirse, otomatik olarak e-postanin basi (orn: `nurettinyvz42@gmail.com` ise `nurettinyvz42`) kullanici adi olarak atanir.

### 2. Veritabani Servisi
- **[lib/core/services/database_service.dart](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/lib/core/services/database_service.dart)**
  - Supabase veritabanindaki `profiles`, `kilo_history`, `exercise_logs` ve `feedback` tablolarini yoneten servis.
  - **Hibrit Senkronizasyon (Local Change Notifier):** Supabase Realtime ozelligine ek olarak, yerel yazma islemlerinde (`completeProfile`, `updateProfile`, `saveExerciseLog` vb.) akislari aninda tetikleyen bir yayin mekanizmasi kuruldu. Bu sayede veritabanindaki tum guncellemeler sayfayi degistirmeye gerek kalmadan **aninda ve senkron** olarak arayuze yansir.

---

## Platform Ayarlari ve Hata Cozumleri

### Android Yapilandirmasi
1. **Google ile Giris Izni:**
   - Google ile girisinin calisabilmesi icin Google Web Client ID ve Server Client ID bilgileri yerel giris akisina tanimlandi.
   - Firebase bagimliliklar (`google-services` eklentileri) `android/build.gradle.kts` ve `android/app/build.gradle.kts` dosyalarindan tamamen kaldirildi.

### iOS Yapilandirmasi
1. **Google Giris URL Semasi (Info.plist):**
   - Google ile giris sonrasi geri donuslerde iOS'un hata vermesini onlemek icin [ios/Runner/Info.plist](file:///Users/nurettinyavuz/Flutter_Project/AstraLift/ios/Runner/Info.plist) dosyasina URL Scheme olarak Google Client ID'si eklendi.
2. **Xcode Proje Dosyasi Temizligi:**
   - `GoogleService-Info.plist` dosyasi diskten tamamen silindi ve `ios/Runner.xcodeproj/project.pbxproj` dosyasindaki tum dosya ve kaynak referanslari temizlendi.
3. **Apple Giris Simulatoru Hata Cozumu:**
   - iOS Simulatoru'nde Apple ile Giris yaparken alinan "Error 1000" hatasini cozmek icin simulatorun **Settings -> Sign in** ekranindan bir Apple ID ile giris yapilmalidir.

---

## Yol Haritasi & Yapilacaklar (Roadmap & To-Do)

### Faz 1: Profil & Veritabani Altyapisi — TAMAMLANDI
- [x] **Supabase Entegrasyonu:** PostgreSQL tabanli veritabani baglandi.
- [x] **Kullanici Kaydi & Rutbe Baslangici:** Her yeni kullanici `Bronze 1` ile basliyor.
- [x] **Profil Tamamlama Ekrani:** Kilo, boy, antrenman sikligi ve haftalik kas programi secimi.
- [x] **4 Sekmeli Bottom Navigation:** Ana Sayfa / Egzersizler / Siralama / Profil.
- [x] **Lakabli Bildirim Sistemi:** 100 dark mizahi lakapla haftalik antrenman bildirimleri.

### Faz 2: Profil Ayarlari Ekrani — TAMAMLANDI
- [x] **Ayarlar Butonu:** Profil sekmesinin sag ust kosesine ayarlar ikonu eklendi.
- [x] **Isim Degistirme:** Kullanici gorunen adini guncelleyebilecek — Supabase Auth + Veritabani senkronize calisiyor.
- [x] **Kilo Guncelleme:** Mevcut kilo zamanla degistirilebilecek; kilo gecmisi tarih bazli `kilo_history` tablosunda saklanip anlik grafiksel olarak cizdiriliyor.
- [x] **Boy Guncelleme:** Profildeki boy bilgisini duzenleme.
- [x] **Bildirim Kapatma/Acma:** Tum antrenman bildirimlerini tek tusla acip kapatma.
- [x] **Antrenman Programi Guncelleme:** Haftalik antrenman gunleri ve calisacak kas programini yeniden duzenleme imkani sunuldu.

### Faz 3: Evrensel Hareket Kutuphanesi — TAMAMLANDI
- [x] **Kapsamli Hareket Veritabani:** Egzersizler sekmesinde tam kapsamli evrensel kutuphane olusturuldu.
- [x] **Akilli Arama Cubugu:** Kullanici hareket adi yazinca anlik filtreleme yapiliyor.
- [x] **Log Girisi:** Harekete tiklainca set x tekrar x kilo girilecek modal/sheet aciliyor.
- [x] **Supabase'e Kayit:** Veriler `exercise_logs` tablosuna kaydediliyor.

### Faz 4: Ana Sayfa Gunluk Takip Sistemi — TAMAMLANDI
- [x] **Yatay Gun Seridi:** Ana sayfada Pt-Pz gunleri icin kaydirabilir takvim seridi eklendi.
- [x] **Gune Tiklainca Hareketler:** Secilen gunde kaydedilen tum egzersizler set/kilo detaylariyla listeleniyor.
- [x] **Gunluk Antrenman Ozeti:** O gunun toplam set sayisi, toplam kaldirilan kilo ve tamamlanan egzersiz sayisi kartlarla gosteriliyor.

### Faz 5: Sezonluk Rutbeler & Ilerleme Sistemi — TAMAMLANDI
- [x] **16 Basamakli Kozmik Rutbeler:**
  * `Bronze 1-2-3` -> `Silver 1-2-3` -> `Gold 1-2-3` -> `Diamond 1-2-3` -> `Nova 1-2-3` -> `Astra` (Zirve, tek)
- [x] **Hacim Odakli Puanlama (Volume Metric):**
  * Rutbe hesaplamasi sezonluk toplam hacim (kilo x tekrar toplami) uzerinden hesaplanir.
- [x] **45 Gunluk Sezon Dongusu (Season Reset):**
  * 45 gunde bir sezon seklinde rutbe tirmanisi sifirlanir. Gecen sezonu bitirdigi rutbe profiline "GECEN SEZON rozeti" olarak eklenir.
- [x] **Rutbe Ilerleme Cubugu:**
  * Bir sonraki rutbeye ulasmasi icin gereken kaldiriis miktarini gosteren ilerleme cubugu entegre edildi.

### Faz 6: Videolu Kanit & Topluluk Sistemi
- [ ] **Videolu Kanit Yukleme:** Kaldiriis kaydederken video veya sosyal medya linki ekleme.
- [ ] **Topluluk Hakemligii:** "Nizami" / "Gecersiz" oylama — hile onleyici sistem.

### Faz 7: Arena Rekabeti & Sosyal Paylasim
- [ ] **Arena Duellosu:** Kullanicilar kaldiriis hacmi veya guc orani uzerinden birbirine meydan okuyabilir.
- [x] **PR Hikaye Karti Ureticisi:** Tek tikla neon temali Instagram/WhatsApp paylasim gorseli olusturma.
