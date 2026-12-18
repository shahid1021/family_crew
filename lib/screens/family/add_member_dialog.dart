import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../models/family_member.dart';
import '../../services/app_state.dart';
import '../../theme/app_theme.dart';

class AddMemberDialog extends StatefulWidget {
  const AddMemberDialog({super.key});

  @override
  State<AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends State<AddMemberDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _relationController = TextEditingController();
  final _phoneController = TextEditingController();
  final _albumUrlController = TextEditingController();
  DateTime _dob = DateTime(1995, 1, 1);
  MemberCategory _category = MemberCategory.family;
  int _generation = 1;
  bool _generationEditedManually = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _relationController.dispose();
    _phoneController.dispose();
    _albumUrlController.dispose();
    super.dispose();
  }

  void _onRelationshipChanged(String value) {
    if (_generationEditedManually) return;
    final lower = value.trim().toLowerCase();
    int? inferred;
    if (lower.contains('grand')) {
      inferred = -1;
    } else if (lower.contains('father') ||
        lower.contains('mother') ||
        lower.contains('dad') ||
        lower.contains('mom') ||
        lower.contains('amma') ||
        lower.contains('abba') ||
        lower.contains('uncle') ||
        lower.contains('aunt')) {
      inferred = 0;
    } else if (lower.contains('son') ||
        lower.contains('daughter') ||
        lower.contains('child') ||
        lower.contains('nephew') ||
        lower.contains('niece')) {
      inferred = 2;
    } else if (lower.contains('brother') ||
        lower.contains('sister') ||
        lower.contains('cousin') ||
        lower.contains('spouse') ||
        lower.contains('husband') ||
        lower.contains('wife') ||
        lower == 'me') {
      inferred = 1;
    }
    if (inferred != null && inferred != _generation) {
      setState(() => _generation = inferred!);
    }
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _dob = picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);

    final newMember = FamilyMember(
      id: const Uuid().v4(),
      fullName: _nameController.text.trim(),
      relationship: _relationController.text.trim(),
      category: _category,
      dateOfBirth: _dob,
      phoneNumber: _phoneController.text.trim().isNotEmpty
          ? _phoneController.text.trim()
          : '+1 555-0199',
      generation: _generation,
      googlePhotosAlbumUrl: _albumUrlController.text.trim(),
      avatarUrl:
          'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=150',
    );

    try {
      await AppState().addMemberAndSync(newMember);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${newMember.fullName} added to Family Crew!')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save member: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(22.0),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Add Family Member',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textDark,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppTheme.textGray),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _relationController,
                  onChanged: _onRelationshipChanged,
                  decoration: InputDecoration(
                    labelText: 'Relationship (e.g. Uncle, Cousin, Mother)',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter relationship' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone Number (for WhatsApp/Calls)',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _albumUrlController,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: 'Google Photos Album Link (optional)',
                    hintText: 'https://photos.app.goo.gl/...',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                // DOB Picker
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Date of Birth'),
                  subtitle: Text('${_dob.day}/${_dob.month}/${_dob.year}'),
                  trailing: const Icon(Icons.calendar_today_outlined,
                      color: AppTheme.primaryPurple),
                  onTap: _pickDob,
                ),
                const SizedBox(height: 12),
                // Category Dropdown
                DropdownButtonFormField<MemberCategory>(
                  initialValue: _category,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: MemberCategory.family, child: Text('Immediate Family')),
                    DropdownMenuItem(
                        value: MemberCategory.relatives, child: Text('Relatives')),
                    DropdownMenuItem(
                        value: MemberCategory.others, child: Text('Others')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _category = v);
                  },
                ),
                const SizedBox(height: 12),
                // Family Tree Generation Dropdown
                DropdownButtonFormField<int>(
                  key: ValueKey(_generation),
                  initialValue: _generation,
                  decoration: InputDecoration(
                    labelText: 'Tree Generation',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: -1, child: Text('Grandparents Tier')),
                    DropdownMenuItem(
                        value: 0, child: Text('Parents Tier')),
                    DropdownMenuItem(
                        value: 1, child: Text('My Generation (Siblings / Me)')),
                    DropdownMenuItem(
                        value: 2, child: Text('Children Tier')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _generation = v;
                        _generationEditedManually = true;
                      });
                    }
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Add Member'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
