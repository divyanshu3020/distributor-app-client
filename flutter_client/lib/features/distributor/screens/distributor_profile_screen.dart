import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/services/media_upload_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/tag_factory.dart';
import '../../../core/widgets/top_toast.dart';
import '../../auth_rbac/models/user_profile.dart';
import '../../auth_rbac/services/auth_service.dart';
import '../../notifications/screens/notification_center_screen.dart';
import '../../ordering_vehicles/services/order_service.dart';
import '../../quotes/screens/orders_quotes_screen.dart';

class DistributorProfileScreen extends StatelessWidget {
  final Function(int)? onNavigateTab;

  const DistributorProfileScreen({
    super.key,
    this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final orderService = context.watch<OrderService>();
    final profile = authService.currentProfile;
    final distributorId = profile?.id ?? '00000000-0000-0000-0000-000000000003';

    final activeOrdersCount = orderService.activeOrdersForDistributor(distributorId).length;
    final historyOrdersCount = orderService.historyOrdersForDistributor(distributorId).length;

    final businessName = (profile?.businessName?.trim().isNotEmpty ?? false)
        ? profile!.businessName!
        : 'Bhagwati Plastics & Polymers';
    final partnerName = (profile?.fullName.trim().isNotEmpty ?? false)
        ? profile!.fullName
        : 'Authorized Distributor Partner';
    final email = (profile?.email.trim().isNotEmpty ?? false)
        ? profile!.email
        : 'distributor@bhagwatiplastics.com';
    final phone = (profile?.phone?.trim().isNotEmpty ?? false)
        ? profile!.phone!
        : 'Not added';
    final gstin = (profile?.gstNumber?.trim().isNotEmpty ?? false)
        ? profile!.gstNumber!
        : 'Not added';
    final address = (profile?.address?.trim().isNotEmpty ?? false)
        ? profile!.address!
        : 'Not added';

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: Column(
        children: [
          // Unified Clean Header (Matches Catalog, Cart, My Orders)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Profile',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 15, color: AppTheme.brandEmerald),
                  label: const Text(
                    'Edit Profile',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.brandEmerald,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.brandEmerald),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => _openEditProfileSheet(context, authService, profile),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.borderSubtle),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Profile Hero Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderSubtle),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Editable Avatar with Camera Overlay
                        GestureDetector(
                          onTap: () => _openEditProfileSheet(context, authService, profile),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              _ProfileAvatar(
                                avatarUrl: profile?.avatarUrl,
                                fallbackText: businessName,
                                size: 78,
                              ),
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.brandGradient,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                  child: const Icon(
                                    Icons.camera_alt_outlined,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          businessName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryDark,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        TagFactory.build(
                          AppTagType.readyStock,
                          customLabel: 'Distributor: $partnerName',
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                        const SizedBox(height: 12),

                        // Quick Stats Row (Synced with OrderService)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildStatItem('Active Orders', '$activeOrdersCount', AppTheme.brandEmerald),
                            Container(width: 1, height: 28, color: AppTheme.borderSubtle),
                            _buildStatItem('Delivered', '$historyOrdersCount', AppTheme.primaryDark),
                            Container(width: 1, height: 28, color: AppTheme.borderSubtle),
                            _buildStatItem('Account Tier', 'Priority B2B', AppTheme.accentAmber),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Business & Regulatory Details Card (Editable)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                'Company & Regulatory Details',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textMuted,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => _openEditProfileSheet(context, authService, profile),
                              borderRadius: BorderRadius.circular(6),
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                child: Text(
                                  'Update',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.brandEmerald,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildInfoTile(Icons.person_outline, 'Contact Name', partnerName),
                        _buildInfoTile(Icons.business_outlined, 'Company Name', businessName),
                        _buildInfoTile(Icons.assignment_ind_outlined, 'GST Identification No.', gstin),
                        _buildInfoTile(Icons.phone_outlined, 'Registered Phone', phone),
                        _buildInfoTile(Icons.email_outlined, 'Corporate Email', email),
                        _buildInfoTile(Icons.location_on_outlined, 'Factory Delivery Address', address),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Navigation Actions Card
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.local_shipping_outlined, color: AppTheme.brandEmerald, size: 20),
                          ),
                          title: const Text('My Orders & OTP Handshake', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          subtitle: const Text('Track vehicle allocation, dispatch status & driver OTP', style: TextStyle(fontSize: 11)),
                          trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                          onTap: () {
                            if (onNavigateTab != null) {
                              onNavigateTab!(2);
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const OrdersQuotesScreen(initialTabIndex: 0)),
                              );
                            }
                          },
                        ),
                        const Divider(height: 1, indent: 60, color: Color(0xFFF1F5F9)),
                        ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.receipt_long_outlined, color: AppTheme.primaryDark, size: 20),
                          ),
                          title: const Text('Order History & Quotations', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          subtitle: const Text('View delivered orders and print PDF quotations', style: TextStyle(fontSize: 11)),
                          trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                          onTap: () {
                            if (onNavigateTab != null) {
                              onNavigateTab!(2);
                            } else {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const OrdersQuotesScreen(initialTabIndex: 1)),
                              );
                            }
                          },
                        ),
                        const Divider(height: 1, indent: 60, color: Color(0xFFF1F5F9)),
                        ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.notifications_outlined, color: AppTheme.accentAmber, size: 20),
                          ),
                          title: const Text('Notification & Alerts Center', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          subtitle: const Text('Dispatch updates, order stage alerts', style: TextStyle(fontSize: 11)),
                          trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const NotificationCenterScreen()),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Demo License Info
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFCD34D)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.shield_outlined, color: Color(0xFFB45309), size: 24),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Commercial Evaluation License Active',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Authorized evaluation trial active until Dec 15, 2026. Protected under developer commercial rights.',
                                style: TextStyle(fontSize: 10, color: Color(0xFFB45309)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Logout Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => authService.signOut(),
                      icon: const Icon(Icons.logout, color: AppTheme.alertRed, size: 18),
                      label: const Text(
                        'Sign Out of Distributor Account',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.alertRed,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        backgroundColor: const Color(0xFFFEF2F2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openEditProfileSheet(
    BuildContext context,
    AuthService authService,
    UserProfile? profile,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditProfileSheet(
        profile: profile,
        authService: authService,
        onSaved: () {
          if (context.mounted) {
            TopToast.show(context, message: 'Profile details updated!');
          }
        },
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: color),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
        ),
      ],
    );
  }

  Widget _buildInfoTile(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textMain),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  final String? avatarUrl;
  final String fallbackText;
  final double size;

  const _ProfileAvatar({
    required this.avatarUrl,
    required this.fallbackText,
    this.size = 78,
  });

  String _initials(String text) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return 'BP';
    final parts = cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return cleaned.substring(0, cleaned.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? imageProvider;
    final url = avatarUrl?.trim() ?? '';

    if (url.startsWith('data:image')) {
      try {
        final commaIdx = url.indexOf(',');
        if (commaIdx != -1) {
          final bytes = base64Decode(url.substring(commaIdx + 1));
          imageProvider = MemoryImage(bytes);
        }
      } catch (_) {}
    } else if (url.startsWith('http://') || url.startsWith('https://')) {
      imageProvider = NetworkImage(url);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: imageProvider == null ? AppTheme.heroGradient : null,
        color: imageProvider != null ? const Color(0xFFF1F5F9) : null,
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.borderSubtle, width: 2),
        image: imageProvider != null
            ? DecorationImage(image: imageProvider, fit: BoxFit.cover)
            : null,
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryDark.withOpacity(0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: imageProvider == null
          ? Center(
              child: Text(
                _initials(fallbackText),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: size * 0.3,
                  fontWeight: FontWeight.w900,
                ),
              ),
            )
          : null,
    );
  }
}

