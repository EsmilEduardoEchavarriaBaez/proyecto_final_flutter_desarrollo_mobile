import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_outage_simulator.dart';

class OutageSimulationSwitch extends ConsumerWidget {
  const OutageSimulationSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDown = ref.watch(apiOutageSimulatorProvider);

    return SwitchListTile(
      title: const Text('Simular API caída (depuración)'),
      subtitle: const Text('La red sigue activa, pero PokeAPI no responde.'),
      value: isDown,
      onChanged: (value) =>
          ref.read(apiOutageSimulatorProvider.notifier).setDown(value),
    );
  }
}
