import 'package:aqdy/features/settings/l10n/generated/settings_l10n_extension.dart';
import 'package:aqdy/features/settings/presentation/widgets/payment_method_modal.dart';
import 'package:aqdy/shared/widgets/section_card.dart';
import 'package:material_ui/material_ui.dart';

/// Payment methods section with the "Add payment method" row.
class BillingSection extends StatelessWidget {
  const BillingSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.settingsL10n;
    final colors = Theme.of(context).colorScheme;

    return SectionCard(
      title: l10n.billingTitle,
      icon: Icons.credit_card_outlined,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.add_card_outlined, color: colors.onSurfaceVariant),
        title: Text(l10n.addPaymentMethod),
        trailing: Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        onTap: () => showPaymentMethodModal(context),
      ),
    );
  }
}
