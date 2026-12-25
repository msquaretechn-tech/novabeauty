import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:novabeauty/core/network/api_client.dart';
import 'package:novabeauty/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:novabeauty/features/profile/presentation/pages/addresses_page.dart';

class _FakeClient implements ApiClient {
  final List<Map<String, dynamic>> store = [];

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Map<String, String>? headers,
  }) async => {'success': true, 'addresses': List.of(store)};

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final addr = {
      'id': store.length + 1,
      'full_address': body!['full_address'],
      'city': body['city'],
      'landmark': body['landmark'],
      'label': body['label'],
    };
    store.insert(0, addr);
    return {'success': true, 'address': addr};
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {'success': true};

  @override
  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async => {'success': true};
}

void main() {
  testWidgets('add address sheet saves without framework errors', (
    tester,
  ) async {
    ProfileRepositoryImpl.shared = ProfileRepositoryImpl(
      apiClient: _FakeClient(),
    );
    tester.view.devicePixelRatio = 3;
    tester.view.physicalSize = const Size(1260, 2400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: AddressesPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Add New Address'));
    await tester.pumpAndSettle();
    expect(find.text('Add New Address'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), '12 Test Street');
    await tester.enterText(find.byType(TextField).at(1), 'Lucknow');
    await tester.pump();

    // Simulate the keyboard being open while saving.
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();

    await tester.ensureVisible(find.text('Save Address'));
    await tester.pump();
    await tester.tap(find.text('Save Address'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Address added successfully'), findsOneWidget);
  });
}