class _EditProfileSheet extends StatefulWidget {
  final UserProfile? profile;
  final AuthService authService;
  final VoidCallback onSaved;

  const _EditProfileSheet({
    required this.profile,
    required this.authService,
    required this.onSaved,
  });

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _companyCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _gstCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _avatarUrlCtrl;

  String? _avatarValue;
  bool _clearAvatar = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameCtrl = TextEditingController(text: p?.fullName ?? '');
    _companyCtrl = TextEditingController(text: p?.businessName ?? '');
    _emailCtrl = TextEditingController(text: p?.email ?? '');
    _gstCtrl = TextEditingController(text: p?.gstNumber ?? '');
    _phoneCtrl = TextEditingController(text: p?.phone ?? '');
    _addressCtrl = TextEditingController(text: p?.address ?? '');
    _avatarValue = p?.avatarUrl;
    _avatarUrlCtrl = TextEditingController(
      text: (_avatarValue != null && _avatarValue!.startsWith('http')) ? _avatarValue : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _companyCtrl.dispose();
    _emailCtrl.dispose();
    _gstCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _avatarUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picked = await MediaUploadService.pickCompressedImage(source: source);
      if (picked == null || !mounted) return;
      final dataUri = 'data:${picked.contentType};base64,${base64Encode(picked.bytes)}';
      setState(() {
        _avatarValue = dataUri;
        _clearAvatar = false;
        _avatarUrlCtrl.clear();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not pick image from device. You can also paste an image link below.'),
          backgroundColor: AppTheme.alertRed,
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final urlText = _avatarUrlCtrl.text.trim();
    final finalAvatar = urlText.isNotEmpty ? urlText : _avatarValue;

    final ok = await widget.authService.updateProfile(
      fullName: _nameCtrl.text,
      businessName: _companyCtrl.text,
      email: _emailCtrl.text,
      gstNumber: _gstCtrl.text,
      phone: _phoneCtrl.text,
      address: _addressCtrl.text,
      avatarUrl: finalAvatar,
      clearAvatar: _clearAvatar && urlText.isEmpty,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Navigator.of(context).pop();
      widget.onSaved();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.authService.errorMessage ?? 'Could not save profile changes.'),
          backgroundColor: AppTheme.alertRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 12, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Edit Distributor Profile',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppTheme.textMuted),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.borderSubtle),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Photo Picker Row
                    Center(
                      child: Column(
                        children: [
                          _ProfileAvatar(
                            avatarUrl: _clearAvatar ? null : _avatarValue,
                            fallbackText: _companyCtrl.text.isNotEmpty
                                ? _companyCtrl.text
                                : _nameCtrl.text,
                            size: 76,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                icon: const Icon(Icons.photo_library_outlined, size: 15),
                                label: const Text('Gallery', style: TextStyle(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                ),
                                onPressed: () => _pickPhoto(ImageSource.gallery),
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.camera_alt_outlined, size: 15),
                                label: const Text('Camera', style: TextStyle(fontSize: 12)),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                ),
                                onPressed: () => _pickPhoto(ImageSource.camera),
                              ),
                              if (!_clearAvatar && (_avatarValue != null && _avatarValue!.isNotEmpty))
                                TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppTheme.alertRed,
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                    minimumSize: Size.zero,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _avatarValue = null;
                                      _clearAvatar = true;
                                      _avatarUrlCtrl.clear();
                                    });
                                  },
                                  child: const Text('Remove', style: TextStyle(fontSize: 12)),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _nameCtrl,
                      label: 'Contact / Partner Name *',
                      hint: 'e.g. Sunil Kumar',
                      prefixIcon: const Icon(Icons.person_outline),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Contact name is required' : null,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _companyCtrl,
                      label: 'Company / Firm Name *',
                      hint: 'e.g. Shree Plastics Wholesale & Distribution',
                      prefixIcon: const Icon(Icons.business_outlined),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Company name is required' : null,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _emailCtrl,
                      label: 'Corporate Email *',
                      hint: 'distributor@company.com',
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: const Icon(Icons.email_outlined),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Email is required';
                        if (!v.contains('@')) return 'Enter a valid email address';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _phoneCtrl,
                      label: 'Registered Phone Number *',
                      hint: '+91 98765 00003',
                      keyboardType: TextInputType.phone,
                      prefixIcon: const Icon(Icons.phone_outlined),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone number is required' : null,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _gstCtrl,
                      label: 'GST Identification Number',
                      hint: 'e.g. 07AAAAA1234A1Z1',
                      prefixIcon: const Icon(Icons.assignment_ind_outlined),
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _addressCtrl,
                      label: 'Factory / Godown Delivery Address *',
                      hint: 'Full delivery street, city & pincode',
                      maxLines: 3,
                      prefixIcon: const Icon(Icons.location_on_outlined),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Delivery address is required' : null,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: _avatarUrlCtrl,
                      label: 'Or Paste Profile Image URL (Optional)',
                      hint: 'https://...',
                      prefixIcon: const Icon(Icons.link_outlined),
                    ),
                    const SizedBox(height: 22),
                    CustomButton(
                      text: 'Save Profile Changes',
                      icon: Icons.check_circle_outline,
                      isLoading: _saving,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
