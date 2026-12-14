import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:to_do_app/data/models/todo_enums.dart';
import 'package:to_do_app/features/todo/providers/todo_providers.dart';

/// Thanh tìm kiếm, bộ lọc trạng thái, bộ lọc danh mục và chọn cách sắp xếp.
class FilterBar extends ConsumerStatefulWidget {
  const FilterBar({super.key});

  @override
  ConsumerState<FilterBar> createState() => _FilterBarState();
}

class _FilterBarState extends ConsumerState<FilterBar> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(searchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final statusFilter = ref.watch(statusFilterProvider);
    final categoryFilter = ref.watch(categoryFilterProvider);
    final sortOption = ref.watch(sortOptionProvider);
    final searchQuery = ref.watch(searchQueryProvider);
    final theme = Theme.of(context);

    // Đồng bộ lại controller nếu searchQuery bị reset từ bên ngoài.
    if (_searchController.text != searchQuery) {
      _searchController.value = TextEditingValue(
        text: searchQuery,
        selection: TextSelection.collapsed(offset: searchQuery.length),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Thanh tìm kiếm theo tiêu đề
        TextField(
          key: const Key('search_task_field'),
          controller: _searchController,
          onChanged: (value) {
            ref.read(searchQueryProvider.notifier).state = value;
          },
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Tìm kiếm công việc theo tiêu đề...',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: searchQuery.isNotEmpty
                ? IconButton(
                    tooltip: 'Xóa từ khóa',
                    onPressed: () {
                      _searchController.clear();
                      ref.read(searchQueryProvider.notifier).state = '';
                    },
                    icon: const Icon(Icons.close_rounded),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),

        // Chip lọc theo trạng thái: Tất cả / Đang làm / Đã xong / Quá hạn
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final filter in TaskStatusFilter.values) ...[
                ChoiceChip(
                  label: Text(filter.label),
                  selected: statusFilter == filter,
                  onSelected: (_) {
                    ref.read(statusFilterProvider.notifier).state = filter;
                  },
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Hàng lọc theo danh mục + chọn sắp xếp
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('Mọi danh mục'),
                      selected: categoryFilter == null,
                      onSelected: (_) {
                        ref.read(categoryFilterProvider.notifier).state = null;
                      },
                    ),
                    const SizedBox(width: 8),
                    for (final category in TaskCategory.values) ...[
                      FilterChip(
                        avatar: Icon(category.icon, size: 16),
                        label: Text(category.label),
                        selected: categoryFilter == category,
                        onSelected: (selected) {
                          ref.read(categoryFilterProvider.notifier).state =
                              selected ? category : null;
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<TaskSortOption>(
              tooltip: 'Sắp xếp',
              initialValue: sortOption,
              onSelected: (option) {
                ref.read(sortOptionProvider.notifier).state = option;
              },
              itemBuilder: (context) => [
                for (final option in TaskSortOption.values)
                  PopupMenuItem<TaskSortOption>(
                    value: option,
                    child: Row(
                      children: [
                        Icon(
                          option == TaskSortOption.dueDate
                              ? Icons.schedule_rounded
                              : Icons.flag_rounded,
                          size: 18,
                          color: sortOption == option
                              ? theme.colorScheme.primary
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Theo ${option.label.toLowerCase()}',
                          style: TextStyle(
                            fontWeight: sortOption == option
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sort_rounded, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      sortOption.label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
