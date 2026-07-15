import 'package:flutter_test/flutter_test.dart';
import 'package:ozetcii/main.dart'; // Projenizin adını kontrol edin

void main() {
  testWidgets('Uygulama temel olarak çalışıyor', (WidgetTester tester) async {
    // Uygulamanızı başlatın
    await tester.pumpWidget(const LiveSummaryApp());

    // Başlık metninin görünüp görünmediğini kontrol edin
    expect(find.text('Canlı Ses Özetleyici'), findsOneWidget);
  });
}