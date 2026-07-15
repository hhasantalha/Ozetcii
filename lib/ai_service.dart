// lib/ai_service.dart
import 'dart:io';
import 'dart:typed_data'; // Uint8List için
import 'package:google_generative_ai/google_generative_ai.dart';

// Projenizdeki API anahtarını içeren dosyayı import ettiğinizden emin olun
import 'secrets.dart'; 

class AIService {
  // Gemini API'yi başlat
  final model = GenerativeModel(
    model: 'gemini-2.5-flash', // Ses ve çok modlu işlemler için uygun bir model
    apiKey: GEMINI_API_KEY,
  );

  // 1. Ses İşleme: Transkripsiyon ve Özetleme
  Future<Map<String, String>> processAudio(
      File audioFile, 
      String style, 
      String length,
      String speakerName, 
      String focusKeywords) async {
    
    // Ses dosyasını bayt olarak okuyup DataPart oluşturuyoruz.
    final Uint8List bytes = await audioFile.readAsBytes();
    final audioPart = DataPart(
      'audio/mp4', // Kayıt formatımız (aacLc) için uygun mime type
      bytes,
    );

    // Kullanıcı odak anahtar kelime girdiyse prompt'a talimat ekliyoruz
    String focusInstruction = focusKeywords.isNotEmpty 
        ? "\nÖZELLİKLE ŞU KONULARA VEYA KELİMELERİN GEÇTİĞİ KISIMLARA ODAKLAN: $focusKeywords" 
        : "";

    // Prompt (İstek) Hazırlama - ÇOKLU KONUŞMACI VE DİYALOG ÖZELLİĞİ EKLENDİ
    final prompt = """
      Bu ses kaydını analiz et. Kayıtta şu kişiler konuşuyor olabilir: $speakerName.
      
      GÖREVLERİN:
      1. KONUŞMACI AYRIŞTIRMA (DIARIZATION): Ses tonu, hızı ve tını değişimlerini takip ederek farklı konuşmacıları birbirinden ayır.
      2. İSİM EŞLEŞTİRME: Eğer '$speakerName' listesinde birden fazla isim varsa, bu isimleri seslerle eşleştirmeye çalış. Emin olamadığın yerde 'Konuşmacı 1', 'Konuşmacı 2' olarak etiketle.
      3. DİYALOG FORMATI: Transkripsiyonu bir karşılıklı konuşma/senaryo akışı şeklinde hazırla. Her cümleden önce konuşan kişinin adını yaz (Örn: Ahmet: Merhaba, Mehmet: Selam).
      
      Özetleme ve Analiz:
      - Stil: $style (Özellikle 'Diyalog' stili seçildiyse, karşılıklı etkileşimleri ve ana fikir ayrılıklarını vurgula).
      - Uzunluk: $length $focusInstruction
      
      Çıktıyı sadece aşağıdaki formatta, başka hiçbir açıklama yapmadan ver:
      
      ---TRANSKRIPSIYON---
      [Buraya konuşmacı bazlı diyalog metni gelecek]
      ---OZET---
      [Buraya görüşmenin analizi ve özeti gelecek]
    """;

    // API İsteğini Gönderme
    final response = await model.generateContent([
      Content.text(prompt), 
      Content.multi([audioPart]), 
    ]);

    final fullText = response.text ?? "API'den yanıt alınamadı.";

    return {
      'transkripsiyon': _extractSection(fullText, "TRANSKRIPSIYON"),
      'ozet': _extractSection(fullText, "OZET"),
    };
  }
  
  // 2. Anahtar Kelime Çıkarma
  Future<Map<String, String>> extractKeywords(String transcriptionText) async {
    if (transcriptionText.length < 50) {
      return {'keywords': 'Daha uzun bir metin gerekti.'};
    }
    
    final prompt = """
      Aşağıdaki metni/diyaloğu analiz et ve görüşmenin ana konusunu en iyi yansıtan 5-7 adet anahtar kelimeyi/terimi çıkar. 
      Lütfen çıktıyı SADECE virgülle (,) ayrılmış tek bir metin satırı olarak ver, başka hiçbir açıklama yapma:
      
      Metin: "$transcriptionText"
    """;

    final response = await model.generateContent([
      Content.text(prompt), 
    ]);

    final keywords = response.text?.replaceAll('\n', '').trim() ?? "Anahtar kelime bulunamadı.";

    return {
      'keywords': keywords,
    };
  }


  // Yardımcı fonksiyon: Çıktıdan istenen bölümü çekmek için
  String _extractSection(String text, String sectionTag) {
    final startTag = '---$sectionTag---';
    final endTag = '---'; 
    
    // Büyük/küçük harf duyarsız arama
    final startIndex = text.toUpperCase().indexOf(startTag);
    if (startIndex == -1) return 'Bölüm bulunamadı.';

    final contentStart = startIndex + startTag.length;
    
    // Bir sonraki tag'i bul
    int endIndex = text.toUpperCase().indexOf(endTag, contentStart);

    // Eğer sonraki tag yoksa (metnin sonuysa)
    if (endIndex == -1) {
      endIndex = text.length;
    }
    
    // Metni temizle ve döndür
    return text.substring(contentStart, endIndex).trim();
  }
}