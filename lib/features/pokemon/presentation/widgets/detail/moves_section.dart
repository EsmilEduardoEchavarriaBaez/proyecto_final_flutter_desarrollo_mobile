import 'package:flutter/material.dart';

import '../../../domain/entities/pokemon_detail.dart';
import '../pokemon_formatters.dart';

enum _MoveSort { level, name }

/// Movimientos que aprende el Pokémon, con filtro por método, versión y orden
/// (RF-DET-05). Limita la cantidad renderizada por lote para mantener el scroll
/// fluido sin construir cientos de filas a la vez (RNF-REN-01).
class MovesSection extends StatefulWidget {
  const MovesSection({super.key, required this.moves});

  final List<PokemonMove> moves;

  @override
  State<MovesSection> createState() => _MovesSectionState();
}

class _MovesSectionState extends State<MovesSection> {
  static const int _pageSize = 20;
  static const String _defaultMethod = 'level-up';

  String? _selectedVersion;
  String? _selectedMethod = _defaultMethod;
  bool _showAllMethods = false;
  _MoveSort _sort = _MoveSort.level;
  int _visibleCount = _pageSize;

  @override
  void didUpdateWidget(covariant MovesSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.moves != widget.moves) {
      _selectedVersion = null;
      _visibleCount = _pageSize;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (widget.moves.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Movimientos', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text('Sin movimientos registrados'),
        ],
      );
    }

    final versions = _uniqueOrdered(widget.moves.map((m) => m.versionGroup));
    final activeVersion =
        (_selectedVersion != null && versions.contains(_selectedVersion))
        ? _selectedVersion!
        : versions.last;

    final inVersion = [
      for (final move in widget.moves)
        if (move.versionGroup == activeVersion) move,
    ];

    final methods = _uniqueOrdered(inVersion.map((m) => m.learnMethod));
    final String? activeMethod;
    if (_showAllMethods) {
      activeMethod = null;
    } else if (_selectedMethod != null && methods.contains(_selectedMethod)) {
      activeMethod = _selectedMethod;
    } else if (methods.contains(_defaultMethod)) {
      activeMethod = _defaultMethod;
    } else {
      activeMethod = null;
    }

    final filtered = [
      for (final move in inVersion)
        if (activeMethod == null || move.learnMethod == activeMethod) move,
    ];

    filtered.sort((a, b) {
      return switch (_sort) {
        _MoveSort.level => _compareByLevel(a, b),
        _MoveSort.name => a.name.compareTo(b.name),
      };
    });

    final visibleMoves = filtered.take(_visibleCount).toList();
    final remaining = filtered.length - visibleMoves.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Movimientos (${filtered.length})',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (versions.length > 1) ...[
          DropdownButtonFormField<String>(
            key: ValueKey(activeVersion),
            initialValue: activeVersion,
            decoration: const InputDecoration(
              labelText: 'Versión del juego',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: [
              for (final version in versions)
                DropdownMenuItem(
                  value: version,
                  child: Text(formatPokemonSlug(version)),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _selectedVersion = value;
                _visibleCount = _pageSize;
              });
            },
          ),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Todos'),
              selected: activeMethod == null,
              onSelected: (_) => setState(() {
                _showAllMethods = true;
                _selectedMethod = null;
                _visibleCount = _pageSize;
              }),
            ),
            for (final method in methods)
              ChoiceChip(
                label: Text(_methodLabel(method)),
                selected: activeMethod == method,
                onSelected: (_) => setState(() {
                  _showAllMethods = false;
                  _selectedMethod = method;
                  _visibleCount = _pageSize;
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SegmentedButton<_MoveSort>(
          segments: const [
            ButtonSegment(value: _MoveSort.level, label: Text('Por nivel')),
            ButtonSegment(value: _MoveSort.name, label: Text('Por nombre')),
          ],
          selected: {_sort},
          onSelectionChanged: (selection) => setState(() {
            _sort = selection.first;
          }),
        ),
        const SizedBox(height: 8),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visibleMoves.length,
          itemBuilder: (context, index) {
            final move = visibleMoves[index];
            return ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(formatPokemonSlug(move.name)),
              subtitle: Text(_methodLabel(move.learnMethod)),
              trailing: move.levelLearned != null
                  ? Text(
                      move.levelLearned == 0
                          ? 'Evol.'
                          : 'Nv. ${move.levelLearned}',
                      style: theme.textTheme.labelLarge,
                    )
                  : null,
            );
          },
        ),
        if (remaining > 0)
          Center(
            child: TextButton(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => setState(() => _visibleCount += _pageSize),
              child: Text('Mostrar más ($remaining restantes)'),
            ),
          ),
      ],
    );
  }
}

List<String> _uniqueOrdered(Iterable<String> values) {
  final seen = <String>{};
  final result = <String>[];
  for (final value in values) {
    if (seen.add(value)) result.add(value);
  }
  return result;
}

int _compareByLevel(PokemonMove a, PokemonMove b) {
  final levelA = a.levelLearned ?? 999;
  final levelB = b.levelLearned ?? 999;
  final byLevel = levelA.compareTo(levelB);
  return byLevel != 0 ? byLevel : a.name.compareTo(b.name);
}

String _methodLabel(String method) {
  return switch (method) {
    'level-up' => 'Por nivel',
    'machine' => 'MT/MO',
    'tutor' => 'Tutor',
    'egg' => 'Huevo',
    _ => formatPokemonSlug(method),
  };
}
