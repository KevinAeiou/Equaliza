import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/network/api_exception.dart';
import '../../core/session/app_scope.dart';
import '../../core/session/shared_filters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/period.dart';
import '../../core/widgets/basics.dart';
import '../../core/widgets/error_view.dart';
import '../../core/widgets/overlays.dart';
import '../../core/widgets/period_filters.dart';
import '../../models/dashboard.dart';
import '../../models/finance.dart';
import '../category/category_service.dart';
import '../dashboard/dashboard_service.dart';
import '../recurring/recurring_screen.dart';
import '../shell/app_section.dart';
import 'finance_form_sheet.dart';
import 'finance_service.dart';

const _tabular = [FontFeature.tabularFigures()];

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key, this.initialType = EntryType.expense});

  final EntryType initialType;

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  late EntryType _type = widget.initialType;
  List<Category> _categories = [];
  List<FinanceMember> _members = [];
  List<FinanceEntry>? _entries;
  DashboardSummary? _summary;
  ApiException? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadMembers();
    if (_shared.value.categories.isEmpty) _load();
  }

  SharedFilters get _shared => ShellScope.read(context).filters;

  Set<int> get _typeCategoryIds => {for (final category in _typeCategories) category.id};

  PeriodFilters get _filters {
    final shared = _shared.value;

    if (_categories.isEmpty) return shared;

    final ids = _typeCategoryIds;

    return shared.copyWith(categories: shared.categories.where(ids.contains).toList());
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await CategoryService.list();
      if (mounted) setState(() => _categories = categories);
    } catch (_) {
      // O formulário e os filtros mostram a lista vazia.
    } finally {
      if (mounted && _shared.value.categories.isNotEmpty) _load();
    }
  }

  Future<void> _loadMembers() async {
    try {
      final members = await FinanceService.members();
      if (mounted) setState(() => _members = members);
    } catch (_) {
      // O filtro de membros mostra a lista vazia.
    }
  }

  Future<void> _load() async {
    final request = ++_request;
    final type = _type;
    final filters = _filters;

    setState(() => _error = null);

    try {
      final results = await Future.wait([
        FinanceService.list(type, filters),
        DashboardService.summary(filters),
      ]);

      if (!mounted || request != _request) return;

      setState(() {
        _entries = results[0] as List<FinanceEntry>;
        _summary = results[1] as DashboardSummary;
      });
    } on ApiException catch (error) {
      if (mounted && request == _request) setState(() => _error = error);
    }
  }

  void _apply({EntryType? type, PeriodFilters? filters}) {
    setState(() {
      if (type != null && type != _type) _type = type;

      if (filters != null) {
        final others = _categories.isEmpty
            ? const <int>[]
            : _shared.value.categories.where((id) => !_typeCategoryIds.contains(id));

        _shared.value = filters.copyWith(categories: [...others, ...filters.categories]);
      }

      _entries = null;
    });

    _load();
  }

  List<Category> get _typeCategories => _categories.where((category) => category.type == _type).toList();

  Future<void> _openFilters() async {
    final result = await pushPanel<PeriodFilters>(
      context,
      (_) => PeriodFilterPanel(
        title: 'Filtrar ${_type.plural.toLowerCase()}',
        description: 'Escolha o período, as categorias e os membros das ${_type.plural.toLowerCase()} exibidas.',
        initial: _filters,
        groups: [CategoryGroup(null, _typeCategories)],
        emptyMessage: 'Nenhuma categoria de ${_type.plural.toLowerCase()} cadastrada.',
        members: _members,
      ),
    );

    if (result != null) _apply(filters: result);
  }

  Future<void> _openForm([FinanceEntry? entry]) async {
    final result = await showFormSheet<FinanceResult>(
      context,
      (_) => FinanceFormSheet(
        type: _type,
        categories: _typeCategories,
        entry: entry,
        initialDate: _filters.period.from,
      ),
    );

    if (!mounted) return;

    if (result == FinanceResult.saved) _load();
    if (result == FinanceResult.delete && entry != null) _delete(entry);
  }

  Future<void> _export(String exportFormat) async {
    try {
      await FinanceService.export(_type, _filters, exportFormat);
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  Future<void> _delete(FinanceEntry entry) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Excluir ${_type.singular}?',
      description: 'A ${_type.singular} "${entry.title}" de ${formatCurrency(entry.amount)} será excluída. '
          'Essa ação não pode ser desfeita.',
      confirmLabel: 'Excluir',
    );

    if (!confirmed || !mounted) return;

    try {
      await FinanceService.delete(_type, entry.id);
      if (!mounted) return;
      showMessage(context, '${capitalize(_type.singular)} excluída.');
      _load();
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null && _entries == null) {
      return ErrorView.failure(onRetry: _load, note: _error!.message);
    }

    final names = {for (final category in _categories) category.id: category.name};
    final memberNames = {for (final member in _members) member.id: member.name};

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
        children: [
          const ScreenHeader(title: 'Finanças', subtitle: 'Gerencie as despesas e receitas da família.'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: PeriodNavigator(filters: _filters, onChanged: (filters) => _apply(filters: filters))),
              const SizedBox(width: 8),
              FilterIconButton(activeCount: _filters.categories.length + _filters.members.length, onPressed: _openFilters),
              PopupMenuButton<String>(
                tooltip: 'Exportar',
                icon: const Icon(LucideIcons.download),
                onSelected: _export,
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'csv', child: Text('Planilha (CSV)')),
                  PopupMenuItem(value: 'pdf', child: Text('Documento (PDF)')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => _openForm(),
            icon: const Icon(LucideIcons.plus, size: 16),
            label: Text('Nova ${_type.singular}'),
          ),
          if (_filters.categories.isNotEmpty || _filters.members.isNotEmpty) ...[
            const SizedBox(height: 16),
            ActiveFilterChips(
              filters: [
                for (final id in _filters.categories)
                  ActiveFilter(
                    names[id] ?? 'Categoria',
                    () => _apply(filters: _filters.copyWith(categories: [..._filters.categories]..remove(id))),
                  ),
                for (final id in _filters.members)
                  ActiveFilter(
                    memberNames[id] ?? 'Membro',
                    () => _apply(filters: _filters.copyWith(members: [..._filters.members]..remove(id))),
                  ),
              ],
              onClear: () => _apply(filters: _filters.copyWith(categories: [], members: [])),
            ),
          ],
          const SizedBox(height: 16),
          const _RecurringLink(),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final (index, type) in [EntryType.income, EntryType.expense].indexed) ...[
                if (index > 0) const SizedBox(width: 12),
                Expanded(
                  child: _TypeTab(
                    type: type,
                    selected: type == _type,
                    total: _summary == null
                        ? null
                        : type == EntryType.expense
                            ? _summary!.expense
                            : _summary!.income,
                    onTap: () => _apply(type: type),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          _EntryList(
            type: _type,
            entries: _entries,
            currentUserId: AppScope.of(context).session.user.id,
            onEdit: _openForm,
          ),
        ],
      ),
    );
  }
}

