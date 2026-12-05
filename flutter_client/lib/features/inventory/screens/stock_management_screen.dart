import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/services/media_upload_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/error_mapper.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/product_image_box.dart';
import '../../../core/widgets/top_toast.dart';
import '../../auth_rbac/services/auth_service.dart';
import '../models/product.dart';
import '../services/inventory_service.dart';

class StockManagementScreen extends StatefulWidget {
  const StockManagementScreen({super.key});

  @override
  State<StockManagementScreen> createState() => _StockManagementScreenState();
}

class _StockManagementScreenState extends State<StockManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  static const List<String> _defaultCategories = [
    'Buckets & Mugs',
    'Basins & Tubs',
    'Industrial Storage',
    'Industrial Crates',
    'Dustbins',
    'Furniture',
    'Kitchen Storage',
    'Household Accessories',
    'Packaging & Caps',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAdjustStockDialog(BuildContext context, Product product, bool isStaff) {
    final stockController = TextEditingController(text: product.stockQuantity.toString());
    final reasonController = TextEditingController(text: 'Daily morning shift reconciliation');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Update Stock • ${product.sku}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: stockController,
                  label: 'Physical Stock Count (Pieces)',
                  keyboardType: TextInputType.number,
                  validator: (val) {
                    if (val == null || int.tryParse(val) == null) {
                      return 'Enter a valid whole number';
                    }
                    if (int.parse(val) < 0) {
                      return 'Stock cannot be negative';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: reasonController,
                  label: 'Adjustment Reason / Audit Log',
                  hint: 'e.g., Morning stock count, Inflow from Line 1',
                  validator: (val) => (val == null || val.trim().isEmpty) ? 'Reason is required' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0C831F)),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final newStock = int.parse(stockController.text.trim());
              final reason = reasonController.text.trim();

              final success = await context.read<InventoryService>().updateStockQuantity(
                    productId: product.id,
                    newQuantity: newStock,
                    reason: reason,
                    isStaff: isStaff,
                  );

              if (context.mounted) {
                Navigator.of(dialogCtx).pop();
                TopToast.show(
                  context,
                  message: success ? 'Stock updated to $newStock pieces' : 'Failed to update stock',
                  isError: !success,
                );
              }
            },
            child: const Text('Save Stock', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  /// Unified Create & Edit Product Bottom Sheet (with On-Device Compression + Cloudflare R2 Presigned Upload)
  void _showProductFormModal(
    BuildContext context, {
    Product? existingProduct,
    required bool isSuperAdmin,
  }) {
    final isEditing = existingProduct != null;
    final formKey = GlobalKey<FormState>();

    final nameCtrl = TextEditingController(text: existingProduct?.name ?? '');
    final skuCtrl = TextEditingController(text: existingProduct?.sku ?? '');
    final descCtrl = TextEditingController(text: existingProduct?.description ?? '');
    final unitsPkgCtrl = TextEditingController(text: (existingProduct?.unitsPerPackage ?? 12).toString());
    final stockCtrl = TextEditingController(text: (existingProduct?.stockQuantity ?? 100).toString());
    final priceCtrl = TextEditingController(text: (existingProduct?.unitPrice ?? 100).toStringAsFixed(0));
    final thresholdCtrl = TextEditingController(text: (existingProduct?.lowStockThreshold ?? 50).toString());
    final queueCapCtrl = TextEditingController(text: (existingProduct?.globalQueueCap ?? 1000).toString());
    final leadDaysCtrl = TextEditingController(text: (existingProduct?.productionLeadDaysPerBatch ?? 2).toString());
    final imageUrlCtrl = TextEditingController(text: existingProduct?.imageUrl ?? '');

    String selectedCategory = existingProduct?.category ?? _defaultCategories.first;
    if (!_defaultCategories.contains(selectedCategory)) {
      selectedCategory = _defaultCategories.first;
    }

    final draftKey = existingProduct?.id ?? 'new_product';
    Uint8List? pendingBytes;
    PickedMediaFile? pendingMedia;
    bool draftChecked = false;
    bool isUploadingMedia = false;
    bool uploadFailed = false;
    bool isSaving = false;
    String? uploadNotice;
    bool clearImage = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            if (!draftChecked) {
              draftChecked = true;
              MediaUploadService.loadPendingDraft(draftKey).then((restored) {
                if (restored != null && modalCtx.mounted) {
                  setModalState(() {
                    pendingMedia = restored;
                    pendingBytes = restored.bytes;
                    uploadFailed = true;
                    uploadNotice = 'Unsaved photo restored. Tap Retry Upload to continue.';
                  });
                }
              });
            }

            Future<void> uploadPickedMedia(PickedMediaFile media) async {
              setModalState(() {
                pendingMedia = media;
                pendingBytes = media.bytes;
                clearImage = false;
                uploadFailed = false;
                isUploadingMedia = true;
                uploadNotice = 'Compressing & uploading (${media.sizeInKb.toStringAsFixed(0)} KB)...';
              });

              try {
                final uploadId = existingProduct?.id ?? 'new-${DateTime.now().millisecondsSinceEpoch}';
                final cdnUrl = await MediaUploadService.uploadProductImage(
                  productId: uploadId,
                  media: media,
                );

                await MediaUploadService.clearPendingDraft(draftKey);
                if (!modalCtx.mounted) return;
                setModalState(() {
                  imageUrlCtrl.text = cdnUrl;
                  pendingMedia = null;
                  uploadFailed = false;
                  isUploadingMedia = false;
                  uploadNotice = 'Photo ready (${media.sizeInKb.toStringAsFixed(0)} KB) — tap Save below.';
                });
              } on MediaUploadException catch (e) {
                if (!modalCtx.mounted) return;
                setModalState(() {
                  isUploadingMedia = false;
                  uploadFailed = true;
                  uploadNotice = e.message;
                });
              } catch (e) {
                if (!modalCtx.mounted) return;
                setModalState(() {
                  isUploadingMedia = false;
                  uploadFailed = true;
                  uploadNotice = ErrorMapper.mapMediaError(e);
                });
              }
            }

            Future<void> handlePickAndUpload(ImageSource source) async {
              try {
                final picked = await MediaUploadService.pickCompressedImage(source: source);
                if (picked == null) return;

                // Persist locally in SharedPreferences / Web localStorage before network upload
                await MediaUploadService.savePendingDraft(draftKey, picked);
                await uploadPickedMedia(picked);
              } on MediaUploadException catch (e) {
                if (!modalCtx.mounted) return;
                setModalState(() {
                  isUploadingMedia = false;
                  uploadFailed = true;
                  uploadNotice = e.message;
                });
              } catch (e) {
                if (!modalCtx.mounted) return;
                setModalState(() {
                  isUploadingMedia = false;
                  uploadFailed = true;
                  uploadNotice = ErrorMapper.mapMediaError(e);
                });
              }
            }

            final bottomInset = MediaQuery.of(modalCtx).viewInsets.bottom;

            return Container(
              height: MediaQuery.of(context).size.height * 0.88,
              padding: EdgeInsets.only(bottom: bottomInset),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Handle bar
                  Container(
                    margin: const EdgeInsets.only(top: 10, bottom: 4),
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEditing ? 'Edit Product & Media' : 'Add New Catalog Product',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                isSuperAdmin
                                    ? 'Admin Full Access (CRUD + Pricing + R2 Media)'
                                    : 'Staff Access (Create & Update Stock/Media • Prices Locked)',
                                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),

                  // Form Scrollable Content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // --- MEDIA PIPELINE SECTION ---
                            const Text(
                              'Product Photo (Max 2 MB)',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Row(
                                children: [
                                  // Preview Thumbnail
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: SizedBox(
                                      width: 82,
                                      height: 82,
                                      child: pendingBytes != null
                                          ? Image.memory(pendingBytes!, fit: BoxFit.cover)
                                          : ProductImageBox(
                                              imageUrl: clearImage ? null : imageUrlCtrl.text,
                                              category: selectedCategory,
                                              iconSize: 34,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // Upload Action Buttons
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: isUploadingMedia
                                                    ? null
                                                    : () => handlePickAndUpload(ImageSource.camera),
                                                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                                                label: const Text('Camera', style: TextStyle(fontSize: 12)),
                                                style: OutlinedButton.styleFrom(
                                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: isUploadingMedia
                                                    ? null
                                                    : () => handlePickAndUpload(ImageSource.gallery),
                                                icon: const Icon(Icons.photo_library_outlined, size: 16),
                                                label: const Text('Gallery', style: TextStyle(fontSize: 12)),
                                                style: OutlinedButton.styleFrom(
                                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        if (isUploadingMedia)
                                          const LinearProgressIndicator(minHeight: 3),
                                        if (uploadNotice != null)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 4),
                                            child: Text(
                                              uploadNotice!,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: uploadFailed
                                                    ? const Color(0xFFDC2626)
                                                    : uploadNotice!.contains('ready')
                                                        ? const Color(0xFF0C831F)
                                                        : const Color(0xFF0369A1),
                                              ),
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          )
                                        else
                                          const Text(
                                            'Auto-compressed on device (max 1024px) & saved safely as draft.',
                                            style: TextStyle(fontSize: 10, color: Color(0xFF64748B)),
                                          ),
                                        if (uploadFailed && pendingMedia != null && !isUploadingMedia) ...[
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: ElevatedButton.icon(
                                                  onPressed: () => uploadPickedMedia(pendingMedia!),
                                                  icon: const Icon(Icons.refresh_rounded, size: 14, color: Colors.white),
                                                  label: const Text(
                                                    'Retry Upload',
                                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                                                  ),
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: const Color(0xFFDC2626),
                                                    elevation: 0,
                                                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              TextButton(
                                                onPressed: () async {
                                                  await MediaUploadService.clearPendingDraft(draftKey);
                                                  if (!modalCtx.mounted) return;
                                                  setModalState(() {
                                                    pendingMedia = null;
                                                    pendingBytes = null;
                                                    uploadFailed = false;
                                                    uploadNotice = null;
                                                  });
                                                },
                                                style: TextButton.styleFrom(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  minimumSize: Size.zero,
                                                ),
                                                child: const Text('Discard', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            CustomTextField(
                              controller: imageUrlCtrl,
                              label: 'Image CDN URL (Auto-filled after R2 upload or paste URL)',
                              hint: 'https://pub-xxx.r2.dev/products/...',
                              onChanged: (_) => setModalState(() => clearImage = false),
                            ),
                            const SizedBox(height: 16),

                            // --- PRODUCT DETAILS ---
                            CustomTextField(
                              controller: nameCtrl,
                              label: 'Product Name *',
                              hint: 'e.g., 20 Litre Heavy Duty Virgin Bucket',
                              validator: (v) => (v == null || v.trim().isEmpty) ? 'Product name required' : null,
                            ),
                            const SizedBox(height: 12),

                            // SKU (Locked for Staff when editing existing product)
                            Row(
                              children: [
                                Expanded(
                                  child: CustomTextField(
                                    controller: skuCtrl,
                                    label: isEditing && !isSuperAdmin ? 'SKU Code (Locked)' : 'SKU Code *',
                                    hint: 'BKT-020L-IND',
                                    readOnly: isEditing && !isSuperAdmin,
                                    validator: (v) => (v == null || v.trim().isEmpty) ? 'SKU required' : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Category',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textMain,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<String>(
                                        value: selectedCategory,
                                        isExpanded: true,
                                        items: _defaultCategories
                                            .map((c) => DropdownMenuItem(
                                                  value: c,
                                                  child: Text(c, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                                                ))
                                            .toList(),
                                        onChanged: (val) {
                                          if (val != null) setModalState(() => selectedCategory = val);
                                        },
                                        decoration: const InputDecoration(
                                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            CustomTextField(
                              controller: descCtrl,
                              label: 'Specifications / Description',
                              hint: 'Virgin PP polymer, heavy handle, dimensions...',
                              maxLines: 2,
                            ),
                            const SizedBox(height: 12),

                            Row(
                              children: [
                                Expanded(
                                  child: CustomTextField(
                                    controller: unitsPkgCtrl,
                                    label: 'Pieces / Package *',
                                    keyboardType: TextInputType.number,
                                    validator: (v) => (v == null || int.tryParse(v) == null || int.parse(v) <= 0)
                                        ? 'Min 1'
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: CustomTextField(
                                    controller: stockCtrl,
                                    label: 'Stock (Pieces) *',
                                    keyboardType: TextInputType.number,
                                    validator: (v) => (v == null || int.tryParse(v) == null || int.parse(v) < 0)
                                        ? 'Invalid'
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            // --- PRICING & CAPS (ADMIN ONLY WHEN EDITING) ---
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: (isEditing && !isSuperAdmin) ? const Color(0xFFFFFBEB) : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: (isEditing && !isSuperAdmin)
                                      ? const Color(0xFFFCD34D)
                                      : const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        (isEditing && !isSuperAdmin) ? Icons.lock_outline : Icons.tune,
                                        size: 16,
                                        color: (isEditing && !isSuperAdmin)
                                            ? const Color(0xFFB45309)
                                            : const Color(0xFF0F2942),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          (isEditing && !isSuperAdmin)
                                              ? 'Pricing & Order Caps (Locked to Super Admin)'
                                              : 'Pricing, Caps & Lead Time Controls',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: (isEditing && !isSuperAdmin)
                                                ? const Color(0xFF92400E)
                                                : const Color(0xFF0F2942),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: CustomTextField(
                                          controller: priceCtrl,
                                          label: 'Unit Price (₹) *',
                                          readOnly: isEditing && !isSuperAdmin,
                                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                          validator: (v) => (v == null || double.tryParse(v) == null)
                                              ? 'Invalid'
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: CustomTextField(
                                          controller: thresholdCtrl,
                                          label: 'Low Stock Alert',
                                          readOnly: isEditing && !isSuperAdmin,
                                          keyboardType: TextInputType.number,
                                          validator: (v) => (v == null || int.tryParse(v) == null) ? 'Invalid' : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  CustomTextField(
                                    controller: leadDaysCtrl,
                                    label: 'Lead Days (Batch Production)',
                                    readOnly: isEditing && !isSuperAdmin,
                                    keyboardType: TextInputType.number,
                                    validator: (v) => (v == null || int.tryParse(v) == null) ? 'Invalid' : null,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Bottom Save Bar
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0C831F),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: isSaving || isUploadingMedia
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setModalState(() => isSaving = true);

                                final inventoryService = context.read<InventoryService>();
                                bool ok = false;

                                if (isEditing) {
                                  ok = await inventoryService.updateProductDetails(
                                    productId: existingProduct.id,
                                    isSuperAdmin: isSuperAdmin,
                                    name: nameCtrl.text,
                                    category: selectedCategory,
                                    description: descCtrl.text,
                                    unitsPerPackage: int.parse(unitsPkgCtrl.text.trim()),
                                    stockQuantity: int.parse(stockCtrl.text.trim()),
                                    imageUrl: imageUrlCtrl.text,
                                    clearImage: clearImage,
                                    sku: skuCtrl.text,
                                    unitPrice: double.parse(priceCtrl.text.trim()),
                                    lowStockThreshold: int.parse(thresholdCtrl.text.trim()),
                                    perDistributorMaxCap: 999999,
                                    globalQueueCap: int.parse(queueCapCtrl.text.trim()),
                                    productionLeadDaysPerBatch: int.parse(leadDaysCtrl.text.trim()),
                                  );
                                } else {
                                  final created = await inventoryService.createProduct(
                                    sku: skuCtrl.text,
                                    name: nameCtrl.text,
                                    category: selectedCategory,
                                    description: descCtrl.text,
                                    unitPrice: double.parse(priceCtrl.text.trim()),
                                    unitsPerPackage: int.parse(unitsPkgCtrl.text.trim()),
                                    stockQuantity: int.parse(stockCtrl.text.trim()),
                                    lowStockThreshold: int.parse(thresholdCtrl.text.trim()),
                                    perDistributorMaxCap: 999999,
                                    globalQueueCap: int.parse(queueCapCtrl.text.trim()),
                                    productionLeadDaysPerBatch: int.parse(leadDaysCtrl.text.trim()),
                                    imageUrl: imageUrlCtrl.text,
                                  );
                                  ok = created != null;
                                }

                                if (context.mounted) {
                                  Navigator.of(ctx).pop();
                                  TopToast.show(
                                    context,
                                    message: ok
                                        ? (isEditing ? 'Product & media updated!' : 'New product added to catalog!')
                                        : (inventoryService.errorMessage ?? 'Operation failed'),
                                    isError: !ok,
                                  );
                                }
                              },
                        icon: isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : Icon(isEditing ? Icons.save_outlined : Icons.add_circle_outline, color: Colors.white),
                        label: Text(
                          isSaving
                              ? 'Saving...'
                              : isEditing
                                  ? 'Save Product Changes'
                                  : 'Create Product in Catalog',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _confirmDeleteProduct(BuildContext context, Product product, bool isSuperAdmin) {
    if (!isSuperAdmin) return;
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Product?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Text(
          'Are you sure you want to permanently delete "${product.name}" (${product.sku}) and its R2 image?',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () async {
              final success = await context.read<InventoryService>().deleteProduct(
                    product: product,
                    isSuperAdmin: isSuperAdmin,
                  );
              if (context.mounted) {
                Navigator.of(dialogCtx).pop();
                TopToast.show(
                  context,
                  message: success ? 'Deleted ${product.name}' : 'Failed to delete product',
                  isError: !success,
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final inventoryService = context.watch<InventoryService>();
    final isSuperAdmin = authService.currentProfile?.isSuperAdmin ?? false;
    final isStaff = authService.currentProfile?.isStaff ?? false;

    final products = inventoryService.filteredProducts.where((p) {
      if (_searchQuery.isEmpty) return true;
      return p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.sku.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Container(
      color: const Color(0xFFF8FAFC),
      child: Column(
        children: [
          // Clean Blinkit-style White Header (No Double AppBar!)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isSuperAdmin ? 'Catalog, Media & Pricing' : 'Stock, Media & New Items',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.4,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isSuperAdmin
                            ? 'Full CRUD • Edit prices, caps & R2 product photos'
                            : 'Create & Update stock/photos • Delete & prices locked',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isSuperAdmin ? const Color(0xFF0369A1) : const Color(0xFFB45309),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () => _showProductFormModal(context, isSuperAdmin: isSuperAdmin),
                  icon: const Icon(Icons.add, size: 16, color: Colors.white),
                  label: const Text(
                    'Add Product',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0C831F),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),

          // Search Bar (Matching Distributor Catalog UI)
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)),
                decoration: InputDecoration(
                  hintText: 'Search SKU or product name...',
                  hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                  prefixIcon: const Icon(Icons.search, size: 19, color: Color(0xFF64748B)),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.cancel, size: 18, color: Color(0xFF94A3B8)),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),

          // Horizontal Category Filter Pills
          Container(
            color: Colors.white,
            padding: const EdgeInsets.only(bottom: 12),
            child: SizedBox(
              height: 32,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: inventoryService.categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final cat = inventoryService.categories[idx];
                  final isSelected = inventoryService.selectedCategory == cat;
                  return GestureDetector(
                    onTap: () => inventoryService.setCategory(cat),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF0C831F) : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF0C831F) : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: isSelected ? Colors.white : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Product Inventory Cards
          Expanded(
            child: products.isEmpty
                ? const Center(
                    child: Text(
                      'No matching products found.',
                      style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => inventoryService.loadProducts(),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: products.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, idx) {
                        final product = products[idx];
                        final isLowOrOut = product.stockQuantity <= 0 || product.isBelowThreshold;

                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top Row: Product Thumbnail + Title + Status Pill
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  GestureDetector(
                                    onTap: () => _showProductFormModal(
                                      context,
                                      existingProduct: product,
                                      isSuperAdmin: isSuperAdmin,
                                    ),
                                    child: Stack(
                                      children: [
                                        Container(
                                          width: 68,
                                          height: 68,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: const Color(0xFFE2E8F0)),
                                          ),
                                          child: ProductImageBox(
                                            imageUrl: product.imageUrl,
                                            category: product.category,
                                            iconSize: 30,
                                            borderRadius: BorderRadius.circular(11),
                                          ),
                                        ),
                                        Positioned(
                                          right: 2,
                                          bottom: 2,
                                          child: Container(
                                            padding: const EdgeInsets.all(3),
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF0F2942),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.camera_alt, size: 10, color: Colors.white),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                product.sku,
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF64748B),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: product.stockQuantity <= 0
                                                    ? const Color(0xFFFEF3C7)
                                                    : isLowOrOut
                                                        ? const Color(0xFFFEE2E2)
                                                        : const Color(0xFFDCFCE7),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                product.stockQuantity <= 0
                                                    ? 'Made to Order'
                                                    : isLowOrOut
                                                        ? 'Low Stock'
                                                        : 'In Stock',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w800,
                                                  color: product.stockQuantity <= 0
                                                      ? const Color(0xFFB45309)
                                                      : isLowOrOut
                                                          ? const Color(0xFFDC2626)
                                                          : const Color(0xFF166534),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          product.name,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textMain,
                                            height: 1.2,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${product.category} • ${product.unitsPerPackage} pcs/pkg',
                                          style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Overflow-Proof Metrics Grid
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildMetricTile(
                                      label: 'Stock',
                                      value: '${product.stockQuantity} pcs',
                                      isAlert: product.stockQuantity <= 0,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildMetricTile(
                                      label: 'Unit Price',
                                      value: CurrencyFormatter.format(product.unitPrice, showDecimals: false),
                                      isLocked: !isSuperAdmin,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildMetricTile(
                                      label: 'Pkg Rate',
                                      value: CurrencyFormatter.format(product.packagePrice, showDecimals: false),
                                      isLocked: !isSuperAdmin,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Action Buttons (No text wrapping or clipping!)
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _showAdjustStockDialog(context, product, isStaff),
                                      icon: const Icon(Icons.inventory_outlined, size: 15),
                                      label: const Text(
                                        'Stock',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppTheme.primaryDark,
                                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                                        padding: const EdgeInsets.symmetric(vertical: 9),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: ElevatedButton.icon(
                                      onPressed: () => _showProductFormModal(
                                        context,
                                        existingProduct: product,
                                        isSuperAdmin: isSuperAdmin,
                                      ),
                                      icon: const Icon(Icons.edit_outlined, size: 15, color: Colors.white),
                                      label: Text(
                                        isSuperAdmin ? 'Edit & Photo' : 'Edit Info & Photo',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF0F2942),
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(vertical: 9),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                    ),
                                  ),
                                  if (isSuperAdmin) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEF2F2),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: const Color(0xFFFCA5A5)),
                                      ),
                                      child: IconButton(
                                        tooltip: 'Delete Product',
                                        icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFDC2626)),
                                        constraints: const BoxConstraints(minWidth: 40, minHeight: 38),
                                        padding: EdgeInsets.zero,
                                        onPressed: () => _confirmDeleteProduct(context, product, isSuperAdmin),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    bool isAlert = false,
    bool isLocked = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isAlert ? const Color(0xFFFEF2F2) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isAlert ? const Color(0xFFFECACA) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppTheme.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isLocked) ...[
                const SizedBox(width: 2),
                const Icon(Icons.lock, size: 10, color: Color(0xFF94A3B8)),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: isAlert ? const Color(0xFFDC2626) : AppTheme.textMain,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
