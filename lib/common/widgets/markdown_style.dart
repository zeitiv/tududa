import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

/// A [MarkdownStyleSheet] built from the `material_ui` theme.
///
/// `flutter_markdown_plus` still takes the legacy in-framework `ThemeData` in
/// `MarkdownStyleSheet.fromTheme`, so the sheet is assembled from plain text
/// styles and colors instead (those types are shared by both libraries).
MarkdownStyleSheet markdownStyleSheet(ThemeData theme, {TextStyle? body}) {
  final text = theme.textTheme;
  final scheme = theme.colorScheme;
  final p = body ?? text.bodyMedium;
  return MarkdownStyleSheet(
    a: TextStyle(color: scheme.primary, decoration: TextDecoration.underline),
    p: p,
    pPadding: EdgeInsets.zero,
    code: text.bodyMedium?.copyWith(
      fontFamily: 'monospace',
      backgroundColor: scheme.surfaceContainerHighest,
      fontSize: (text.bodyMedium?.fontSize ?? 14) * 0.9,
    ),
    h1: text.headlineSmall,
    h2: text.titleLarge,
    h3: text.titleMedium,
    h4: text.titleSmall,
    h5: text.titleSmall,
    h6: text.labelLarge,
    em: const TextStyle(fontStyle: FontStyle.italic),
    strong: const TextStyle(fontWeight: FontWeight.bold),
    del: const TextStyle(decoration: TextDecoration.lineThrough),
    blockquote: p?.copyWith(color: scheme.onSurfaceVariant),
    blockquotePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    blockquoteDecoration: BoxDecoration(
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(8),
    ),
    listBullet: p,
    checkbox: p?.copyWith(color: scheme.primary),
    tableHead: const TextStyle(fontWeight: FontWeight.w600),
    tableBody: p,
    tableBorder: TableBorder.all(color: scheme.outlineVariant),
    codeblockPadding: const EdgeInsets.all(12),
    codeblockDecoration: BoxDecoration(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
    ),
    horizontalRuleDecoration: BoxDecoration(
      border: Border(top: BorderSide(color: scheme.outlineVariant)),
    ),
  );
}
