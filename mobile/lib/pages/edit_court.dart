import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile/services/api.dart';
import 'package:mobile/theme/app_theme.dart';

class EditCourtPage extends StatefulWidget {
  const EditCourtPage({
    required this.courtId,
    required this.name,
    required this.sportType,
    required this.description,
    required this.pricePerHour,
    required this.status,
    super.key,
  });

  final int courtId;
  final String name;
  final String sportType;
  final String? description;
  final int pricePerHour;
  final String status;

  @override
  State<EditCourtPage> createState() => _EditCourtPageState();
}

class _EditCourtPageState extends State<EditCourtPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _sportTypeController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late String _status;
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.name);
    _sportTypeController = TextEditingController(text: widget.sportType);
    _descriptionController = TextEditingController(
      text: widget.description ?? '',
    );
    _priceController = TextEditingController(
      text: widget.pricePerHour.toString(),
    );
    _status = widget.status;
  }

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
                'Edit Court',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: CourtSpacing.medium),
              TextFormField(
                key: const ValueKey('courtName'),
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
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'active', child: Text('Aktif')),
                  DropdownMenuItem(value: 'inactive', child: Text('Nonaktif')),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        if (value != null) setState(() => _status = value);
                      },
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
                    : const Text('Simpan Perubahan'),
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

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      await ApiService.updateCourt(
        courtId: widget.courtId,
        name: _nameController.text.trim(),
        sportType: _sportTypeController.text.trim(),
        description: _descriptionController.text,
        pricePerHour: int.parse(_priceController.text.trim()),
        status: _status,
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
