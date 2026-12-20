import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tugas_8/main.dart';
import 'package:tugas_8/theme.dart';
import 'package:tugas_8/user_provider.dart';

Widget _buildTestApp({SharedPreferences? prefs}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider(prefs: prefs)),
      ChangeNotifierProvider(create: (_) => UserProvider(prefs: prefs)),
    ],
    child: const MyApp(),
  );
}

void main() {
  testWidgets('Menyimpan nama pengguna dan menampilkannya saat aplikasi dimuat ulang',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Belum ada nama tersimpan'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Bima');
    await tester.tap(find.text('Simpan Nama'));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Bima!'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('username_key'), 'Bima');

    // Simulasi muat ulang aplikasi (widget tree & provider baru)
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Halo, Bima!'), findsOneWidget);
    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.controller?.text, 'Bima');
  });

  testWidgets('Preloaded SharedPreferences menampilkan nama langsung dan menyimpan penghapusan',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'username_key': 'Sari'});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(_buildTestApp(prefs: prefs));
    await tester.pump();

    expect(find.text('Halo, Sari!'), findsOneWidget);
    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.controller?.text, 'Sari');

    await tester.tap(find.byTooltip('Hapus nama'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada nama tersimpan'), findsOneWidget);
    expect(prefs.getString('username_key'), isNull);

    // Simulasi muat ulang aplikasi setelah nama dihapus
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_buildTestApp(prefs: prefs));
    await tester.pump();

    expect(find.text('Belum ada nama tersimpan'), findsOneWidget);
  });
}
