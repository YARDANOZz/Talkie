import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talkie/auth_gate.dart';
import 'package:talkie/laman_daftar.dart';
import 'package:talkie/laman_detail_menfess.dart';
import 'package:talkie/laman_login.dart';
import 'package:talkie/models/menfess_model.dart';
import 'package:talkie/services/menfess_store.dart';
import 'package:talkie/laman_lupa_sandi.dart';
import 'package:talkie/laman_pengantar.dart';
import 'package:talkie/services/firebase_auth_service.dart';
import 'package:talkie/services/user_session.dart';

void _usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    UserSession.instance.clear();
    MenfessStore.instance.setPostsForTesting([]);
  });

  testWidgets('AuthGate menampilkan pengantar lalu membuka halaman login', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);

    await tester.pumpWidget(const MaterialApp(home: AuthGate()));
    await tester.pumpAndSettle();

    expect(find.byType(laman_pengantar), findsOneWidget);
    expect(find.text('MULAI'), findsOneWidget);

    await tester.ensureVisible(find.text('MULAI'));
    await tester.tap(find.text('MULAI'));
    await tester.pumpAndSettle();

    expect(find.byType(laman_login), findsOneWidget);
  });

  testWidgets('Detail menfess menampilkan postingan sesuai ID persis', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);
    MenfessStore.instance.setPostsForTesting([
      MenfessPost(
        id: 'post_a',
        authorName: 'Anonim',
        authorHandle: '@anonim',
        timeAgo: 'Baru saja',
        content: 'Konten A unik',
        tag: '#Curhat',
      ),
    ]);

    await tester.pumpWidget(
      const MaterialApp(home: laman_detail_menfess(postId: 'post_a')),
    );
    await tester.pump();
    expect(find.textContaining('Konten A unik'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('Detail menfess tidak menampilkan postingan lain jika ID hilang', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);
    MenfessStore.instance.setPostsForTesting([
      MenfessPost(
        id: 'post_a',
        authorName: 'Anonim',
        authorHandle: '@anonim',
        timeAgo: 'Baru saja',
        content: 'Konten A unik',
        tag: '#Curhat',
      ),
    ]);

    await tester.pumpWidget(
      const MaterialApp(home: laman_detail_menfess(postId: 'post_hilang')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Konten A unik'), findsNothing);
    expect(find.text('Postingan tidak ditemukan'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('Login kampus menolak domain non-kampus', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);

    await tester.pumpWidget(const MaterialApp(home: laman_login()));
    final fields = find.descendant(
      of: find.byType(laman_login),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'user@example.com');
    await tester.enterText(fields.at(1), 'password123');

    await tester.ensureVisible(find.text('MASUK'));
    await tester.tap(find.text('MASUK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('email kampus'), findsWidgets);
    expect(find.byType(laman_login), findsOneWidget);
    expect(UserSession.instance.email, isEmpty);
  });

  testWidgets('Login tanpa Firebase tidak memakai fallback lokal default', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);
    expect(FirebaseAuthService.instance.isFirebaseReady, isFalse);

    await tester.pumpWidget(const MaterialApp(home: laman_login()));
    final fields = find.descendant(
      of: find.byType(laman_login),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'contoh.250121021@unimal.ac.id');
    await tester.enterText(fields.at(1), 'password123');

    await tester.ensureVisible(find.text('MASUK'));
    await tester.tap(find.text('MASUK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Login lokal dinonaktifkan'), findsWidgets);
    expect(find.byType(laman_login), findsOneWidget);
    expect(UserSession.instance.email, isEmpty);
  });

  testWidgets('Daftar memvalidasi isian dan menolak fallback lokal default', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);

    await tester.pumpWidget(const MaterialApp(home: laman_daftar()));

    await tester.ensureVisible(find.text('DAFTAR'));
    await tester.tap(find.text('DAFTAR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Kolom harus terisi!'), findsWidgets);
    expect(find.byType(laman_daftar), findsOneWidget);

    final fields = find.descendant(
      of: find.byType(laman_daftar),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'contoh.250121021@unimal.ac.id');
    await tester.enterText(fields.at(1), 'password123');
    await tester.enterText(fields.at(2), 'password456');

    await tester.ensureVisible(find.text('DAFTAR'));
    await tester.tap(find.text('DAFTAR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Kata sandi harus sama!'), findsWidgets);
    expect(find.byType(laman_daftar), findsOneWidget);

    await tester.enterText(fields.at(2), 'password123');
    await tester.ensureVisible(find.text('DAFTAR'));
    await tester.tap(find.text('DAFTAR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Pendaftaran lokal dinonaktifkan'), findsWidgets);
    expect(find.byType(laman_daftar), findsOneWidget);
    expect(UserSession.instance.email, isEmpty);
  });

  testWidgets('Lupa sandi memvalidasi email dan gagal aman tanpa Firebase', (
    WidgetTester tester,
  ) async {
    _usePhoneViewport(tester);

    await tester.pumpWidget(const MaterialApp(home: laman_lupa_sandi()));
    expect(find.text('Lupa Sandi'), findsOneWidget);

    await tester.ensureVisible(find.text('KIRIM LINK RESET'));
    await tester.tap(find.text('KIRIM LINK RESET'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Kolom email harus terisi!'), findsWidgets);
    expect(find.byType(laman_lupa_sandi), findsOneWidget);

    final emailField = find.descendant(
      of: find.byType(laman_lupa_sandi),
      matching: find.byType(TextField),
    );
    await tester.enterText(emailField.first, 'contoh.250121021@unimal.ac.id');
    await tester.ensureVisible(find.text('KIRIM LINK RESET'));
    await tester.tap(find.text('KIRIM LINK RESET'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('Firebase belum terhubung'), findsWidgets);
    expect(find.text('Link Reset Sandi Terkirim!'), findsNothing);
    expect(find.byType(laman_lupa_sandi), findsOneWidget);
  });
}
