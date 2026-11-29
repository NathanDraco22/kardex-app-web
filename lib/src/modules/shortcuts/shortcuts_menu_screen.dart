import 'package:fluentui_system_icons/fluentui_system_icons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kardex_app_front/constants/route_names.dart';
import 'package:kardex_app_front/cubits/app_settings/app_settings_cubit.dart';
import 'package:kardex_app_front/cubits/shortcuts/shortcuts_cubit.dart';
import 'package:kardex_app_front/src/modules/home/data/home_shortcut_resolver.dart';
import 'package:kardex_app_front/widgets/widgets.dart';
import 'package:kardex_business/kardex_business.dart';

class ShortcutsMenuScreen extends StatelessWidget {
  const ShortcutsMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _RootScaffold();
  }
}

class _RootScaffold extends StatelessWidget {
  const _RootScaffold();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Accesos Directos"),
      ),
      body: const _Body(),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    context.watch<AppSettingsCubit>();

    return BlocBuilder<ShortcutsCubit, ShortcutsState>(
      buildWhen: (prev, curr) => prev.isLoading != curr.isLoading || !listEquals(prev.routes, curr.routes),
      builder: (context, state) {
        if (state.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final resolver = HomeShortcutResolver.build(context);
        final hiddenShortcuts = state.shortcuts
            .where((shortcut) => _mustHideShortcut(shortcut, resolver))
            .toList();
        final visibleShortcuts = state.shortcuts
            .where((shortcut) => !_mustHideShortcut(shortcut, resolver))
            .toList();

        if (visibleShortcuts.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  FluentIcons.bookmark_multiple_24_filled,
                  size: 64,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  "Sin accesos directos disponibles",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Mantén presionado un submódulo para agregarlo aquí",
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          );
        }

        return Center(
          child: ReorderableListView(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            buildDefaultDragHandles: false,
            onReorderItem: (oldIndex, newIndex) {
              final list = [...visibleShortcuts];
              final item = list.removeAt(oldIndex);
              list.insert(newIndex, item);
              context.read<ShortcutsCubit>().updateOrder([
                ...list,
                ...hiddenShortcuts,
              ]);
            },
            children: [
              for (int i = 0; i < visibleShortcuts.length; i++)
                _ShortcutTile(
                  key: ValueKey(visibleShortcuts[i].routeName),
                  shortcut: visibleShortcuts[i],
                  index: i,
                  resolver: resolver,
                ),
            ],
          ),
        );
      },
    );
  }
}

bool _mustHideShortcut(
  Shortcut shortcut,
  HomeShortcutResolver resolver,
) {
  if (shortcut.routeName == RouteNames.saleTerminal) {
    return !resolver.canAccess(shortcut.routeName);
  }
  return false;
}

class _ShortcutTile extends StatelessWidget {
  final Shortcut shortcut;
  final int index;
  final HomeShortcutResolver resolver;

  const _ShortcutTile({
    super.key,
    required this.shortcut,
    required this.index,
    required this.resolver,
  });

  @override
  Widget build(BuildContext context) {
    final isAccessible = resolver.canAccess(shortcut.routeName);
    final title = resolver.titleFor(shortcut.routeName);
    final icon = resolver.iconFor(shortcut.routeName);
    final color = resolver.colorFor(shortcut.routeName);

    return GestureDetector(
      onLongPress: () async {
        final renderBox = context.findRenderObject() as RenderBox;
        final offset = renderBox.localToGlobal(Offset.zero);
        final size = renderBox.size;

        final result = await showMenu<String>(
          context: context,
          position: RelativeRect.fromLTRB(
            offset.dx,
            offset.dy + size.height / 2,
            offset.dx + size.width,
            offset.dy + size.height / 2,
          ),
          items: const [
            PopupMenuItem<String>(
              value: 'remove',
              child: Text('Remover de accesos directos'),
            ),
          ],
        );

        if (result == 'remove' && context.mounted) {
          context.read<ShortcutsCubit>().removeShortcut(shortcut.routeName);
        }
      },
      child: Opacity(
        opacity: isAccessible ? 1 : 0.55,
        child: MenuOptionCard(
          title: title,
          icon: icon,
          accentColor: color ?? Colors.indigo.shade400,
          onTap: isAccessible ? () => context.pushNamed(shortcut.routeName) : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isAccessible)
                const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 18,
                    color: Colors.grey,
                  ),
                ),
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(Icons.drag_handle, size: 26, color: Colors.grey),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
