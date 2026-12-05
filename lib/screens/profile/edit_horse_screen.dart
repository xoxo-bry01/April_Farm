import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../app_colours.dart';

class EditHorseScreen extends StatefulWidget {
  final Map<String, dynamic> horse;

  const EditHorseScreen({super.key, required this.horse});

  @override
  State<EditHorseScreen> createState() => _EditHorseScreenState();
}

class _EditHorseScreenState extends State<EditHorseScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _breedController;
  late final TextEditingController _heightController;
  late final TextEditingController _ageController;
  late final TextEditingController _notesController;
  XFile? _pickedImage;
  bool _isSaving = false;

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 80,
    );
    if (picked != null) setState(() => _pickedImage = picked);
  }

  Future<String?> _uploadImage() async {
    if (_pickedImage == null) return null;
    final file = File(_pickedImage!.path);
    final horseId = widget.horse['HorseID'].toString();
    final path = '$horseId.jpg';
    await Supabase.instance.client.storage
        .from('horse-images')
        .upload(path, file, fileOptions: const FileOptions(upsert: true));
    return Supabase.instance.client.storage
        .from('horse-images')
        .getPublicUrl(path);
  }

  String get _currentImageUrl =>
      (widget.horse['ImageURL'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: (widget.horse['Name'] ?? '').toString());
    _breedController =
        TextEditingController(text: (widget.horse['Breed'] ?? '').toString());
    _heightController = TextEditingController(
        text: (widget.horse['Height'] ?? '').toString());
    _ageController = TextEditingController(
        text: widget.horse['Age'] == null
            ? ''
            : widget.horse['Age'].toString());
    _notesController =
        TextEditingController(text: (widget.horse['Notes'] ?? '').toString());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _heightController.dispose();
    _ageController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the horse name.')),
      );
      return;
    }
    final age = int.tryParse(_ageController.text.trim());

    setState(() => _isSaving = true);
    try {
      final imageUrl = await _uploadImage();
      final updates = <String, dynamic>{
        'Name': name,
        'Breed': _breedController.text.trim(),
        'Height': _heightController.text.trim(),
        'Age': age,
        'Notes': _notesController.text.trim(),
      };
      if (imageUrl != null) updates['ImageURL'] = imageUrl;
      await Supabase.instance.client
          .from('tblHorse')
          .update(updates)
          .eq('HorseID', widget.horse['HorseID'].toString());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Horse updated.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Failed to update horse: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update this horse: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Edit Horse',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: _pickedImage != null
                    ? CircleAvatar(
                        radius: 48,
                        backgroundImage: FileImage(File(_pickedImage!.path)),
                      )
                    : _currentImageUrl.isNotEmpty
                        ? CircleAvatar(
                            radius: 48,
                            backgroundImage: NetworkImage(_currentImageUrl),
                          )
                        : Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              color: AppColors.cardSurface,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.add_a_photo_outlined,
                              color: AppColors.primaryOrange,
                              size: 32,
                            ),
                          ),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Tap to change the photo',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ),
            const SizedBox(height: 16),
            _buildInputField('Name', 'e.g. Thunder', _nameController),
            const SizedBox(height: 16),
            _buildInputField('Breed', 'e.g. Thoroughbred', _breedController),
            const SizedBox(height: 16),
            _buildInputField('Height (hh)', 'e.g. 16.2', _heightController),
            const SizedBox(height: 16),
            _buildInputField('Age', 'e.g. 8', _ageController),
            const SizedBox(height: 16),
            _buildInputField('Notes', 'Anything to remember', _notesController),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryOrange,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Save Changes',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField(
    String label,
    String hint,
    TextEditingController controller,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: label == 'Age'
              ? TextInputType.number
              : TextInputType.text,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.5),
            ),
            filled: true,
            fillColor: AppColors.cardSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}