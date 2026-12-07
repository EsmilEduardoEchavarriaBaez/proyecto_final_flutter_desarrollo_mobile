import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/filter/pokemon_filter_rules.dart';
import '../providers/pokemon_catalog_providers.dart';
import 'pokemon_filter_sheet.dart';

/// Campo de búsqueda por nombre con botón de filtros integrado. Espera 400 ms
/// sin escribir antes de consultar la base local (RF-CAT-03).
class PokemonSearchBar extends ConsumerStatefulWidget {
  const PokemonSearchBar({super.key});

  @override
  ConsumerState<PokemonSearchBar> createState() => _PokemonSearchBarState();
}

class _PokemonSearchBarState extends ConsumerState<PokemonSearchBar> {
  static const _debounce = Duration(milliseconds: 400);

  final _controller = TextEditingController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final initialQuery = ref.read(pokemonFilterProvider).nameQuery;
    if (initialQuery.isNotEmpty) {
      _controller.text = initialQuery;
    }
  }

  void _onChanged(String text) {
    _timer?.cancel();
    _timer = Timer(_debounce, () {
      ref.read(pokemonFilterProvider.notifier).setQuery(text.trim());
    });
  }

  void _clear() {
    _controller.clear();
    _timer?.cancel();
    ref.read(pokemonFilterProvider.notifier).setQuery('');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Sincroniza el campo de texto cuando se restaura una búsqueda guardada
    // entre sesiones (RF-FIL-04).
    ref.listen<String>(
      pokemonFilterProvider.select((filter) => filter.nameQuery),
      (previous, next) {
        if (_timer?.isActive ?? false) return;
        if (_controller.text.trim() == next) return;
        _controller.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      },
    );

    final activeFilters = activeFilterCount(ref.watch(pokemonFilterProvider));
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: TextField(
        controller: _controller,
        onChanged: _onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Buscar por nombre',
          filled: true,
          fillColor: colorScheme.surfaceContainer,
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: colorScheme.outline),
          ),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (context, value, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (value.text.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    tooltip: 'Limpiar búsqueda',
                    onPressed: _clear,
                  ),
                IconButton(
                  tooltip: 'Filtros',
                  onPressed: () => showPokemonFilterSheet(context),
                  icon: Badge(
                    isLabelVisible: activeFilters > 0,
                    label: Text('$activeFilters'),
                    child: const Icon(Icons.filter_list),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
