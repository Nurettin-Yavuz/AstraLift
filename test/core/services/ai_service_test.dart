import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:astralift/core/services/ai_service.dart';

void main() {
  // Setup mock SharedPreferences
  SharedPreferences.setMockInitialValues({});

  group('AiService', () {
    late AiService aiService;

    setUp(() {
      aiService = AiService();
    });

    test('getApiKey returns null when no key is saved', () async {
      final key = await aiService.getApiKey();
      expect(key, isNull);
    });

    test('saveApiKey saves and getApiKey retrieves key', () async {
      await aiService.saveApiKey('test-api-key-123');
      final key = await aiService.getApiKey();
      expect(key, 'test-api-key-123');

      // cleanup
      await aiService.clearApiKey();
    });

    test('clearApiKey removes custom key and returns null', () async {
      await aiService.saveApiKey('temp-key');
      await aiService.clearApiKey();
      final key = await aiService.getApiKey();
      expect(key, isNull);
    });

    test('generateCoachResponse returns mock responses based on keywords', () async {
      // Clear key to ensure mock mode is active
      await aiService.clearApiKey();

      // Test greetings
      final greetingResponse = await aiService.generateCoachResponse('selam koç');
      expect(greetingResponse, contains('Selam! Ben AstraAI Spor Koçu'));

      // Test nasılsın
      final nasilsinResponse = await aiService.generateCoachResponse('nasılsın nasıl gidiyor');
      expect(nasilsinResponse, contains('yeni antrenman planları hazırlamak için sabırsızlanıyorum'));

      // Test kimsin
      final kimsinResponse = await aiService.generateCoachResponse('kimsin sen');
      expect(kimsinResponse, contains('senin kişisel yapay zeka spor ve fitness koçunum'));

      // Test thanks
      final thanksResponse = await aiService.generateCoachResponse('teşekkürler eyvallah');
      expect(thanksResponse, contains('Rica ederim! Her zaman buradayım'));

      // Test triceps mock response
      final tricepsResponse = await aiService.generateCoachResponse('Arka kol çalışmak istiyorum');
      expect(tricepsResponse, contains('ARKA KOL'));
      expect(tricepsResponse, contains('Uzun Baş'));

      // Test chest mock response
      final chestResponse = await aiService.generateCoachResponse('Göğüs hareketleri nelerdir?');
      expect(chestResponse, contains('GÖĞÜS'));
      expect(chestResponse, contains('Üst Göğüs'));

      // Test shoulders mock response
      final shoulderResponse = await aiService.generateCoachResponse('Omuz antrenmanı');
      expect(shoulderResponse, contains('OMUZ'));

      // Test biceps mock response
      final bicepsResponse = await aiService.generateCoachResponse('pazu');
      expect(bicepsResponse, contains('PAZU'));

      // Test leg mock response
      final legResponse = await aiService.generateCoachResponse('Bacak antrenmanı tüyoları');
      expect(legResponse, contains('BACAK'));

      // Test default mock response
      final defaultResponse = await aiService.generateCoachResponse('Merak ettiğim bir şey var');
      expect(defaultResponse, contains('ASTRAAI SPOR KOÇU'));
    });
  });
}
