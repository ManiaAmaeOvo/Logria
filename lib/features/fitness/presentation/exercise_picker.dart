import 'package:flutter/material.dart';
import 'package:lpinyin/lpinyin.dart';

import '../../../core/database/app_database.dart';
import '../../../l10n/app_localizations.dart';

Future<({Exercise? exercise, String query})?> pickExercise(
  BuildContext context, {
  required List<Exercise> presets,
  required String title,
  required String createLabel,
}) {
  final indexed = [
    for (final exercise in presets) (exercise, _initials(exercise.name)),
  ];
  var query = '';
  return showModalBottomSheet<({Exercise? exercise, String query})>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) {
      final l = AppLocalizations.of(context)!;
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: .85,
          child: SafeArea(
            top: false,
            child: StatefulBuilder(
              builder: (context, refresh) {
                final search = query.trim().toLowerCase();
                final initials = search.replaceAll(RegExp(r'[\s._-]+'), '');
                final matches = indexed
                    .where(
                      (entry) =>
                          search.isEmpty ||
                          entry.$1.name.toLowerCase().contains(search) ||
                          (initials.isNotEmpty && entry.$2.contains(initials)),
                    )
                    .toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.add),
                      title: Text(createLabel),
                      onTap: () => Navigator.pop(context, (
                        exercise: null,
                        query: query.trim(),
                      )),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: TextField(
                        key: const ValueKey('exercise-search'),
                        onChanged: (value) => refresh(() => query = value),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          labelText: l.searchExercises,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    Expanded(
                      child: matches.isEmpty
                          ? Center(child: Text(l.noMatchingExercises))
                          : ListView.builder(
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              itemCount: matches.length,
                              itemBuilder: (context, index) {
                                final exercise = matches[index].$1;
                                return ListTile(
                                  leading: const Icon(Icons.fitness_center),
                                  title: Text(exercise.name),
                                  onTap: () => Navigator.pop(context, (
                                    exercise: exercise,
                                    query: query,
                                  )),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
    },
  );
}

final _searchTokens = RegExp(r'[a-z0-9]+|[\u3400-\u9fff]+');

String _initials(String name) =>
    _searchTokens.allMatches(name.toLowerCase()).map((match) {
      final token = match.group(0)!;
      return token.codeUnitAt(0) < 128
          ? token[0]
          : PinyinHelper.getShortPinyin(token);
    }).join();
