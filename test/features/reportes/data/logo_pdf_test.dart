import 'package:flutter_test/flutter_test.dart';
import 'package:inventario/features/reportes/data/logo_pdf.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the shield goes into a PDF that has content', () async {
    final doc = pw.Document()
      ..addPage(pw.Page(build: (_) => pw.Center(child: pw.SizedBox())));
    final logo = await logoPdf(60);
    final conLogo = pw.Document()..addPage(pw.Page(build: (_) => logo));

    final vacio = await doc.save();
    final bytes = await conLogo.save();
    expect(bytes, isNotEmpty);
    expect(bytes.length, greaterThan(vacio.length));
  });
}
