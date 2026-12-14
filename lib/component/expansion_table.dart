import 'package:material_ui/material_ui.dart';

import '../helper/app_localizations_delegate.dart';
import '../helper/density_spacing.dart';
import '../helper/format_data.dart';
import '../helper/scroll_reveal.dart';
import '../helper/url_safety.dart';
import '../serialized/table_data.dart';

/// Builds a hierarchical table from [TableData] with expandable child rows.
///
/// The widget preserves a [DataTable]-style presentation while letting nested
/// datasets appear inline beneath their parent rows. Reusing the parent header
/// definition keeps widths stable across expansion levels so deeply nested data
/// remains readable.
class ExpansionTable extends StatefulWidget {
  /// Creates an [ExpansionTable] for the provided [data].
  ///
  /// The assertion requires a non-empty header whenever [data] is not `null`
  /// so the widget can derive consistent column widths before rendering nested
  /// descendants.
  ExpansionTable({
    super.key,
    required this.data,
    this.headingRowHeight,
    this.headingTextStyle,
    this.decoration,
    this.dataRowColor,
    this.dataFooterColor,
    this.dataRowHeight,
    this.dataTextStyle,
    this.headingRowColor,
    this.horizontalMargin,
    this.columnSpacing,
    this.dividerThickness,
    this.border,
    this.columnWidth,
    this.controller,
  }) : assert(data == null || data.header!.isNotEmpty);

  /// Stores the hierarchical table model rendered by this widget.
  ///
  /// Accepting `null` lets callers defer rendering until data is available,
  /// which avoids building placeholder table structure with incomplete columns.
  final TableData? data;

  /// Stores the decoration applied around the rendered table.
  ///
  /// Passing a [Decoration] allows callers to align the table with surrounding
  /// layout chrome without changing the row-building logic.
  ///
  /// {@macro flutter.material.dataTable.decoration}
  final Decoration? decoration;

  /// Stores the color used for footer rows.
  ///
  /// A dedicated footer color helps summary rows remain visually distinct from
  /// regular data rows when totals or aggregate values are displayed.
  ///
  /// {@macro flutter.material.dataTable.dataRowColor}
  /// {@macro flutter.material.DataTable.dataRowColor}
  final Color? dataFooterColor;

  /// Stores the base color used for standard data rows.
  ///
  /// The value is combined with alternating opacity so long tables are easier
  /// to scan without introducing separate row widgets or theme variants.
  ///
  /// {@macro flutter.material.dataTable.dataRowColor}
  /// {@macro flutter.material.DataTable.dataRowColor}
  final Color? dataRowColor;

  /// Stores the minimum height applied to each data row.
  ///
  /// Allowing callers to override row height helps dense and spacious table
  /// layouts share the same rendering logic.
  ///
  /// {@macro flutter.material.dataTable.dataRowHeight}
  final double? dataRowHeight;

  /// Stores the text style used for data cells.
  ///
  /// Overriding the default text style helps nested content match the visual
  /// hierarchy of the host screen without reformatting individual cells.
  ///
  /// {@macro flutter.material.dataTable.dataTextStyle}
  final TextStyle? dataTextStyle;

  /// Stores the color used for the heading row.
  ///
  /// A custom heading color can reinforce table grouping and keep the root
  /// header visually anchored above expandable content.
  ///
  /// {@macro flutter.material.dataTable.headingRowColor}
  /// {@macro flutter.material.DataTable.headingRowColor}
  final Color? headingRowColor;

  /// Stores the height used for the heading row.
  ///
  /// Customizing the heading height helps the widget fit compact tool panels or
  /// larger dashboard layouts while keeping column labels aligned.
  ///
  /// {@macro flutter.material.dataTable.headingRowHeight}
  final double? headingRowHeight;

  /// Stores the text style used for heading labels.
  ///
  /// A separate heading style keeps column titles legible and visually distinct
  /// from cell content across different themes.
  ///
  /// {@macro flutter.material.dataTable.headingTextStyle}
  final TextStyle? headingTextStyle;

