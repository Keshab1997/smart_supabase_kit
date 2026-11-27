import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_supabase_kit/smart_supabase_kit.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('Safe-Boot enters offline guest mode when Supabase URL/key are blank',
      () async {
    final supa = await SmartSupabaseController.create(
      config: const SupabaseConfig(url: '', anonKey: ''),
    );
    expect(supa.isConfigured, isFalse);
    expect(supa.isGuestMode, isTrue);
    expect(
      await supa.signInWithEmail(email: 'a@b.com', password: 'secret'),
      isFalse,
    );
  });

  test(
      'GoTrue sign-in, PostgREST upsert, RLS SQL, and Play Store account delete',
      () async {
    var deleteRpcCalled = false;
    final mockHttp = MockClient((req) async {
      if (req.url.path.endsWith('/auth/v1/token')) {
        return http.Response(
          jsonEncode({
            'access_token': 'jwt_123',
            'refresh_token': 'ref_456',
            'expires_in': 3600,
            'user': {'id': 'u_1', 'email': 'keshab@example.com'},
          }),
          200,
        );
      }
      if (req.url.path.endsWith('/rest/v1/user_sync_records')) {
        return http.Response(req.body, 201);
      }
      if (req.url.path.endsWith('/rest/v1/rpc/delete_own_account')) {
        deleteRpcCalled = true;
        return http.Response('', 204);
      }
      return http.Response('{}', 200);
    });

    final supa = await SmartSupabaseController.create(
      config: const SupabaseConfig(
        url: 'https://demo.supabase.co',
        anonKey: 'anon_test_key',
      ),
      httpClient: mockHttp,
    );

    expect(
      await supa.signInWithEmail(
        email: 'keshab@example.com',
        password: 'password123',
      ),
      isTrue,
    );
    expect(supa.isAuthenticated, isTrue);

    final rows = await supa.upsertRows(
      table: 'user_sync_records',
      rows: [
        {'record_id': 'tx_1', 'amount': 500},
      ],
    );
    expect(rows.single['amount'], 500);

    final sql = SupabaseRlsTemplates.generateStarterSql();
    expect(sql, contains('enable row level security'));
    expect(sql, contains('delete_own_account()'));

    await supa.deleteMyAccount();
    expect(deleteRpcCalled, isTrue);
    expect(supa.isAuthenticated, isFalse);
    expect(supa.deletedAccountCount, 1);
  });

  testWidgets('Bangla SupabaseAccountCard renders guest & sign-in sheet',
      (tester) async {
    final supa = await SmartSupabaseController.create(
      config: const SupabaseConfig(url: '', anonKey: ''),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupabaseAccountCard(
            controller: supa,
            strings: const SupabaseStrings.bn(),
          ),
        ),
      ),
    );

    expect(find.text('গেস্ট / অফলাইন মোড'), findsOneWidget);
    await tester.tap(find.text('সাইন ইন'));
    await tester.pumpAndSettle();
    expect(find.text('ক্লাউড ব্যাকআপে সাইন ইন করুন'), findsOneWidget);
  });
}
