import 'package:flutter/material.dart';

class BranchContextOption {
  final String id;
  final String name;
  final bool isAllBranches;

  const BranchContextOption({
    required this.id,
    required this.name,
    this.isAllBranches = false,
  });

  static const BranchContextOption allBranches = BranchContextOption(
    id: 'ALL_BRANCHES',
    name: 'Բոլոր մասնաճյուղերը',
    isAllBranches: true,
  );
}

class SalonBranchContext extends ChangeNotifier {
  static final SalonBranchContext _instance = SalonBranchContext._internal();
  factory SalonBranchContext() => _instance;
  SalonBranchContext._internal();

  BranchContextOption _currentBranch = BranchContextOption.allBranches;
  List<BranchContextOption> _availableBranches = [BranchContextOption.allBranches];

  BranchContextOption get currentBranch => _currentBranch;
  List<BranchContextOption> get availableBranches => _availableBranches;
  bool get isAllBranches => _currentBranch.isAllBranches;

  void setBranches(List<Map<String, dynamic>> branches) {
    final list = <BranchContextOption>[BranchContextOption.allBranches];
    for (final b in branches) {
      final id = b['id']?.toString() ?? '';
      final name = b['name']?.toString() ?? 'Մասնաճյուղ';
      if (id.isNotEmpty) {
        list.add(BranchContextOption(id: id, name: name));
      }
    }
    _availableBranches = list;

    if (!_availableBranches.any((b) => b.id == _currentBranch.id)) {
      _currentBranch = BranchContextOption.allBranches;
    }
    notifyListeners();
  }

  void selectBranch(BranchContextOption branch) {
    if (_currentBranch.id != branch.id) {
      _currentBranch = branch;
      notifyListeners();
    }
  }

  void selectBranchById(String id) {
    final found = _availableBranches.firstWhere(
      (b) => b.id == id,
      orElse: () => BranchContextOption.allBranches,
    );
    selectBranch(found);
  }
}