  /// Stores the horizontal margin applied around each row.
  ///
  /// Matching [DataTable] margin behavior makes the widget easier to drop into
  /// existing table layouts without unexpected spacing differences.
  ///
  /// {@macro flutter.material.dataTable.horizontalMargin}
  final double? horizontalMargin;

  /// Stores the spacing inserted between adjacent columns.
  ///
  /// When the value is `null`, [DataTableThemeData.columnSpacing] is used and
  /// falls back to `56.0` so the table continues to follow Material spacing
  /// expectations.
  ///
  /// {@macro flutter.material.dataTable.columnSpacing}
  final double? columnSpacing;

  /// Stores the thickness used for row dividers.
  ///
  /// Exposing divider thickness lets callers balance separation and density in
  /// wide tables that may contain many expandable levels.
  ///
  /// {@macro flutter.material.dataTable.dividerThickness}
  final double? dividerThickness;

  /// Stores the border painted around each cell.
  ///
  /// Providing a [TableBorder] makes it possible to emphasize boundaries for
  /// reporting-style tables without altering row composition.
  final TableBorder? border;

  /// Overrides the fixed width of every column, in logical pixels.
  ///
  /// Defaults to `null`, which keeps the built-in 300 px columns. A narrower
  /// value lets a table fit a compact surface such as a 360 px chat column
  /// without horizontal scrolling.
  final double? columnWidth;

  /// Optional handle used to reveal rows and columns.
  ///
  /// See [RevealController]. Nested tables inherit it automatically.
  final RevealController? controller;

  /// Creates the mutable state for [ExpansionTable].
  ///
  /// Using a dedicated [_ExpansionTableState] preserves expansion toggles while
  /// rows rebuild in response to user interaction.
  @override
  State<ExpansionTable> createState() => _ExpansionTableState();
}

/// Reveals rows and columns of an [ExpansionTable].
///
/// Pass one instance to [ExpansionTable.controller] and call
/// [RevealController.reveal] with a [TableRowData], a row index, or a
/// [RevealTarget] wrapping one of those plus a [RevealTarget.column]. Calls
/// return `false` while no table is attached.
class _ExpansionTableRevealHandler implements RevealHandler {
  _ExpansionTableRevealHandler(this._state);

  final _ExpansionTableState _state;

  @override
  Future<bool> revealTarget(Object target, double alignment) async {
    if (target is RevealTarget) {
      final inner = target.target;
      if (inner == null) {
        final column = target.column;
        return column == null ? false : _state._revealColumn(column);
      }
      if (inner is TableRowData) {
        return _state._revealRow(inner, target.column, alignment);
      }
      if (inner is int) {
        return _state._revealRowAt(inner, target.column, alignment);
      }
      return false;
    }
    if (target is TableRowData) {
      return _state._revealRow(target, null, alignment);
    }
    if (target is int) return _state._revealRowAt(target, null, alignment);
    return false;
  }
}

/// Stores the fixed width assigned to each column.
///
/// Sharing one top-level width keeps parent and child tables visually aligned
/// after expansion, which avoids jitter when nested rows appear.
double _widthColumn = 350;

/// Manages recursive row rendering for [ExpansionTable].
///
/// Keeping the expansion behavior in state allows the widget to toggle nested
/// tables in place without requiring external controllers.
class _ExpansionTableState extends State<ExpansionTable> {
  /// Controls horizontal scrolling for the root table.
  ///
  /// Created once and disposed with the state so the controller is not
  /// reallocated (and leaked) on every [build] pass.
  final ScrollController _controllerHorizontal = ScrollController();

  /// Bridges [ExpansionTable.controller] to this state.
  late final _ExpansionTableRevealHandler _revealHandler =
      _ExpansionTableRevealHandler(this);

  /// Registers the root table with [ExpansionTable.controller].
  @override
  void initState() {
    super.initState();
    if ((widget.data?.level ?? 0) == 0) {
      widget.controller?.attach(_revealHandler);
    }
  }

