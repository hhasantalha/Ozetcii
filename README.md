# 🎙️ Özetçi AI (Live Summary App)

Özetçi AI; konuşmaları canlı olarak kaydeden, yapay zeka (AI) desteğiyle diyalogları metne dönüştüren (transkripsiyon), analiz edip özet çıkaran ve anahtar kelimeleri tespit eden modern bir Flutter mobil uygulamasıdır. 

Uygulama ayrıca elde edilen özet ve analiz sonuçlarını tek bir tıkla **WhatsApp** üzerinden mesaj olarak gönderebilir veya **E-posta** ile hızlıca paylaşabilir.

---

## ✨ Özellikler

- 🔴 **Canlı Ses Kaydı:** Mikrofon izinlerini yöneterek yüksek kaliteli ses kaydı gerçekleştirir.
- 🧠 **AI Entegrasyonu:** Kaydedilen ses dosyasını analiz ederek diyalog, özet ve anahtar kelime analizi üretir.
- ⚙️ **Özet Özelleştirme:** Özet stilini (Diyalog, Liste, Paragraf) ve uzunluğunu (kısa, orta, uzun) ayarlayabilme.
- 👥 **Dinamik Konuşmacı Yönetimi:** Görüşmedeki konuşmacıları dinamik olarak ekleyip adlandırma.
- 🎯 **Odak Noktaları:** AI analizinin özellikle odaklanmasını istediğiniz anahtar kelimeleri belirleme.
- 💾 **Yerel Veritabanı (SQLite):** Geçmiş görüşmeleri, özetleri, alıcı bilgilerini ve tarihleri cihazda güvenle saklama.
- 🚀 **Hızlı Gönderim:** Tek tıkla girilen numaraya WhatsApp'tan veya girilen adrese E-posta ile özet fırlatma.

---

## 🛠️ Kurulum ve Çalıştırma

Projeyi yerel bilgisayarınızda çalıştırmak için aşağıdaki adımları takip edin:

### 1. Projeyi Klonlayın
git clone [https://github.com/hhasantalha/ozetcii.git](https://github.com/hhasantalha/ozetcii.git)
cd PROJE_ADINIZ
### 2. Bağımlılıkları Yükleyin
flutter pub get
### 3. API Anahtarını Yapılandırın
Projenin güvenliği için API anahtarı kaynak kodda boş bırakılmıştır. Uygulamayı çalıştırmadan önce:

lib/secrets.dart dosyasını açın.

İlgili API key değişkenine kendi yapay zeka servis sağlayıcınızdan (örneğin Gemini API) aldığınız anahtarı yapıştırın:

static const String apiKey = "SİZİN_API_ANAHTARINIZ";

### 4. Uygulamayı Başlatın

flutter run


📦 Kullanılan Başlıca Paketler
record - Ses kaydı için.

permission_handler - Mikrofon izinleri yönetimi için.

path_provider - Geçici dosya dizin erişimi için.

share_plus - Genel paylaşım menüsü için.

url_launcher - WhatsApp ve E-posta yönlendirmeleri için.

sqflite - Yerel veri tabanı (SQLite) entegrasyonu için.