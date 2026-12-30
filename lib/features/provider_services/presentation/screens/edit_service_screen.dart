
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../categories/presentation/providers/category_provider.dart';
import '../../../services/data/models/service_model.dart';
import '../../../services/data/repositories/service_repository.dart';
import '../../../services/presentation/providers/service_provider.dart';
import '../../../services/presentation/widgets/service_image.dart';
import 'my_services_screen.dart';

class EditServiceScreen extends ConsumerStatefulWidget {
  final ServiceModel service;

  const EditServiceScreen({
    super.key,
    required this.service,
  });

  @override
  ConsumerState<EditServiceScreen> createState() =>
      _EditServiceScreenState();
}

class _EditServiceScreenState extends ConsumerState<EditServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;

  XFile? _selectedImage;

  String? _selectedCategoryId;
  late String _selectedPriceType;
  late int _selectedDurationMinutes;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    final service = widget.service;

    _titleController = TextEditingController(text: service.title);
    _descriptionController = TextEditingController(
      text: service.description ?? '',
    );
    _priceController = TextEditingController(
      text: service.price.toString(),
    );

    _selectedCategoryId = service.categoryId;
    _selectedPriceType = service.priceType;
    _selectedDurationMinutes = service.durationMinutes;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (bytes.length > 5 * 1024 * 1024) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image must not exceed 5 MB.'),
          ),
        );
        return;
      }

      final extension = image.name.split('.').last.toLowerCase();

      if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Only JPG, PNG and WebP images are allowed.'),
          ),
        );
        return;
      }

      setState(() => _selectedImage = image);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to select image: $e')),
      );
    }
  }

  InputDecoration _inputDecoration(
      String label,
      IconData icon,
      ) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE2EBE7)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFF059669),
          width: 1.5,
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    final existingImageUrl = widget.service.imageUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Service Photo',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _isLoading ? null : _pickImage,
          child: Container(
            width: double.infinity,
            height: 190,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: _selectedImage != null
                  ? FutureBuilder(
                future: _selectedImage!.readAsBytes(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  return _buildImagePreview(
                    Image.memory(
                      snapshot.data!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  );
                },
              )
                  : existingImageUrl != null &&
                  existingImageUrl.isNotEmpty
                  ? _buildImagePreview(
                ServiceImage(
                  imageUrl: existingImageUrl,
                  width: double.infinity,
                ),
              )
                  : _emptyImage(),
            ),
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'Tap to change photo • JPG, PNG or WebP • Maximum 5 MB',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildImagePreview(Widget image) {
    return Stack(
      fit: StackFit.expand,
      children: [
        image,
        if (_selectedImage != null)
          Positioned(
            right: 10,
            top: 10,
            child: CircleAvatar(
              backgroundColor: Colors.black54,
              child: IconButton(
                onPressed: () {
                  setState(() => _selectedImage = null);
                },
                icon: const Icon(
                  Icons.close,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        Positioned(
          left: 10,
          bottom: 10,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Change photo',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyImage() {
    return const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_photo_alternate_outlined,
          size: 44,
          color: Color(0xFF64748B),
        ),
        SizedBox(height: 10),
        Text(
          'Tap to upload service photo',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
      ],
    );
  }

  Future<void> _updateService() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a category'),
        ),
      );
      return;
    }

    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      final repository = ref.read(serviceRepositoryProvider);

      String? imageUrl;

      // Upload only if a new image was selected.
      if (_selectedImage != null) {
        imageUrl = await repository.uploadServiceImage(
          providerId: user.id,
          serviceId: widget.service.id,
          image: _selectedImage!,
        );
      }

      await repository.updateService(
        serviceId: widget.service.id,
        providerId: user.id,
        categoryId: _selectedCategoryId!,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.parse(_priceController.text.trim()),
        priceType: _selectedPriceType,
        durationMinutes: _selectedDurationMinutes,
        imageUrl: imageUrl,
      );

      ref.invalidate(myServicesProvider);
      ref.invalidate(servicesByCategoryProvider);
      ref.invalidate(allActiveServicesProvider);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Service updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update service: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Service'),
        centerTitle: true,
      ),
      body: categoriesAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stack) => Center(
          child: Text('Failed to load categories: $error'),
        ),
        data: (categories) {
          if (categories.isEmpty) {
            return const Center(
              child: Text('No categories available'),
            );
          }

          final categoryExists = categories.any(
                (category) => category.id == _selectedCategoryId,
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Service Information',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Update the details of your service.',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 24),

                  _buildImagePicker(),
                  const SizedBox(height: 24),

                  TextFormField(
                    controller: _titleController,
                    decoration: _inputDecoration(
                      'Service Title',
                      Icons.title,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter service title';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),

                  DropdownButtonFormField<String>(
                    initialValue: categoryExists
                        ? _selectedCategoryId
                        : null,
                    isExpanded: true,
                    decoration: _inputDecoration(
                      'Select Category',
                      Icons.category_outlined,
                    ),
                    items: categories.map((category) {
                      return DropdownMenuItem<String>(
                        value: category.id,
                        child: Text(category.name),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedCategoryId = value);
                    },
                    validator: (value) {
                      if (value == null) {
                        return 'Please select a category';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),

                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 4,
                    decoration: _inputDecoration(
                      'Description',
                      Icons.description_outlined,
                    ).copyWith(
                      alignLabelWithHint: true,
                      hintText: 'Describe your service...',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a description';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),

                  TextFormField(
                    controller: _priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: _inputDecoration(
                      'Price (৳)',
                      Icons.payments_outlined,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a price';
                      }

                      final price = double.tryParse(value.trim());

                      if (price == null || price <= 0) {
                        return 'Enter a valid price greater than 0';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 18),

                  DropdownButtonFormField<String>(
                    initialValue: _selectedPriceType,
                    decoration: _inputDecoration(
                      'Price Type',
                      Icons.price_change_outlined,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'fixed',
                        child: Text('Fixed Price'),
                      ),
                      DropdownMenuItem(
                        value: 'hourly',
                        child: Text('Hourly'),
                      ),
                      DropdownMenuItem(
                        value: 'starting_from',
                        child: Text('Starting From'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedPriceType = value);
                      }
                    },
                  ),
                  const SizedBox(height: 18),

                  // Service Duration
                  DropdownButtonFormField<int>(
                    initialValue: _selectedDurationMinutes,
                    isExpanded: true,
                    decoration: _inputDecoration(
                      'Service Duration',
                      Icons.access_time_rounded,
                    ).copyWith(
                      helperText:
                      'Estimated time required to complete this service',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 30,
                        child: Text('30 Minutes'),
                      ),
                      DropdownMenuItem(
                        value: 60,
                        child: Text('1 Hour'),
                      ),
                      DropdownMenuItem(
                        value: 90,
                        child: Text('1 Hour 30 Minutes'),
                      ),
                      DropdownMenuItem(
                        value: 120,
                        child: Text('2 Hours'),
                      ),
                      DropdownMenuItem(
                        value: 180,
                        child: Text('3 Hours'),
                      ),
                      DropdownMenuItem(
                        value: 240,
                        child: Text('4 Hours'),
                      ),
                      DropdownMenuItem(
                        value: 360,
                        child: Text('6 Hours'),
                      ),
                      DropdownMenuItem(
                        value: 480,
                        child: Text('8 Hours'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedDurationMinutes = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 30),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _updateService,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : const Text(
                        'Update Service',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
