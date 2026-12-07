import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile/services/api.dart';
import 'package:mobile/theme/app_theme.dart';

class CreateCourtPage extends StatefulWidget {
  const CreateCourtPage({
    required this.venueId,
    required this.venueName,
    super.key,
  });

  final int venueId;
  final String venueName;

  @override
  State<CreateCourtPage> createState() => _CreateCourtPageState();
}

class _CreateCourtPageState extends State<CreateCourtPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sportTypeController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _imagePicker = ImagePicker();

  XFile? _selectedImage;
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _sportTypeController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Tambah Court',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: CourtSpacing.small),
              Text(
                'Venue: ${widget.venueName}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                enabled: !_isSubmitting,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama Court'),
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.isEmpty) return 'Nama Court wajib diisi';
                  if (name.length > 120) {
                    return 'Nama Court maksimal 120 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _sportTypeController,
                enabled: !_isSubmitting,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Jenis olahraga'),
                validator: (value) {
                  final sportType = value?.trim() ?? '';
                  if (sportType.isEmpty) {
                    return 'Jenis olahraga wajib diisi';
                  }
                  if (sportType.length > 50) {
                    return 'Jenis olahraga maksimal 50 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                enabled: !_isSubmitting,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _priceController,
                enabled: !_isSubmitting,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Harga per jam (Rp)',
                ),
                validator: (value) {
                  final price = int.tryParse(value?.trim() ?? '');
                  if (price == null || price <= 0) {
                    return 'Masukkan harga per jam yang valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              const Text(
                'Gambar Court',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              FormField<XFile>(
                validator: (_) =>
                    _selectedImage == null ? 'Gambar wajib dipilih' : null,
                builder: (field) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: _isSubmitting ? null : () => _pickImage(field),
                      child: Container(
                        height: 190,
                        width: double.infinity,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          border: Border.all(color: Colors.grey.shade400),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _selectedImage == null
                            ? const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.add_photo_alternate_outlined),
                                    SizedBox(height: 8),
                                    Text('Pilih gambar dari galeri'),
                                  ],
                                ),
                              )
                            : Image.file(
                                File(_selectedImage!.path),
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                    if (field.hasError) ...[
                      const SizedBox(height: 8),
                      Text(
                        field.errorText!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan Court'),
              ),
              if (_submitError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _submitError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage(FormFieldState<XFile> field) async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (!mounted || image == null) return;
      setState(() => _selectedImage = image);
      field.didChange(image);
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(
        () => _submitError =
            'Gagal memilih gambar: ${error.message ?? error.code}',
      );
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final image = _selectedImage;
    if (image == null) return;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      await ApiService.createCourt(
        venueId: widget.venueId,
        name: _nameController.text.trim(),
        sportType: _sportTypeController.text.trim(),
        description: _descriptionController.text.trim(),
        pricePerHour: int.parse(_priceController.text.trim()),
        imagePath: image.path,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _submitError = error.toString().replaceFirst(
          RegExp(r'^(Exception|FormatException): '),
          '',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
