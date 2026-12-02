import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../api_services.dart';
import '../models/food_item.dart';
import '../routes.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../theme/category_style.dart';
import '../utils/validators.dart';
import '../widgets/app_text_field.dart';
import '../widgets/backdrop.dart';
import '../widgets/food_card.dart';
import '../widgets/gradient_button.dart';

/// Admin form for adding a food to the database, with a live preview card
/// pinned above the form so it stays visible while typing.
class AdminFoodAdditionPage extends StatefulWidget {
  const AdminFoodAdditionPage({super.key});

  @override
  State<AdminFoodAdditionPage> createState() => _AdminFoodAdditionPageState();
}

class _AdminFoodAdditionPageState extends State<AdminFoodAdditionPage> {
  static const String _defaultCategory = 'Proteins';

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _serving = TextEditingController();
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  final _imagePicker = ImagePicker();
  String _category = _defaultCategory;
  XFile? _image;
  Uint8List? _imageBytes;
  bool _isSaving = false;

  /// Allows digits with up to 2 decimals, e.g. "12.5".
  final _decimalFormatter =
      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'));

  @override
  void dispose() {
    for (final c in [_name, _serving, _calories, _protein, _carbs, _fat]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Builds the food shown in the preview from whatever is typed so far.
  FoodItem get _preview {
    final name = _name.text.trim();
    final serving = _serving.text.trim();
    return FoodItem(
      id: 'preview',
      name: name.isEmpty ? 'Food name' : name,
      category: _category,
      servingSize: serving.isEmpty ? 'Serving size' : serving,
      calories: int.tryParse(_calories.text) ?? 0,
      protein: double.tryParse(_protein.text) ?? 0,
      carbs: double.tryParse(_carbs.text) ?? 0,
      fat: double.tryParse(_fat.text) ?? 0,
      imageUrl: _image == null ? null : 'preview',
    );
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _image = image;
        _imageBytes = bytes;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select image: $error')),
      );
    }
  }

  /// Fills calories from the macros: 4 kcal/g protein & carbs, 9 kcal/g fat.
  void _estimateCalories() {
    final p = double.tryParse(_protein.text) ?? 0;
    final c = double.tryParse(_carbs.text) ?? 0;
    final f = double.tryParse(_fat.text) ?? 0;
    setState(() => _calories.text = (p * 4 + c * 4 + f * 9).round().toString());
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_isSaving || !(_formKey.currentState?.validate() ?? false)) return;

    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final canBrowse = state.user != null;
    final adminToken = state.adminToken;
    if (adminToken == null) {
      messenger.showSnackBar(
        const SnackBar(
            content: Text('Admin session expired. Please log in again.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final savedFood = FoodItem.fromJson(await ApiService.addFood(
        adminToken: adminToken,
        name: _name.text.trim(),
        category: _category,
        servingSize: _serving.text.trim(),
        calories: int.parse(_calories.text.trim()),
        protein: double.parse(_protein.text.trim()),
        carbs: double.parse(_carbs.text.trim()),
        fat: double.parse(_fat.text.trim()),
        image: _image,
      ));
      if (!mounted) return;

      state.addFood(savedFood);

      // Keep the category so several foods of the same type can be added.
      _formKey.currentState?.reset();
      for (final c in [_name, _serving, _calories, _protein, _carbs, _fat]) {
        c.clear();
      }
      setState(() {
        _image = null;
        _imageBytes = null;
      });

      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Saved "${savedFood.name}" to the database'),
            action: canBrowse
                ? SnackBarAction(
                    label: 'VIEW FOODS',
                    onPressed: () => navigator.pushNamed(Routes.food),
                  )
                : null,
          ),
        );
    } catch (error) {
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Could not save food: $error')),
        );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _exitAdmin() {
    AppScope.read(context).adminLogout();
    Routes.toHome(context);
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = AppScope.of(context).user != null;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Routes.back(context),
        ),
        title: const Text('Add Food', style: AppText.h2),
        actions: [
          IconButton(
            tooltip: 'Exit admin mode',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _exitAdmin,
          ),
        ],
      ),
      body: Backdrop(
        glow: AppColors.orange,
        child: Column(
          children: [
            // ---- Live preview (pinned) ----
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('LIVE PREVIEW', style: AppText.label),
                  const SizedBox(height: 8),
                  FoodCard(
                    food: _preview,
                    imageProvider:
                        _imageBytes == null ? null : MemoryImage(_imageBytes!),
                  ),
                ],
              ),
            ),

            // ---- Form ----
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppTextField(
                        controller: _name,
                        label: 'Food name',
                        icon: Icons.restaurant_rounded,
                        onChanged: (_) => setState(() {}),
                        validator: (v) => Validators.required(v, 'Food name'),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: _isSaving ? null : _pickImage,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: Text(
                          _image == null ? 'Choose food photo' : 'Change photo',
                        ),
                      ),
                      if (_image != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _image!.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.caption,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove photo',
                              onPressed: _isSaving
                                  ? null
                                  : () => setState(() {
                                        _image = null;
                                        _imageBytes = null;
                                      }),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        dropdownColor: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          prefixIcon: Icon(Icons.category_rounded, size: 20),
                        ),
                        items: [
                          for (final c in FoodCategories.editable)
                            DropdownMenuItem(
                              value: c,
                              child: Row(
                                children: [
                                  Icon(categoryIcon(c),
                                      size: 18, color: categoryColor(c)),
                                  const SizedBox(width: 10),
                                  Text(c),
                                ],
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _category = value);
                        },
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _serving,
                        label: 'Serving size',
                        hint: 'e.g. 100 g, 1 cup, 1 large',
                        icon: Icons.scale_rounded,
                        onChanged: (_) => setState(() {}),
                        validator: (v) =>
                            Validators.required(v, 'Serving size'),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _calories,
                        label: 'Calories',
                        icon: Icons.bolt_rounded,
                        suffixText: 'kcal',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly
                        ],
                        onChanged: (_) => setState(() {}),
                        validator: (v) => Validators.intRange(v, 0, 5000),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: _estimateCalories,
                          icon:
                              const Icon(Icons.auto_fix_high_rounded, size: 18),
                          label: const Text('Estimate from macros'),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _macroField(_protein, 'Protein')),
                          const SizedBox(width: 10),
                          Expanded(child: _macroField(_carbs, 'Carbs')),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _macroField(_fat, 'Fat', last: true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      GradientButton(
                        label: _isSaving ? 'Saving...' : 'Save to Database',
                        icon: Icons.cloud_upload_rounded,
                        onPressed: _isSaving ? null : _save,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 54,
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => Routes.toHome(context),
                          icon: Icon(
                            signedIn
                                ? Icons.dashboard_rounded
                                : Icons.arrow_back_rounded,
                            size: 20,
                          ),
                          label: Text(
                            signedIn ? 'Back to Dashboard' : 'Back to Sign Up',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            side: const BorderSide(color: AppColors.border),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.card),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Compact grams field (decimals allowed) for protein / carbs / fat.
  Widget _macroField(TextEditingController controller, String label,
      {bool last = false}) {
    return AppTextField(
      controller: controller,
      label: label,
      suffixText: 'g',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      inputFormatters: [_decimalFormatter],
      onChanged: (_) => setState(() {}),
      validator: (v) => Validators.decimal(v),
    );
  }
}
