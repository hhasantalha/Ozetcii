import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'db_helper.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<String, dynamic>> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final data = await DBHelper().getHistory();
    setState(() => _history = data);
  }

  // Hızlı Gönderim Fonksiyonu
  Future<void> _sendQuickly(Map<String, dynamic> item, bool isWhatsapp) async {
    final String title = item['title'] ?? "Özet";
    final String content = item['summary'] ?? "";
    final String message = "🎙️ $title\n\n$content";

    if (isWhatsapp) {
      String phone = item['phone'] ?? "";
      if (phone.isEmpty) {
        _showError("Numara kayıtlı değil.");
        return;
      }
      var url = "whatsapp://send?phone=$phone&text=${Uri.encodeComponent(message)}";
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url));
      } else {
        _showError("WhatsApp açılamadı.");
      }
    } else {
      String email = item['email'] ?? "";
      if (email.isEmpty) {
        _showError("E-posta kayıtlı değil.");
        return;
      }
      final Uri emailLaunchUri = Uri(
        scheme: 'mailto',
        path: email,
        query: 'subject=${Uri.encodeComponent(title)}&body=${Uri.encodeComponent(message)}',
      );
      await launchUrl(emailLaunchUri);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Geçmiş Konuşmalar")),
      body: _history.isEmpty
          ? const Center(child: Text("Kayıt bulunamadı."))
          : ListView.builder(
              itemCount: _history.length,
              itemBuilder: (context, index) {
                final item = _history[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                  child: ListTile(
                    title: Text(item['title'] ?? "Başlıksız"),
                    subtitle: Text(item['date'].toString().substring(0, 16)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chat, color: Colors.green),
                          onPressed: () => _sendQuickly(item, true),
                        ),
                        IconButton(
                          icon: const Icon(Icons.email, color: Colors.blue),
                          onPressed: () => _sendQuickly(item, false),
                        ),
                      ],
                    ),
                    onTap: () => _showDetail(item),
                  ),
                );
              },
            ),
    );
  }

  void _showDetail(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item['title'] ?? "Detay"),
        content: SingleChildScrollView(child: Text(item['summary'] ?? "")),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("Kapat"))],
      ),
    );
  }
}