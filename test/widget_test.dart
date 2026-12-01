import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talkie/laman_daftar.dart';
import 'package:talkie/laman_login.dart';
import 'package:talkie/laman_lupa_sandi.dart';
import 'package:talkie/laman_sandi_baru.dart';
import 'package:talkie/laman_verif_sandi.dart';

void main() {
  testWidgets('laman_daftar validation and success flow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: laman_login()));

    // Go to laman_daftar
    await tester.tap(find.textContaining('Daftar'));
    await tester.pumpAndSettle();
    expect(find.byType(laman_daftar), findsOneWidget);

    // Click DAFTAR while fields are empty
    await tester.tap(find.text('DAFTAR'));
    await tester.pump();
    expect(find.text('Kolom harus terisi!'), findsWidgets);
    // Ensure still on laman_daftar
    expect(find.byType(laman_daftar), findsOneWidget);

    // Fill fields with mismatching passwords
    final daftarFields = find.descendant(
      of: find.byType(laman_daftar),
      matching: find.byType(TextField),
    );
    await tester.enterText(daftarFields.at(0), 'user@example.com');
    await tester.enterText(daftarFields.at(1), 'password123');
    await tester.enterText(daftarFields.at(2), 'password456');

    // Click DAFTAR with mismatching passwords
    await tester.tap(find.text('DAFTAR'));
    await tester.pump();
    expect(find.text('Kata sandi harus sama!'), findsWidgets);
    expect(find.byType(laman_daftar), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));

    // Fix confirm password to match
    await tester.enterText(daftarFields.at(2), 'password123');

    // Click DAFTAR when fields are matching
    await tester.tap(find.text('DAFTAR'));
    await tester.pumpAndSettle();

    // Returned to laman_login
    expect(find.byType(laman_login), findsOneWidget);
  });

  testWidgets('forgot password complete flow (Gambar 1, 2, 3)', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: laman_login()));

    // 1. Click 'Lupa sandi?' in laman_login
    await tester.tap(find.text('Lupa sandi?'));
    await tester.pumpAndSettle();
    expect(find.byType(laman_lupa_sandi), findsOneWidget);
    expect(find.text('Lupa Sandi'), findsOneWidget);

    // 1b. Click KIRIM with empty email
    await tester.tap(find.text('KIRIM'));
    await tester.pump();
    expect(find.text('Kolom harus terisi!'), findsWidgets);
    expect(find.byType(laman_lupa_sandi), findsOneWidget);

    // 1c. Fill email specifically in laman_lupa_sandi and click KIRIM
    final lupaSandiField = find.descendant(
      of: find.byType(laman_lupa_sandi),
      matching: find.byType(TextField),
    );
    await tester.enterText(lupaSandiField.first, 'test@example.com');
    await tester.tap(find.text('KIRIM'));
    await tester.pumpAndSettle();

    // 2. We are now on laman_verif_sandi
    expect(find.byType(laman_verif_sandi), findsOneWidget);
    expect(find.text('Verifikasi'), findsOneWidget);

    // 2b. Click 'Kirim ulang'
    final resendFinder = find.textContaining('Belum mendapatkan kode?');
    await tester.ensureVisible(resendFinder);
    await tester.tap(resendFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Kode sudah terkirim ke email anda'), findsWidgets);

    // 2c. Click KIRIM with empty code
    await tester.tap(find.text('KIRIM'));
    await tester.pump();
    expect(find.text('Kolom harus terisi!'), findsWidgets);
    expect(find.byType(laman_verif_sandi), findsOneWidget);

    // 2d. Fill code specifically in laman_verif_sandi and click KIRIM
    final verifField = find.descendant(
      of: find.byType(laman_verif_sandi),
      matching: find.byType(TextField),
    );
    await tester.enterText(verifField.first, '1234');
    await tester.tap(find.text('KIRIM'));
    await tester.pumpAndSettle();

    // 3. We are now on laman_sandi_baru
    expect(find.byType(laman_sandi_baru), findsOneWidget);
    expect(find.text('Sandi Baru'), findsWidgets);

    final sandiBaruFields = find.descendant(
      of: find.byType(laman_sandi_baru),
      matching: find.byType(TextField),
    );

    // 3b. Click 'Atur Ulang Sandi' with empty fields
    final submitBtn = find.text('Atur Ulang Sandi');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    expect(find.text('Kolom harus terisi!'), findsWidgets);
    await tester.pump(const Duration(seconds: 3));

    // 3c. Fill fields with mismatching passwords in laman_sandi_baru
    await tester.enterText(sandiBaruFields.at(0), 'passwordA');
    await tester.enterText(sandiBaruFields.at(1), 'passwordB');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    expect(find.text('Konfirmasi sandi tidak sesuai!'), findsWidgets);
    await tester.pump(const Duration(seconds: 3));

    // 3d. Fill matching passwords in laman_sandi_baru
    await tester.enterText(sandiBaruFields.at(1), 'passwordA');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Returned to laman_login
    expect(find.byType(laman_login), findsOneWidget);
    expect(find.text('MASUK'), findsOneWidget);
  });
}