class _RecurringLink extends StatelessWidget {
  const _RecurringLink();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colors.border),
        ),
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RecurringScreen())),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                IconBadge(icon: LucideIcons.repeat, background: colors.incomeSoft, foreground: colors.income),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Recorrentes', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      Text(
                        'Lançamentos que se repetem automaticamente',
                        style: TextStyle(fontSize: 12, color: colors.mutedForeground),
                      ),
                    ],
                  ),
                ),
                Icon(LucideIcons.chevronRight, size: 16, color: colors.mutedForeground),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  const _TypeTab({required this.type, required this.selected, required this.total, required this.onTap});

  final EntryType type;
  final bool selected;
  final double? total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? AppColors.primary : colors.border, width: selected ? 2 : 1),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type.plural,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: colors.mutedForeground),
                ),
                const SizedBox(height: 2),
                total == null
                    ? const Padding(padding: EdgeInsets.symmetric(vertical: 4), child: Skeleton(height: 20, width: 96))
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          formatCurrency(total!),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, fontFeatures: _tabular),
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

class _EntryList extends StatelessWidget {
  const _EntryList({
    required this.type,
    required this.entries,
    required this.currentUserId,
    required this.onEdit,
  });

  final EntryType type;
  final List<FinanceEntry>? entries;
  final int currentUserId;
  final ValueChanged<FinanceEntry> onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final items = entries;
    final total = items?.fold<double>(0, (sum, entry) => sum + entry.amount) ?? 0;
    final income = type == EntryType.income;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 40,
            padding: const EdgeInsets.only(left: 12, right: 44),
            child: Row(
              children: [
                Expanded(child: Text('Movimentação', style: TextStyle(fontSize: 14, color: colors.mutedForeground))),
                Text('Valor', style: TextStyle(fontSize: 14, color: colors.mutedForeground)),
              ],
            ),
          ),
          if (items == null)
            for (var index = 0; index < 4; index++) ...[
              const RowDivider(),
              const Padding(padding: EdgeInsets.all(12), child: Skeleton(height: 40)),
            ],
          if (items != null && items.isEmpty) ...[
            const RowDivider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
              child: Text(
                'Nenhuma ${type.singular} no período.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: colors.mutedForeground),
              ),
            ),
          ],
          for (final entry in items ?? const <FinanceEntry>[]) ...[
            const RowDivider(),
            Material(
              color: Colors.transparent,
              child: InkWell(
                // Tocar no item equivale a Ações → Editar; só quem registrou pode editar.
                onTap: entry.createdBy?.id == currentUserId ? () => onEdit(entry) : null,
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, top: 10, bottom: 10),
                  child: Row(
                    children: [
                      EntryIcon(type: type),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    entry.title,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${income ? '+' : '−'}${formatCurrency(entry.amount)}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: _tabular,
                                    color: income ? colors.income : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                entry.hasDescription ? entry.category.name : 'Sem observação',
                                formatDayMonthYear(entry.date),
                                if (entry.createdBy != null)
                                  entry.createdBy!.id == currentUserId ? 'Você' : getFirstName(entry.createdBy!.name),
                              ].join(' · '),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: colors.mutedForeground),
                            ),
                          ],
                        ),
                      ),
                      // Só quem registrou pode alterar ou remover (no formulário); o backend também bloqueia.
                      if (entry.createdBy?.id == currentUserId)
                        const SizedBox(width: 44)
                      else
                        const LockIndicator(reason: 'Apenas quem registrou pode editar ou excluir'),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (items != null && items.isNotEmpty) ...[
            const RowDivider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${items.length} ${items.length == 1 ? type.singular : '${type.singular}s'}',
                      style: TextStyle(fontSize: 14, color: colors.mutedForeground),
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      text: 'Total ',
                      children: [
                        TextSpan(
                          text: formatCurrency(total),
                          style: TextStyle(fontWeight: FontWeight.w600, color: colors.foreground),
                        ),
                      ],
                    ),
                    style: TextStyle(fontSize: 14, color: colors.mutedForeground, fontFeatures: _tabular),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
