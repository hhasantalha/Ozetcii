import 'package:flutter/material.dart';
import 'dart:io';
import 'package:record/record.dart'; 
import 'package:permission_handler/permission_handler.dart'; 
import 'package:path_provider/path_provider.dart'; 
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart'; // WhatsApp ve Mail için kritik

// Kendi dosyalarımız
import 'ai_service.dart'; 
import 'db_helper.dart'; 
import 'history_screen.dart'; 

void main() {
  runApp(const LiveSummaryApp());
}

class LiveSummaryApp extends StatelessWidget {
  const LiveSummaryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, 
      title: 'Özetçi AI',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const SummaryScreen(),
    );
  }
}

class SummaryScreen extends StatefulWidget {
  const SummaryScreen({super.key});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  final AudioRecorder _audioRecorder = AudioRecorder();
  final AIService _aiService = AIService(); 
  
  // Kontrolcüler
  final TextEditingController _titleController = TextEditingController(text: "Yeni Görüşme");
  final TextEditingController _focusKeywordsController = TextEditingController();
  
  // Hızlı Gönderim Kontrolcüleri
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  // Dinamik Konuşmacı Listesi
  List<TextEditingController> _speakerControllers = [
    TextEditingController(text: "") 
  ];

  bool _isRecording = false;
  String _statusMessage = 'Kayda hazır';
  String _transcriptionText = 'Diyaloglar burada görünecek...';
  String _summaryText = 'Özet burada görünecek...';
  String _suggestedKeywords = 'Anahtar kelimeler burada görünecek...';

  String _selectedLength = 'orta'; 
  String _selectedStyle = 'Diyalog'; 

  @override
  void initState() {
    super.initState();
    _checkPermission(); 
  }

  // Dinamik Konuşmacı Yönetimi
  void _addSpeaker() {
    setState(() {
      _speakerControllers.add(TextEditingController(text: ""));
    });
  }

  void _removeSpeaker(int index) {
    if (_speakerControllers.length > 1) {
      setState(() {
        _speakerControllers[index].dispose();
        _speakerControllers.removeAt(index);
      });
    }
  }

  String _getFormattedSpeakers() {
    return _speakerControllers
        .map((c) => c.text.isEmpty ? "Konuşmacı ${_speakerControllers.indexOf(c) + 1}" : c.text)
        .join(", ");
  }

  Future<void> _checkPermission() async {
    var status = await Permission.microphone.status;
    if (!status.isGranted) await Permission.microphone.request();
  }

  void _shareResults() {
    final String shareText = "🎙️ ${_titleController.text}\n\nKonuşmacılar: ${_getFormattedSpeakers()}\n\nÖzet: $_summaryText";
    Share.share(shareText);
  }

