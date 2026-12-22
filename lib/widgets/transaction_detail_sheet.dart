import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/category_item.dart';
import '../models/transaction_item.dart';
import '../theme/spendwise_theme.dart';
import '../utils/formatters.dart';

/// Modal bottom sheet showing full details for a single transaction,
/// including category badge, formatted MYR amount, date, note, optional
/// receipt preview entry, and Edit / Delete actions.
class TransactionDetailSheet extends StatelessWidget {
  final TransactionItem transaction;
  final CategoryItem? category;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onPreviewReceipt;

  const TransactionDetailSheet({
    super.key,
    required this.transaction,
    this.category,
    this.onEdit,
    this.onDelete,
    this.onPreviewReceipt,
  });

  static Future<void> show(
    BuildContext context, {
    required TransactionItem transaction,
    CategoryItem? category,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
    VoidCallback? onPreviewReceipt,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => TransactionDetailSheet(
        transaction: transaction,
        category: category,
        onEdit: onEdit,
        onDelete: onDelete,
        onPreviewReceipt: onPreviewReceipt,
      ),
    );
  }

  Uint8List? _tryDecodeThumb() {
    final raw = transaction.receiptThumbBase64?.trim();
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isIncome = transaction.type == TransactionType.income;
    final catColor = category?.color ?? const Color(CategoryColorPalette.slate);
    final catIcon = category?.icon ?? Icons.category_rounded;
    final catName = category?.name ?? 'Other';
    final amountColor = isIncome
        ? SpendWiseStatus.onTrack.color(context)
        : SpendWiseStatus.overBudget.color(context);
    final thumbBytes = _tryDecodeThumb();

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header amount & category identity
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(catIcon, color: catColor, size: 28),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  SpendWiseFormatters.formatSignedMyr(
                    transaction.amount,
                    transaction.type,
                  ),
                  style: SpendWiseTheme.tabular(
                    theme.textTheme.headlineMedium!.copyWith(
                      fontWeight: FontWeight.w800,
                      color: amountColor,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                _InfoPill(
                  icon: catIcon,
                  label: catName,
                  color: catColor,
                ),
                _InfoPill(
                  icon: isIncome
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  label: transaction.type.label,
                  color: amountColor,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Structured metadata card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: SpendWiseTheme.elevatedCard(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DetailRow(
                    icon: Icons.calendar_today_rounded,
                    label: 'Date',
                    value: SpendWiseFormatters.formatShortDate(transaction.date),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(),
                  ),
                  _DetailRow(
                    icon: Icons.notes_rounded,
                    label: 'Note',
                    value: transaction.note.trim().isNotEmpty
                        ? transaction.note.trim()
                        : 'No note added',
                    isMuted: transaction.note.trim().isEmpty,
                  ),
                  if (transaction.hasReceipt) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(),
                    ),
                    _ReceiptRow(
                      fileName: transaction.receiptFile,
                      thumbBytes: thumbBytes,
                      onPreview: () {
                        Navigator.of(context).pop();
                        if (onPreviewReceipt != null) {
                          onPreviewReceipt!();
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Edit & Delete Actions
            Row(
              children: [
                if (onEdit != null)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onEdit!();
                      },
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: const Text('Edit'),
                    ),
                  ),
                if (onEdit != null && onDelete != null)
                  const SizedBox(width: 12),
                if (onDelete != null)
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: scheme.error,
                        side: BorderSide(
                          color: scheme.error.withValues(alpha: 0.5),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        onDelete!();
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Delete'),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _InfoPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(SpendWiseTheme.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isMuted;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isMuted = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: scheme.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: isMuted ? FontWeight.w400 : FontWeight.w600,
                  color: isMuted ? scheme.onSurfaceVariant : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String? fileName;
  final Uint8List? thumbBytes;
  final VoidCallback onPreview;

  const _ReceiptRow({
    required this.fileName,
    required this.thumbBytes,
    required this.onPreview,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onPreview,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 48,
                height: 48,
                color: scheme.primaryContainer,
                child: thumbBytes != null
                    ? Image.memory(
                        thumbBytes!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.receipt_long_rounded,
                          color: scheme.onPrimaryContainer,
                        ),
                      )
                    : Icon(
                        Icons.receipt_long_rounded,
                        color: scheme.onPrimaryContainer,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Receipt Attached',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    fileName ?? 'Compact cloud thumbnail',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onPreview,
              child: const Text('View'),
            ),
          ],
        ),
      ),
    );
  }
}
