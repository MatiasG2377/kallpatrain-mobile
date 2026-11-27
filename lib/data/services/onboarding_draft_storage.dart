import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistencia local cifrada de borrador de onboarding por usuario ante cierres inesperados.
abstract interface class OnboardingDraftStorage {
  Future<Map<String, dynamic>?> readDraft(String userId);
  Future<void> saveDraft(String userId, Map<String, dynamic> draft);
  Future<void> clearDraft(String userId);
}

/// Implementación cifrada en Keychain / Keystore / DPAPI usando [FlutterSecureStorage].
class SecureOnboardingDraftStorage implements OnboardingDraftStorage {
  const SecureOnboardingDraftStorage([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  String _key(String userId) => 'kallpatrain_onboarding_draft_$userId';

  @override
  Future<Map<String, dynamic>?> readDraft(String userId) async {
    final raw = await _storage.read(key: _key(userId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveDraft(String userId, Map<String, dynamic> draft) async {
    await _storage.write(key: _key(userId), value: jsonEncode(draft));
  }

  @override
  Future<void> clearDraft(String userId) async {
    await _storage.delete(key: _key(userId));
  }
}

/// Implementación en memoria para pruebas unitarias y de widgets.
class MemoryOnboardingDraftStorage implements OnboardingDraftStorage {
  final Map<String, Map<String, dynamic>> _store = {};

  @override
  Future<Map<String, dynamic>?> readDraft(String userId) async {
    final current = _store[userId];
    return current == null ? null : Map<String, dynamic>.from(current);
  }

  @override
  Future<void> saveDraft(String userId, Map<String, dynamic> draft) async {
    _store[userId] = Map<String, dynamic>.from(draft);
  }

  @override
  Future<void> clearDraft(String userId) async {
    _store.remove(userId);
  }
}
