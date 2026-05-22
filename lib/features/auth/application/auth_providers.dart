import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/bootstrap/app_bootstrap.dart';

final authSessionProvider = StreamProvider<Session?>((ref) {
  if (!isSupabaseConfigured) {
    return Stream.value(null);
  }
  final client = Supabase.instance.client;
  return Stream.value(client.auth.currentSession).asyncExpand((initial) async* {
    yield initial;
    await for (final state in client.auth.onAuthStateChange) {
      yield state.session;
    }
  });
});

final currentUserProfileProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
  ref.watch(authSessionProvider);
  if (!isSupabaseConfigured) return null;
  final uid = Supabase.instance.client.auth.currentUser?.id;
  if (uid == null) return null;
  final row = await Supabase.instance.client
      .from('users')
      .select('id, role, full_name, phone_number, gamification_points')
      .eq('id', uid)
      .maybeSingle();
  if (row == null) return null;
  return Map<String, dynamic>.from(row as Map);
});

final isElevatedRoleProvider = FutureProvider.autoDispose<bool>((ref) async {
  final profile = await ref.watch(currentUserProfileProvider.future);
  final role = profile?['role'] as String? ?? 'technician';
  return role == 'admin' || role == 'supervisor' || role == 'viewer';
});
