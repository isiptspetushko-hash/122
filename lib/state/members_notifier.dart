import 'package:flutter/foundation.dart';

import '../models/band_member.dart';
import '../models/band_member_query.dart';
import '../models/page_result.dart';
import '../repositories/band_member_repository.dart';
import 'load_status.dart';

class MembersNotifier extends ChangeNotifier {
  MembersNotifier(this._repo, this.query);
  final BandMemberRepository _repo;
  BandMemberQuery query;
  PageResult<BandMember> result = PageResult.empty();
  LoadStatus status = LoadStatus.loading;
  String? error;
  final Set<int> selected = {};

  Future<void> load() async {
    status = LoadStatus.loading;
    error = null;
    notifyListeners();
    try {
      result = await _repo.find(query);
      status = LoadStatus.success;
    } catch (e) {
      error = '$e';
      status = LoadStatus.error;
    }
    notifyListeners();
  }

  void toggle(int id, bool value) {
    value ? selected.add(id) : selected.remove(id);
    notifyListeners();
  }

  Future<void> softDelete(int id) async {
    await _repo.softDelete(id);
    selected.remove(id);
    await load();
  }

  Future<void> restore(int id) async {
    await _repo.restore(id);
    await load();
  }

  Future<void> hardDelete(int id) async {
    await _repo.hardDelete(id);
    selected.remove(id);
    await load();
  }

  Future<int> deleteSelected() async {
    final count = await _repo.softDeleteMany(selected);
    selected.clear();
    await load();
    return count;
  }
}
