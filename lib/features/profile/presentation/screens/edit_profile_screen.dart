
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../data/models/profile_model.dart';
import '../../data/repositories/profile_repository.dart';
import '../providers/profile_controller.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({
    required this.profile,
    super.key,
  });

  final ProfileModel profile;

  @override
  ConsumerState<EditProfileScreen> createState() =>
      _EditProfileScreenState();
}

class _EditProfileScreenState
    extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  Uint8List? _selectedImageBytes;
  String? _selectedImageName;

  bool _isSaving = false;
  bool _isPickingImage = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.profile.fullName ?? '',
    );

    _phoneController = TextEditingController(
      text: widget.profile.phone ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // Select image from gallery / Windows file picker.
  Future<void> _pickImage() async {
    if (_isPickingImage || _isSaving) return;

    setState(() {
      _isPickingImage = true;
    });

    try {
      debugPrint('IMAGE PICKER: Opening gallery...');

      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1024,
      );

      if (pickedFile == null) {
        debugPrint('IMAGE PICKER: User cancelled selection.');
        return;
      }

      debugPrint('IMAGE PICKER: Selected ${pickedFile.name}');

      final extension = pickedFile.name
          .split('.')
          .last
          .toLowerCase();

      const allowedExtensions = [
        'jpg',
        'jpeg',
        'png',
        'webp',
      ];

      if (!allowedExtensions.contains(extension)) {
        _showMessage(
          'Please select a JPG, PNG or WebP image.',
        );
        return;
      }

      final imageBytes = await pickedFile.readAsBytes();

      if (imageBytes.isEmpty) {
        _showMessage('Selected image is empty.');
        return;
      }

      if (imageBytes.length > 2 * 1024 * 1024) {
        _showMessage('Image size must be 2 MB or less.');
        return;
      }

      if (!mounted) return;

      setState(() {
        _selectedImageBytes = imageBytes;
        _selectedImageName = pickedFile.name;
      });

      debugPrint('IMAGE PICKER: Image loaded successfully.');
    } catch (error, stackTrace) {
      debugPrint('IMAGE PICKER ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);

      _showMessage('Unable to select image: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isPickingImage = false;
        });
      }
    }
  }

  // Save profile and upload avatar.
  Future<void> _saveProfile() async {
    if (_isSaving || _isPickingImage) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = ref.read(currentUserProvider);

    if (user == null) {
      _showMessage('Please login again.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      String? avatarUrl;

      if (_selectedImageBytes != null &&
          _selectedImageName != null) {
        debugPrint('AVATAR: Upload started.');

        avatarUrl = await ref
            .read(profileRepositoryProvider)
            .uploadAvatar(
          userId: user.id,
          imageBytes: _selectedImageBytes!,
          fileName: _selectedImageName!,
        );

        debugPrint('AVATAR: Upload completed.');
      }

      await ref
          .read(profileControllerProvider.notifier)
          .updateProfile(
        userId: user.id,
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        avatarUrl: avatarUrl,
      );

      if (!mounted) return;

      final result = ref.read(profileControllerProvider);

      if (result.hasError) {
        _showMessage('Update failed: ${result.error}');
        return;
      }

      _showMessage('Profile updated successfully!');

      Navigator.pop(context);
    } catch (error, stackTrace) {
      debugPrint('PROFILE UPDATE ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        _showMessage('Update failed: $error');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;

    ImageProvider? avatarImage;

    if (_selectedImageBytes != null) {
      avatarImage = MemoryImage(_selectedImageBytes!);
    } else if (profile.avatarUrl?.isNotEmpty == true) {
      avatarImage = NetworkImage(profile.avatarUrl!);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 55,
                          backgroundColor: const Color(0xFFECFDF5),
                          backgroundImage: avatarImage,
                          child: avatarImage == null
                              ? const Icon(
                            Icons.person,
                            size: 55,
                            color: Color(0xFF059669),
                          )
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Material(
                            color: const Color(0xFF059669),
                            shape: const CircleBorder(),
                            child: InkWell(
                              onTap: _isPickingImage || _isSaving
                                  ? null
                                  : _pickImage,
                              customBorder: const CircleBorder(),
                              child: Padding(
                                padding: const EdgeInsets.all(9),
                                child: _isPickingImage
                                    ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                    : const Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    TextButton.icon(
                      onPressed: _isPickingImage || _isSaving
                          ? null
                          : _pickImage,
                      icon: const Icon(
                        Icons.photo_library_outlined,
                      ),
                      label: Text(
                        _isPickingImage
                            ? 'Opening Gallery...'
                            : 'Change Profile Photo',
                      ),
                    ),

                    const Text(
                      'JPG, PNG or WebP • Maximum 2 MB',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              const Text(
                'Full Name',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 8),

              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Enter your full name',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null ||
                      value.trim().isEmpty) {
                    return 'Please enter your full name';
                  }

                  if (value.trim().length < 2) {
                    return 'Name must contain at least 2 characters';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 24),

              const Text(
                'Phone Number',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 8),

              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: 'Enter your phone number',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null ||
                      value.trim().isEmpty) {
                    return null;
                  }

                  if (!RegExp(r'^\+?[0-9]{10,15}$')
                      .hasMatch(value.trim())) {
                    return 'Enter a valid phone number';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 36),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving || _isPickingImage
                      ? null
                      : _saveProfile,
                  child: _isSaving
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
