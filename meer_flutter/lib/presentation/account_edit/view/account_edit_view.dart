import 'package:flutter/material.dart';
import 'package:meer_client/meer_client.dart';

/// شاشة تعديل معلومات الحساب: البيانات الشخصية وطرق تسجيل الدخول.
///
/// العرض فقط — الحالة ومنطق الأحداث في [AccountEditBloc]، والحقول
/// النصية يملكها [AccountEditScreen].
class AccountEditView extends StatelessWidget {
  const AccountEditView({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.addressController,
    required this.profile,
    required this.authMethods,
    required this.hasCoordinates,
    required this.isSaving,
    required this.isLocating,
    required this.isLinkingGoogle,
    required this.onSave,
    required this.onUseCurrentLocation,
    required this.onClearLocation,
    required this.onLinkGoogle,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController addressController;

  /// الملف الحالي لعرض معلومات القراءة فقط (مثل رقم الهاتف).
  final MeerUserProfile profile;
  final LinkedAuthMethods authMethods;

  /// هل تم تحديد إحداثيات الموقع (من الملف أو من «موقعي الحالي»)؟
  final bool hasCoordinates;

  final bool isSaving;
  final bool isLocating;
  final bool isLinkingGoogle;

  final VoidCallback onSave;
  final VoidCallback onUseCurrentLocation;
  final VoidCallback onClearLocation;
  final VoidCallback onLinkGoogle;

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'الاسم الكامل مطلوب.';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = isSaving || isLocating || isLinkingGoogle;

    return Form(
      key: formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _AccountEditSection(
            icon: Icons.person_outline,
            title: 'البيانات الشخصية',
            description: 'اسمك وعنوان التوصيل وموقعك الحالي.',
            child: Column(
              children: [
                TextFormField(
                  controller: nameController,
                  enabled: !isBusy,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'الاسم الكامل',
                    prefixIcon: Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: _validateName,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: addressController,
                  enabled: !isBusy,
                  maxLines: 2,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'عنوان التوصيل (اختياري)',
                    hintText: 'الحي، الشارع، أقرب معلم',
                    helperText:
                        'يمكنك حفظ عنوانك دون تحديد الموقع على الخريطة.',
                    prefixIcon: Icon(Icons.home_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: isBusy ? null : onUseCurrentLocation,
                      icon: isLocating
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.my_location_outlined),
                      label: const Text('استخدام موقعي الحالي'),
                    ),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: addressController,
                      builder: (context, value, _) {
                        if (!hasCoordinates && value.text.trim().isEmpty) {
                          return const SizedBox.shrink();
                        }

                        return TextButton.icon(
                          onPressed: isBusy ? null : onClearLocation,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('مسح الموقع'),
                        );
                      },
                    ),
                  ],
                ),
                if (hasCoordinates) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'تم تحديد موقعك الحالي',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          _AccountEditSection(
            icon: Icons.login_outlined,
            title: 'طرق تسجيل الدخول',
            description: 'الطرق المرتبطة بحسابك لتسجيل الدخول.',
            child: Column(
              children: [
                _AuthMethodRow(
                  icon: Icons.phone_outlined,
                  title: 'رقم الهاتف',
                  subtitle: authMethods.phoneLinked
                      ? 'مرتبط${profile.phone.isEmpty ? '' : ' • ${profile.phone}'}'
                      : 'غير مرتبط',
                  linked: authMethods.phoneLinked,
                ),
                const Divider(height: 24),
                _AuthMethodRow(
                  icon: Icons.g_mobiledata,
                  title: 'حساب Google',
                  subtitle: authMethods.googleLinked ? 'مرتبط' : 'غير مرتبط',
                  linked: authMethods.googleLinked,
                  trailing: _googleAction(context),
                ),

                if (!authMethods.googleLinked && authMethods.phoneLinked)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 40,
                      top: 12,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: isLinkingGoogle
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : FilledButton.tonal(
                              onPressed: isBusy ? null : onLinkGoogle,
                              child: const Text('ربط حساب Google'),
                            ),
                    ),
                  ),
                if (!authMethods.phoneLinked && !authMethods.googleLinked)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'يجب توثيق رقم الهاتف أولاً قبل ربط حساب Google.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: isBusy ? null : onSave,
              child: isSaving
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('حفظ التعديلات'),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _googleAction(BuildContext context) {
    if (authMethods.googleLinked || authMethods.phoneLinked) {
      return null;
    }

    return const Icon(Icons.lock_outline, size: 20);
  }
}

class _AccountEditSection extends StatelessWidget {
  const _AccountEditSection({
    required this.icon,
    required this.title,
    required this.description,
    required this.child,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 22, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }
}

class _AuthMethodRow extends StatelessWidget {
  const _AuthMethodRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.linked,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool linked;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(icon, size: 28, color: colors.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: linked ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