  // Hızlı Gönderim Metodu (WhatsApp ve Mail)
  Future<void> _quickSend(bool isWhatsapp) async {
    final String message = "🎙️ ${_titleController.text}\n\nÖzet: $_summaryText";
    
    if (isWhatsapp) {
      String phone = _phoneController.text.replaceAll(' ', '');
      if (phone.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lütfen WhatsApp numarası girin!")));
        return;
      }
      // WhatsApp linki (Ülke kodu ile: 90...)
      var url = "whatsapp://send?phone=$phone&text=${Uri.encodeComponent(message)}";
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("WhatsApp başlatılamadı!")));
      }
    } else {
      String email = _emailController.text;
      if (email.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lütfen E-posta adresi girin!")));
        return;
      }
      final Uri emailUri = Uri(
        scheme: 'mailto', 
        path: email,
        query: 'subject=${Uri.encodeComponent(_titleController.text)}&body=${Uri.encodeComponent(message)}',
      );
      if (await canLaunchUrl(emailUri)) {
        await launchUrl(emailUri);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("E-posta uygulaması bulunamadı!")));
      }
    }
  }

  // --- KAYIT VE AI İŞLEMLERİ ---
  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final directory = await getTemporaryDirectory();
        final path = '${directory.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _audioRecorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
        setState(() {
          _isRecording = true;
          _statusMessage = '🔴 Sesiniz kaydediliyor...';
          _transcriptionText = 'Analiz kayıt bitince yapılacak...';
          _summaryText = 'Özet bekleniyor...';
          _suggestedKeywords = 'Anahtar kelimeler bekleniyor...';
        });
      }
    } catch (e) { setState(() => _statusMessage = 'Hata: $e'); }
  }

  Future<void> _stopRecording() async {
    final path = await _audioRecorder.stop();
    setState(() {
      _isRecording = false;
      _statusMessage = '📡 AI Analiz Ediyor... Lütfen bekleyin...';
    });
    if (path != null) _processAudioForSummary(File(path)); 
  }
  
  Future<void> _processAudioForSummary(File audioFile) async {
    try {
      final results = await _aiService.processAudio(
        audioFile, 
        _selectedStyle, 
        _selectedLength,
        _getFormattedSpeakers(),
        _focusKeywordsController.text,
      );
      
      final keywordResults = await _aiService.extractKeywords(results['transkripsiyon'] ?? '');

      setState(() {
        _transcriptionText = results['transkripsiyon'] ?? '';
        _summaryText = results['ozet'] ?? '';
        _suggestedKeywords = keywordResults['keywords'] ?? '';
        _statusMessage = '✅ İşlem bitti ve kaydedildi.';
      });

      // VERİ TABANINA KAYDETME
      await DBHelper().insertSummary({
        'title': _titleController.text.isEmpty ? "Başlıksız Kayıt" : _titleController.text,
        'speakers': _getFormattedSpeakers(),
        'transcription': _transcriptionText,
        'summary': _summaryText,
        'keywords': _suggestedKeywords,
        'date': DateTime.now().toString(),
        'phone': _phoneController.text,
        'email': _emailController.text,
      });

      if (await audioFile.exists()) await audioFile.delete();
    } catch (e) { setState(() => _statusMessage = 'Hata: $e'); }
  }

  // --- UI TASARIMI ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Özetçi AI', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        centerTitle: true,
        actions: [
          if (_summaryText.length > 20 && _summaryText != 'Özet burada görünecek...')
            IconButton(icon: const Icon(Icons.share_rounded), onPressed: _shareResults),
        ],
      ),
      drawer: _buildDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            _buildMainInputCard(), 
            const SizedBox(height: 15),
            _buildSettingsCard(), 
            const SizedBox(height: 25),
            _buildRecordSection(), 
            const SizedBox(height: 25),
            
            // Hızlı Gönderim Butonları (Özet çıktığında görünür)
            if (_summaryText.isNotEmpty && _summaryText != 'Özet burada görünecek...') ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 5),
                      child: ElevatedButton.icon(
                        onPressed: () => _quickSend(true), 
                        icon: const Icon(Icons.chat, color: Colors.white), 
                        label: const Text("WhatsApp"),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 5),
                      child: ElevatedButton.icon(
                        onPressed: () => _quickSend(false), 
                        icon: const Icon(Icons.email, color: Colors.white), 
                        label: const Text("E-posta"),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
            ],

            _buildKeywordArea(),
            const Divider(),
            _buildModernResultArea('TRANSKRİPSİYON / DİYALOG', _transcriptionText, Colors.blueGrey),
            const SizedBox(height: 15),
            _buildModernResultArea('ÖZET / ANALİZ', _summaryText, Colors.purple),
            if (_summaryText.length > 20 && _summaryText != 'Özet burada görünecek...') 
              _buildShareButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Colors.deepPurple),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.auto_awesome, color: Colors.white, size: 40),
                SizedBox(height: 10),
                Text('Özetçi AI', style: TextStyle(color: Colors.white, fontSize: 20)),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.mic),
            title: const Text('Yeni Kayıt'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('Geçmiş Konuşmalar'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoryScreen()));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMainInputCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Kayıt Başlığı',
                prefixIcon: Icon(Icons.title, size: 20),
                border: InputBorder.none,
              ),
            ),
            const Divider(),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'WhatsApp No (Örn: 905...)',
                prefixIcon: Icon(Icons.phone_android, size: 20),
                border: InputBorder.none,
              ),
            ),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Alıcı E-posta',
                prefixIcon: Icon(Icons.email, size: 20),
                border: InputBorder.none,
              ),
            ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("  Konuşmacılar", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.add_circle_outline, color: Colors.deepPurple), onPressed: _addSpeaker),
              ],
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _speakerControllers.length,
              itemBuilder: (context, index) {
                return TextField(
                  controller: _speakerControllers[index],
                  decoration: InputDecoration(
                    hintText: 'Konuşmacı ${index + 1}',
                    hintStyle: TextStyle(color: Colors.grey.shade300),
                    prefixIcon: const Icon(Icons.person_outline, size: 18),
                    suffixIcon: _speakerControllers.length > 1 
                      ? IconButton(icon: const Icon(Icons.remove_circle_outline, color: Colors.red, size: 18), onPressed: () => _removeSpeaker(index))
                      : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                );
              },
            ),
            const Divider(),
            TextField(
              controller: _focusKeywordsController,
              decoration: const InputDecoration(
                labelText: 'Odak Noktaları',
                prefixIcon: Icon(Icons.star_border, size: 20),
                border: InputBorder.none,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.grey.shade200)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildDropdownItem('Uzunluk', _selectedLength, ['kısa', 'orta', 'uzun'], (v) => setState(() => _selectedLength = v!)),
          _buildDropdownItem('Stil', _selectedStyle, ['Diyalog', 'Liste', 'Paragraf'], (v) => setState(() => _selectedStyle = v!)),
        ],
      ),
    );
  }

  Widget _buildDropdownItem(String label, String value, List<String> items, ValueChanged<String?> onChanged) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
        DropdownButton<String>(
          value: value,
          underline: const SizedBox(),
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14)))).toList(),
          onChanged: onChanged,
        )
      ],
    );
  }

  Widget _buildRecordSection() {
    return Column(
      children: [
        GestureDetector(
          onTap: _isRecording ? _stopRecording : _startRecording,
          child: Container(
            height: 90, width: 90,
            decoration: BoxDecoration(color: _isRecording ? Colors.red.withOpacity(0.1) : Colors.deepPurple.withOpacity(0.1), shape: BoxShape.circle),
            child: Center(
              child: Container(
                height: 65, width: 65,
                decoration: BoxDecoration(
                  color: _isRecording ? Colors.red : Colors.deepPurple, 
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)]
                ),
                child: Icon(_isRecording ? Icons.stop : Icons.mic, color: Colors.white, size: 30),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(_statusMessage, style: TextStyle(fontWeight: FontWeight.bold, color: _isRecording ? Colors.red : Colors.deepPurple)),
      ],
    );
  }

  Widget _buildKeywordArea() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('🔑 ANAHTAR KELİMELER', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange, fontSize: 12)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8, 
          children: _suggestedKeywords.split(',').where((k) => k.trim().isNotEmpty).map((k) => Chip(label: Text(k.trim(), style: const TextStyle(fontSize: 12)))).toList()
        ),
      ],
    );
  }

  Widget _buildModernResultArea(String title, String content, Color color) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: color.withOpacity(0.2))),
      child: ExpansionTile(
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
        leading: Icon(Icons.edit_note, color: color),
        children: [
          Padding(
            padding: const EdgeInsets.all(15),
            child: GestureDetector(
              onTap: () => _showEditDialog(title, content, color),
              child: Text(
                content, 
                style: TextStyle(
                  color: color is MaterialColor ? color.shade700 : color.withOpacity(0.8), 
                  height: 1.5
                )
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShareButton() {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: ElevatedButton.icon(
        onPressed: _shareResults,
        icon: const Icon(Icons.send),
        label: const Text('GENEL PAYLAŞ'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.deepPurple, 
          foregroundColor: Colors.white, 
          minimumSize: const Size(double.infinity, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
        ),
      ),
    );
  }

  void _showEditDialog(String title, String currentText, Color color) {
    TextEditingController controller = TextEditingController(text: currentText);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$title Düzenle'),
        content: TextField(controller: controller, maxLines: 10, decoration: const InputDecoration(border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () { 
              setState(() { 
                if (title.contains('TRANSKRİPSİYON')) _transcriptionText = controller.text; 
                else _summaryText = controller.text; 
              }); 
              Navigator.pop(context); 
            }, 
            child: const Text('Kaydet')
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _audioRecorder.dispose();
    _titleController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    for (var c in _speakerControllers) { c.dispose(); }
    _focusKeywordsController.dispose();
    super.dispose();
  }
}