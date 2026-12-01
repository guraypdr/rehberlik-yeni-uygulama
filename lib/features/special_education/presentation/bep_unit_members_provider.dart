import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/session_provider.dart';
import '../data/bep_unit_member_dao.dart';
import '../domain/bep_unit_member.dart';

class BepUnitMembersNotifier
    extends FamilyAsyncNotifier<List<BepUnitMember>, int> {
  BepUnitMemberDao? _dao;

  @override
  Future<List<BepUnitMember>> build(int studentId) async {
    final database = ref.watch(databaseProvider);
    if (database == null) return const [];
    _dao = BepUnitMemberDao(database);
    return _dao!.fetchForStudent(studentId);
  }

  /// Öğrencinin birim listesini tamamen değiştirir.
  Future<void> save(List<BepUnitMember> members) async {
    final dao = _dao;
    if (dao == null) {
      throw StateError('Açık bir veritabanı bulunamadı.');
    }
    await dao.replaceForStudent(arg, members);
    state = AsyncValue.data(await dao.fetchForStudent(arg));
  }
}

final bepUnitMembersProvider =
    AsyncNotifierProviderFamily<
      BepUnitMembersNotifier,
      List<BepUnitMember>,
      int
    >(BepUnitMembersNotifier.new);
