import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/session/shared_filters.dart';
import '../../models/finance.dart';

/// Seções do app, na mesma ordem do menu do web.
enum AppSection {
  dashboard('Dashboard', LucideIcons.house),
  finance('Finanças', LucideIcons.wallet),
  settlement('Acertos', LucideIcons.handCoins),
  category('Categorias', LucideIcons.tags, adminOnly: true),
  member('Membros', LucideIcons.users, adminOnly: true),
  invitation('Convites', LucideIcons.mail, adminOnly: true),
  family('Famílias', LucideIcons.usersRound);

  const AppSection(this.label, this.icon, {this.adminOnly = false});

  final String label;
  final IconData icon;

  /// Exige responsável ou administrador (o backend também protege).
  final bool adminOnly;
}

/// Troca de seção; [entryType] escolhe a aba ao abrir Finanças e [month] (`AAAA-MM`) e [payTo] abrem
/// o mês do acerto e o pagamento já preenchido.
typedef NavigateCallback = void Function(AppSection section, {EntryType? entryType, String? month, int? payTo});

/// Permite que as telas troquem de seção (ex.: "Ver todas" no dashboard).
class ShellScope extends InheritedWidget {
  const ShellScope({
    super.key,
    required this.current,
    required this.navigate,
    required this.filters,
    required super.child,
  });

  final AppSection current;
  final NavigateCallback navigate;
  final SharedFilters filters;

  static ShellScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ShellScope>()!;

  static ShellScope read(BuildContext context) => context.getInheritedWidgetOfExactType<ShellScope>()!;

  @override
  bool updateShouldNotify(ShellScope oldWidget) => oldWidget.current != current;
}