  @override
  void didUpdateWidget(covariant ExpansionTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.detach(_revealHandler);
      if ((widget.data?.level ?? 0) == 0) {
        widget.controller?.attach(_revealHandler);
      }
    }
  }

  /// Returns the ancestors (outermost first) of [row] in [data], or `null`.
  List<TableRowData>? _ancestorsOf(TableData data, TableRowData row) {
    for (final candidate in data.rows) {
      if (identical(candidate, row)) return [];
      final child = candidate.child;
      if (child == null) continue;
      final path = _ancestorsOf(child, row);
      if (path != null) return [candidate, ...path];
    }
    return null;
  }

  /// Width of one column, shared with the layout code.
  double get _columnWidth => widget.columnWidth ?? 300;

  /// Implements [RevealController.reveal] for a [TableRowData] or row index.
  Future<bool> _revealRow(
    TableRowData row,
    int? column,
    double alignment,
  ) async {
    final data = widget.data;
    final controller = widget.controller;
    if (data == null || controller == null) return false;
    final ancestors = _ancestorsOf(data, row);
    if (ancestors == null) return false;
    if (ancestors.any((ancestor) => !ancestor.active)) {
      for (final ancestor in ancestors) {
        ancestor.active = true;
      }
      if (mounted) setState(() {});
    }
    await WidgetsBinding.instance.endOfFrame;
    // Publish the single-slot key so the target row is wrapped in a keyed
    // subtree on the next build, then reveal it.
    controller.setRevealSlot(row);
    if (mounted) setState(() {});
    await WidgetsBinding.instance.endOfFrame;
    final context = controller.revealKey.currentContext;
    if (!mounted || context == null || !context.mounted) {
      controller.clearRevealSlot();
      if (mounted) setState(() {});
      return false;
    }
    try {
      final revealed = await ScrollReveal.reveal(
        context,
        alignment: alignment,
      );
      if (column != null) await _revealColumn(column);
      return revealed;
    } finally {
      controller.clearRevealSlot();
      if (mounted) setState(() {});
    }
  }

  /// Reveals the root row at [index]. See [_revealRow].
  Future<bool> _revealRowAt(int index, int? column, double alignment) async {
    final rows = widget.data?.rows;
    if (rows == null || index < 0 || index >= rows.length) return false;
    return _revealRow(rows[index], column, alignment);
  }

  /// Implements the column part of [RevealController.reveal].
  Future<bool> _revealColumn(int index) async {
    final count = widget.data?.header?.length ?? 0;
    if (index < 0 || index >= count || !_controllerHorizontal.hasClients) {
      return false;
    }
    final position = _controllerHorizontal.position;
    final left = index * _columnWidth;
    final visibleStart = position.pixels;
    final visibleEnd = visibleStart + position.viewportDimension;
    if (left >= visibleStart && left + _columnWidth <= visibleEnd) return true;
    final target = left
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _controllerHorizontal.jumpTo(target);
    } else {
      await _controllerHorizontal.animateTo(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    }
    return true;
  }

  /// Releases the horizontal scroll controller when the widget is removed.
  @override
  void dispose() {
    widget.controller?.detach(_revealHandler);
    _controllerHorizontal.dispose();
    super.dispose();
  }

  /// Builds the current table level for the given [BuildContext].
  ///
  /// Root tables render headers and horizontal scrolling, while nested tables
  /// return only their rows so expanded content can appear directly beneath the
  /// parent row that revealed it.
  @override
  Widget build(BuildContext context) {
    if (widget.data == null) return const SizedBox();
    TableData data = widget.data!;
    final theme = Theme.of(context);
    final locales = AppLocalizations.of(context);
    final density = DensitySpacing.of(context);
    Set<WidgetState> states = <WidgetState>{};
    final BorderSide borderSide = Divider.createBorderSide(
      context,
      width:
          widget.dividerThickness ?? theme.dataTableTheme.dividerThickness ?? 1,
    );
    final List<TableColumnWidth> tableColumns = List<TableColumnWidth>.filled(
      data.header!.length,
      FixedColumnWidth(widget.columnWidth ?? 300.0),
    );
    final Map<int, TableColumnWidth> tableColumnWidths = tableColumns.asMap();
    final double effectiveHorizontalMargin =
        widget.horizontalMargin ?? theme.dataTableTheme.horizontalMargin ?? 0;
    final double effectiveColumnSpacing =
        widget.columnSpacing ?? theme.dataTableTheme.columnSpacing ?? 56;
    final double cellHorizontalPadding = effectiveColumnSpacing / 2;

    List<Widget> columnsList = List.generate(data.header!.length, (index) {
      final column = data.header![index];
      return ClipRect(
        clipBehavior: Clip.antiAlias,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: widget.columnWidth ?? _widthColumn,
            minWidth: widget.columnWidth ?? _widthColumn,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: EdgeInsets.only(
                left: cellHorizontalPadding,
                right: cellHorizontalPadding,
              ),
              // Marks this cell as a column header for assistive technology.
              child: Semantics(
                header: true,
                child: Text(
                  column.value,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ),
          ),
        ),
      );
    });

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        /// Builds the widgets for a single row and any expanded descendants.
        ///
        /// The helper applies per-column formatting, renders hierarchical
        /// indentation in the first cell, and recursively inserts child tables
        /// when the row is expanded.
        Widget getRows({
          required TableRowData row,
          int rowIndex = 0,
          bool isFooter = false,
        }) {
          List<Widget> cellsBase = List.generate(row.cells.length, (index) {
            dynamic cellValue = row.cells[index];
            final columnData = data.header![index];
            Widget baseCell = Container();
            if (cellValue == null) {
              baseCell = const Text('-');
            } else {
              switch (columnData.type) {
                case TableDataType.string:
                  baseCell = Text(cellValue.toString());
                  break;
                case TableDataType.currency:
                  baseCell = Text(
                    FormatData.currencyFormat().format(
                      num.parse(cellValue.toString()),
                    ),
                  );
                  break;
                case TableDataType.number:
                  baseCell = Text(
                    FormatData.numberClearFormat().format(
                      num.parse(cellValue.toString()),
                    ),
                  );
                  break;
                case TableDataType.decimal:
                  baseCell = Text(
                    FormatData.numberFormat().format(
                      num.parse(cellValue.toString()),
                    ),
                  );
                  break;
                case TableDataType.path:
                  baseCell = TextButton(
                    onPressed: () {
                      Navigator.of(context).pushNamed(cellValue);
                    },
                    child: const Text('open'),
                  );
                  break;
                case TableDataType.link:
                  baseCell = TextButton(
                    onPressed: UrlSafety.isSafe(cellValue)
                        ? () async {
                            await UrlSafety.launch(cellValue);
                          }
                        : null,
                    child: const Text('open'),
                  );
                  break;
                default:
                  baseCell = Text(cellValue.toString());
              }
            }
            if (index == 0) {
              double childLeftSpace = 0;
              childLeftSpace = (data.level.toDouble()) * 16;
              // Meets the minimum 48x48 logical-pixel tap target for the
              // expand/collapse control.
              double iconContentSize = 48;
              childLeftSpace += iconContentSize;
              baseCell = MergeSemantics(
                child: Row(
                  children: [
                    SizedBox(
                      width: childLeftSpace,
                      child: row.child != null
                          ? IconButton(
                              constraints: BoxConstraints(
                                minHeight: iconContentSize,
                                minWidth: iconContentSize,
                              ),
                              splashRadius: 16,
                              tooltip: row.active
                                  ? locales.get('label--collapse-row')
                                  : locales.get('label--expand-row'),
                              onPressed: () {
                                if (row.active) {
                                  row.child?.rows
                                      .where((element) => element.active)
                                      .forEach((e) => e.active = false);
                                }
                                row.active = !row.active;
                                if (mounted) setState(() {});
                              },
                              icon: Icon(
                                row.active
                                    ? Icons.arrow_drop_down
                                    : Icons.arrow_right,
                              ),
                            )
                          : null,
                    ),
                    Expanded(
                      child: ClipRect(
                        clipBehavior: Clip.antiAlias,
                        child: baseCell,
                      ),
                    ),
                  ],
                ),
              );
            }
            return Container(
              decoration: BoxDecoration(
                border: Border(
                  top: widget.border?.top ?? BorderSide.none,
                  right: widget.border?.right ?? BorderSide.none,
                  bottom: widget.border?.bottom ?? BorderSide.none,
                  left: widget.border?.left ?? BorderSide.none,
                ),
              ),
              child: ClipRect(
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: widget.columnWidth ?? _widthColumn,
                    minWidth: widget.columnWidth ?? _widthColumn,
                    minHeight:
                        widget.dataRowHeight ??
                        theme.dataTableTheme.dataRowMinHeight ??
                        30,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: EdgeInsets.only(
                        left: cellHorizontalPadding,
                        right: cellHorizontalPadding,
                      ),
                      child: baseCell,
                    ),
                  ),
                ),
              ),
            );
          });
          final Border border = Border(top: borderSide);
          List<Widget> content = [];
          bool rowDarker = rowIndex.isEven;
          if (data.level.isEven) rowDarker = !rowDarker;
          double rowOpacity = 0;
          rowOpacity = rowDarker ? 0.02 : 0;
          Color dataRowColor =
              widget.dataRowColor ??
              theme.dataTableTheme.dataRowColor?.resolve(states) ??
              Colors.transparent;
          dataRowColor = dataRowColor.withValues(alpha: rowOpacity);
          Color rowColor = !isFooter
              ? dataRowColor
              : widget.dataFooterColor ?? Colors.transparent;
          Widget rowWidget = Material(
            textStyle:
                widget.dataTextStyle ?? theme.dataTableTheme.dataTextStyle,
            color: rowColor,
            child: Container(
              constraints: BoxConstraints(
                minHeight:
                    widget.dataRowHeight ??
                    theme.dataTableTheme.dataRowMinHeight ??
                    30,
              ),
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: tableColumnWidths,
                children: [TableRow(children: cellsBase)],
              ),
            ),
          );
          content.add(rowWidget);
          if (row.child != null && row.active) {
            row.child!.active = false;
            row.child!.level = (data.level) + 1;
            row.child!.header = data.header;
            content.add(
              ExpansionTable(
                data: row.child!,
                columnWidth: widget.columnWidth,
                controller: widget.controller,
              ),
            );
            content.add(SizedBox(height: density.gap(32)));
          }
          final rowContainer = Container(
            decoration: BoxDecoration(border: border),
            child: Flex(direction: Axis.vertical, children: content),
          );
          final controller = widget.controller;
          if (isFooter || controller == null || !controller.isRevealTarget(row)) {
            return rowContainer;
          }
          return KeyedSubtree(
            key: controller.revealKey,
            child: rowContainer,
          );
        }

        List<Widget> rowsList = List.generate(
          data.rows.length,
          (index) => getRows(row: data.rows[index], rowIndex: index),
        );
        if (data.footer != null && data.footer!.isNotEmpty) {
          TableRowData footer = TableRowData(cells: data.footer!);
          rowsList.add(getRows(row: footer, isFooter: true));
        }
        Widget rows = Flex(direction: Axis.vertical, children: rowsList);
        double headingRowHeight =
            widget.headingRowHeight ??
            theme.dataTableTheme.headingRowHeight ??
            56;
        Widget columns = Material(
          elevation: 0,
          shape: Border(
            bottom: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          textStyle:
              widget.headingTextStyle ?? theme.dataTableTheme.headingTextStyle,
          color:
              widget.headingRowColor ??
              theme.dataTableTheme.headingRowColor?.resolve(states),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: effectiveHorizontalMargin,
            ),
            alignment: Alignment.center,
            // A minimum rather than a fixed height lets the heading grow at
            // larger OS text-scale factors instead of clipping column labels.
            constraints: BoxConstraints(minHeight: headingRowHeight),
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              columnWidths: tableColumnWidths,
              children: [TableRow(children: columnsList)],
            ),
          ),
        );
        if (data.level > 0) {
          return rows;
        }
        return Scrollbar(
          thumbVisibility: true,
          interactive: true,
          trackVisibility: true,
          controller: _controllerHorizontal,
          child: SingleChildScrollView(
            controller: _controllerHorizontal,
            scrollDirection: Axis.horizontal,
            primary: false,
            child: Flex(
              direction: Axis.vertical,
              children: [columns, ...rowsList],
            ),
          ),
        );
      },
    );
  }
}
