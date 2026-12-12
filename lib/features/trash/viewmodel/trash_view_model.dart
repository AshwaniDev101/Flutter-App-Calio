import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/sync_orchestrator.dart';
import '../../../../core/utils/logger.dart';
import '../../../../database/drift/local_database.dart';
import '../../home/viewmodel/food_manager.dart';

class TrashState {
  final bool isSelectMode;
  final bool isLoading;
  final String? error;
  final Set<String> selectedFoodIds;

  const TrashState({
    this.isSelectMode = false,
    this.isLoading = false,
    this.error,
    this.selectedFoodIds = const {},
  });

  TrashState copyWith({
    bool? isSelectMode,
    bool? isLoading,
    String? error,
    Set<String>? selectedFoodIds,
  }) {
    return TrashState(
      isSelectMode: isSelectMode ?? this.isSelectMode,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      selectedFoodIds: selectedFoodIds ?? this.selectedFoodIds,
    );
  }
}

class TrashViewModel extends Notifier<TrashState> {
  @override
  TrashState build() => const TrashState();

  void toggleFoodSelection(String uuid) {
    final foodIds = Set<String>.from(state.selectedFoodIds);
    if (foodIds.contains(uuid)) {
      foodIds.remove(uuid);
    } else {
      foodIds.add(uuid);
    }

    final shouldBeSelectMode = foodIds.isNotEmpty;
    state = state.copyWith(
      selectedFoodIds: foodIds,
      isSelectMode: shouldBeSelectMode,
    );
  }

  void enableSelectMode() {
    state = state.copyWith(isSelectMode: true);
  }

  void clearSelection() {
    state = state.copyWith(
      isSelectMode: false,
      selectedFoodIds: const {},
    );
  }

  void toggleSelectAll(List<DepositoryFood> trashedFoods) {
    final isAllSelected = trashedFoods.isNotEmpty && state.selectedFoodIds.length == trashedFoods.length;

    if (isAllSelected) {
      clearSelection();
    } else {
      state = state.copyWith(
        isSelectMode: true,
        selectedFoodIds: Set<String>.from(trashedFoods.map((f) => f.uuid)),
      );
    }
  }

  Future<void> emptyTrash() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      AppLogger.d("TrashViewModel: Emptying trash");
      await FoodManager.instance.emptyTrash();
      ref.read(syncOrchestratorProvider).triggerSync();
      state = state.copyWith(
        isLoading: false,
        isSelectMode: false,
        selectedFoodIds: const {},
      );
    } catch (e, st) {
      AppLogger.e("TrashViewModel: Failed to empty trash", error: e, stack: st);
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<int> restoreItems({List<String>? foodUuids}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final idsToRestore = foodUuids ?? state.selectedFoodIds.toList();
      AppLogger.d("TrashViewModel: Restoring ${idsToRestore.length} item(s) from trash");

      for (final id in idsToRestore) {
        await FoodManager.instance.restoreFood(id);
      }

      ref.read(syncOrchestratorProvider).triggerSync();

      final updatedIds = Set<String>.from(state.selectedFoodIds)..removeAll(idsToRestore);
      final shouldBeSelectMode = updatedIds.isNotEmpty;

      state = state.copyWith(
        isLoading: false,
        selectedFoodIds: updatedIds,
        isSelectMode: shouldBeSelectMode,
      );

      return idsToRestore.length;
    } catch (e, st) {
      AppLogger.e("TrashViewModel: Failed to restore items", error: e, stack: st);
      state = state.copyWith(isLoading: false, error: e.toString());
      return 0;
    }
  }

  Future<void> deleteItemsForever({List<String>? foodUuids}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final idsToDelete = foodUuids ?? state.selectedFoodIds.toList();
      AppLogger.d("TrashViewModel: Hard-deleting ${idsToDelete.length} item(s) from trash");

      await FoodManager.instance.hardDeleteFoods(idsToDelete);
      ref.read(syncOrchestratorProvider).triggerSync();

      final updatedIds = Set<String>.from(state.selectedFoodIds)..removeAll(idsToDelete);
      final shouldBeSelectMode = updatedIds.isNotEmpty;

      state = state.copyWith(
        isLoading: false,
        selectedFoodIds: updatedIds,
        isSelectMode: shouldBeSelectMode,
      );
    } catch (e, st) {
      AppLogger.e("TrashViewModel: Failed to hard-delete items", error: e, stack: st);
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

final trashViewModelProvider = NotifierProvider<TrashViewModel, TrashState>(
  TrashViewModel.new,
);

final trashFoodsStreamProvider = StreamProvider<List<DepositoryFood>>((ref) {
  return FoodManager.instance.watchTrashDepositoryFoods();
});
