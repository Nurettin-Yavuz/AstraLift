
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../utils/app_logger.dart';

class AiService {
  static const String _prefsKey = 'gemini_api_key';

  // Save Gemini API Key to SharedPreferences
  Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, key.trim());
    AppLogger.success('AI', 'Gemini API anahtarı kaydedildi');
  }

  // Get Gemini API Key from SharedPreferences (never hardcode secrets in source)
  Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    final savedKey = prefs.getString(_prefsKey);
    if (savedKey != null && savedKey.trim().isNotEmpty) {
      return savedKey.trim();
    }
    return null;
  }

  // Clear API Key
  Future<void> clearApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }

  // Generate response from Gemini model or fallback to Mock responses if no key is saved
  Future<String> generateCoachResponse(String prompt) async {
    final apiKey = await getApiKey();

    // Valid Google AI Studio API Keys must start with 'AIzaSy'
    if (apiKey == null || apiKey.trim().isEmpty || !apiKey.startsWith('AIzaSy')) {
      AppLogger.info('AI', 'API anahtarı yok, mock yanıt kullanılıyor');
      return _getMockResponse(prompt);
    }

    try {
      AppLogger.action('AI', 'Gemini isteği gönderiliyor...');
      final model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
        systemInstruction: Content.system(
          'Sen AstraLift fitness uygulamasının yapay zeka spor koçusun. '
          'Görevin, kullanıcılara egzersiz seçimi, hedef kas bölgeleri (örneğin göğsün üst/orta/alt lifleri, '
          'arka kolun uzun/lateral/medial başı) ve doğru form konularında profesyonel, bilimsel ve motive edici yanıtlar vermektir. '
          'Yanıtlarını kısa, net, samimi ve Türkçe ver. Sağlık/medikal tavsiye verme, sadece spor ve egzersiz odaklı kal. '
          'Başka konulardaki soruları kibarca reddet ve fitness odaklı kalmasını rica et.'
        ),
      );

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      
      if (response.text != null && response.text!.isNotEmpty) {
        AppLogger.success('AI', 'Gemini yanıtı alındı (${response.text!.length} karakter)');
        return response.text!;
      } else {
        AppLogger.warn('AI', 'Gemini boş yanıt döndü, mock kullanılıyor');
        return _getMockResponse(prompt);
      }
    } catch (e, st) {
      AppLogger.error('AI', 'Gemini API hatası, mock yanıta geçiliyor', e, st);
      return _getMockResponse(prompt);
    }
  }

  // Helper method for Mock responses
  String _getMockResponse(String prompt) {
    final cleanPrompt = prompt.toLowerCase().trim();

    if (cleanPrompt == 'sa' || cleanPrompt == 'as' || cleanPrompt.contains('selam') || cleanPrompt.contains('merhaba') || cleanPrompt.contains('hey')) {
      return ' **ASTRAAI SPOR KOÇU**\n\n'
          'Selam! Ben AstraAI Spor Koçu. Bugün antrenmanda sınırları zorlamaya hazır mıyız? Hangi kas grubunu çalışacağımızı konuşalım veya bana form tüyoları sor!';
    }

    if (cleanPrompt.contains('nasılsın') || cleanPrompt.contains('nasıl gidiyor')) {
      return ' **ASTRAAI SPOR KOÇU**\n\n'
          'Harikayım! Spor salonu enerjisiyle doluyum ve yeni antrenman planları hazırlamak için sabırsızlanıyorum. Sen nasılsın, bugün antrenmanını yaptın mı?';
    }

    if (cleanPrompt.contains('kimsin') || cleanPrompt.contains('adın ne') || cleanPrompt.contains('ne işe yararsın')) {
      return ' **ASTRAAI SPOR KOÇU**\n\n'
          'Ben senin kişisel yapay zeka spor ve fitness koçunum. Egzersiz formları, kas lifleri ve antrenman teknikleri hakkında sana rehberlik etmek için buradayım. Per aspera ad astra!';
    }

    if (cleanPrompt.contains('teşekkür') || cleanPrompt.contains('sağol') || cleanPrompt.contains('eyvallah') || cleanPrompt.contains('teşekkürler')) {
      return ' **ASTRAAI SPOR KOÇU**\n\n'
          'Rica ederim! Her zaman buradayım. Şimdi antrenmana odaklanalım ve o hedefleri tek tek gerçekleştirelim!';
    }

    if (cleanPrompt.contains('arka kol') || cleanPrompt.contains('triceps')) {
      return ' **ARKA KOL (TRICEPS) REHBERİ**\n\n'
          'Arka kol kası 3 başlarlıdır:\n'
          '1. **Uzun Baş (Long Head):** Kolunu başının üzerine kaldırdığın egzersizlerde maksimum düzeyde çalışır.\n'
          '   * *Önerilen Hareketler:* Skull Crusher, Overhead Dumbbell Extension, Overhead Cable Extension.\n'
          '2. **Yanal Baş (Lateral Head):** Arka kolun dış kısmındaki "at nalı" görüntüsünü veren bölgedir.\n'
          '   * *Önerilen Hareketler:* Rope Pushdown, Bar Pushdown, Dips.\n'
          '3. **İçsel Baş (Medial Head):** Dengeyi ve itiş gücünü sağlar.\n'
          '   * *Önerilen Hareketler:* Close Grip Bench Press, Diamond Push-up.\n\n'
          'Gelişim için haftada en az bir baş üstü esnetmeli hareket (Skull Crusher) ve bir aşağı itiş hareketi (Pushdown) yapmalısın!';
    }

    if (cleanPrompt.contains('göğüs') || cleanPrompt.contains('chest')) {
      return ' **GÖĞÜS (PECTORALIS) HEDEFLERİ**\n\n'
          'Göğüs kasını tam anlamıyla doldurmak için açıları değiştirmelisin:\n'
          '1. **Üst Göğüs (Klavikular):** Lifler yukarıya doğru uzanır. Yukarı eğimli açılar gerekir.\n'
          '   * *Önerilen Hareketler:* Incline Dumbbell Press, Incline Bench Press, Low-to-High Cable Fly.\n'
          '2. **Orta Göğüs (Sternal):** Yatay itişlerle gelişir.\n'
          '   * *Önerilen Hareketler:* Flat Bench Press, Flat Dumbbell Press, Chest Press Machine.\n'
          '3. **Alt Göğüs (Kostal):** Aşağı eğimli itişler veya kolların aşağıya kapandığı hareketler.\n'
          '   * *Önerilen Hareketler:* Decline Press, Dips, High-to-Low Cable Crossover.\n\n'
          'İpucu: Sadece itiş değil, göğüs liflerini sonuna kadar esnetmek için haftada en az bir "Fly" (açış) hareketi ekle!';
    }

    if (cleanPrompt.contains('omuz') || cleanPrompt.contains('shoulder') || cleanPrompt.contains('deltoid')) {
      return ' **OMUZ (DELTOID) ANALİZİ**\n\n'
          'Geniş ve 3D omuzlar için her üç omuz başını da dengeli çalıştırmalısın:\n'
          '1. **Ön Omuz (Anterior):** İtiş hareketlerinde çok aktiftir.\n'
          '   * *Önerilen Hareketler:* Overhead Press (Military Press), Front Raise.\n'
          '2. **Yan Omuz (Lateral):** Geniş görünüm (V-taper) için en önemli bölgedir.\n'
          '   * *Önerilen Hareketler:* Lateral Raise, Cable Lateral Raise, Upright Row.\n'
          '3. **Arka Omuz (Posterior):** Duruş ve omuz sağlığı için kritiktir, genelde ihmal edilir.\n'
          '   * *Önerilen Hareketler:* Face Pull, Reverse Pec Deck Fly, Bent-Over Lateral Raise.\n\n'
          'Öneri: Yan omuzlar için set aralarında dinlenmeyi kısa tutup yüksek tekrarlara (12-15) odaklanabilirsin!';
    }

    if (cleanPrompt.contains('biceps') || cleanPrompt.contains('pazu') || cleanPrompt.contains('ön kol')) {
      return ' **PAZU (BICEPS BRACHII) REHBERİ**\n\n'
          'Pazunun tepe noktasını (peak) ve genişliğini hedeflemek için dirsek pozisyonu önemlidir:\n'
          '1. **Uzun Baş (Peak - Dış Bölge):** Dirsekler gövdenin arkasındayken daha çok gerilir.\n'
          '   * *Önerilen Hareketler:* Incline Dumbbell Curl, Drag Curl, Hammer Curl.\n'
          '2. **Kısa Baş (Genişlik - İç Bölge):** Dirsekler gövdenin önündeyken daha çok çalışır.\n'
          '   * *Önerilen Hareketler:* Preacher Curl, Spider Curl, Concentration Curl.\n'
          '3. **Brachialis (Pazunun altındaki derin kas):** Pazuyu yukarı iterek daha büyük gösterir.\n'
          '   * *Önerilen Hareketler:* Hammer Curl, Reverse Grip Barbell Curl.\n\n'
          'Tavsiye: Hareketleri yaparken bileklerini yukarıda dışa doğru çevirmek (supinasyon) kısa başı daha fazla aktive eder!';
    }

    if (cleanPrompt.contains('bacak') || cleanPrompt.contains('squat') || cleanPrompt.contains('leg')) {
      return ' **BACAK (LOWER BODY) YAPISI**\n\n'
          'Bacak gününü asla atlama! İşte hedef bölgeler ve hareketleri:\n'
          '1. **Quadriceps (Ön Bacak):** Diz ekstansiyonu gerektirir.\n'
          '   * *Önerilen:* Back Squat, Leg Press, Hack Squat, Leg Extension.\n'
          '2. **Hamstrings (Arka Bacak):** Kalça ekstansiyonu ve diz fleksiyonu.\n'
          '   * *Önerilen:* Romanian Deadlift, Lying Leg Curl, Glute Ham Raise.\n'
          '3. **Glutes (Kalça Kasları):** Ağır kalça itişleri.\n'
          '   * *Önerilen:* Hip Thrust, Bulgarian Split Squat, Sumo Deadlift.\n'
          '4. **Calves (Kalf):** Parmak ucu yükselmeler.\n'
          '   * *Önerilen:* Standing Calf Raise, Seated Calf Raise.\n\n'
          'İpucu: Squat yaparken parmak uçlarının hafif dışarı bakması diz sağlığın için yararlıdır!';
    }

    return ' **ASTRAAI SPOR KOÇU**\n\n'
        'Harika bir soru! Spor koçun olarak hedeflerine giden yolda sana rehberlik etmek için buradayım. Antrenmanlarında maksimum verim almak için şu temel prensiplere odaklanabilirsin:\n\n'
        '1. **Tükenişe Yakınlık (RPE):** Setlerinde hedeflediğin tekrar sayısına ulaştığında, formunu bozmadan 1-2 tekrar daha yapabilecek enerjinin kalması (RIR 1-2) kas gelişimi için idealdir.\n'
        '2. **Aşamalı Yükleme (Progressive Overload):** Her antrenmanda ağırlığı, tekrar sayısını veya set sayısını kademeli olarak artırmaya çalış.\n'
        '3. **Beslenme ve Dinlen:** Kaslar antrenmanda değil, dinlenirken ve doğru beslenmeyle büyür. Günde kilo başına 1.6-2 gram protein aldığından ve en az 7-8 saat uyuduğundan emin ol.\n\n'
        'Daha spesifik bir kas grubu (örneğin arka kol uzun başı, üst göğüs lifleri, geniş omuzlar, ön bacak vb.) hakkında bilgi almak istersen sorunu bana yöneltebilirsin!';
  }
}
