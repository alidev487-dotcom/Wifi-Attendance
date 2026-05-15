import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../data/models/user_model.dart';
import '../../../providers/app_providers.dart';

class EmployeeFormScreen extends ConsumerStatefulWidget {
  final String? employeeId;
  const EmployeeFormScreen({super.key, this.employeeId});

  @override
  ConsumerState<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends ConsumerState<EmployeeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _empIdController = TextEditingController();
  final _departmentController = TextEditingController();
  final _designationController = TextEditingController();
  String _role = 'employee';
  bool _isActive = true;
  bool _isLoading = false;
  bool _isFetching = true;
  String? _error;

  // Face photo management
  String? _existingFaceImageUrl;
  bool _faceRegistered = false;
  File? _newPhotoFile;

  @override
  void initState() {
    super.initState();
    if (widget.employeeId != null) {
      _loadEmployee();
    } else {
      setState(() => _isFetching = false);
    }
  }

  Future<void> _loadEmployee() async {
    final doc = await FirebaseFirestore.instance
        .collection(AppConfig.colUsers)
        .doc(widget.employeeId)
        .get();
    if (doc.exists) {
      final user = UserModel.fromFirestore(doc);
      _nameController.text = user.name;
      _emailController.text = user.email;
      _phoneController.text = user.phone ?? '';
      _empIdController.text = user.employeeId;
      _departmentController.text = user.department ?? '';
      _designationController.text = user.designation ?? '';
      _role = user.role;
      _isActive = user.isActive;
      _existingFaceImageUrl = user.faceImageUrl;
      _faceRegistered = user.faceRegistered;
    }
    setState(() => _isFetching = false);
  }

  @override
  void dispose() {
    _nameController.dispose(); _emailController.dispose();
    _phoneController.dispose(); _empIdController.dispose();
    _departmentController.dispose(); _designationController.dispose();
    super.dispose();
  }

  Future<void> _pickNewPhoto(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );
    if (picked != null) {
      setState(() => _newPhotoFile = File(picked.path));
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Update Face Photo',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                title: const Text('Take Photo'),
                onTap: () { Navigator.pop(context); _pickNewPhoto(ImageSource.camera); },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
                title: const Text('Choose from Gallery'),
                onTap: () { Navigator.pop(context); _pickNewPhoto(ImageSource.gallery); },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isLoading = true; _error = null; });

    try {
      final adminUser = ref.read(currentUserStreamProvider).maybeWhen(data: (v) => v, orElse: () => null);
      if (adminUser == null) { setState(() { _isLoading = false; _error = 'Not logged in.'; }); return; }
      String? updatedFaceImageUrl;
      bool updatedFaceRegistered = _faceRegistered;

      // Upload new face photo if selected
      if (_newPhotoFile != null) {
        final uid = widget.employeeId ?? DateTime.now().millisecondsSinceEpoch.toString();
        final storageRef = FirebaseStorage.instance.ref('face_photos/$uid.jpg');
        await storageRef.putFile(
          _newPhotoFile!,
          SettableMetadata(contentType: 'image/jpeg'),
        );
        updatedFaceImageUrl = await storageRef.getDownloadURL();
        updatedFaceRegistered = true;
      }

      if (widget.employeeId != null) {
        final updateData = <String, dynamic>{
          'name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'role': _role,
          'department': _departmentController.text.trim(),
          'designation': _designationController.text.trim(),
          'isActive': _isActive,
          'faceRegistered': updatedFaceRegistered,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (updatedFaceImageUrl != null) {
          updateData['faceImageUrl'] = updatedFaceImageUrl;
        }
        await FirebaseFirestore.instance
            .collection(AppConfig.colUsers)
            .doc(widget.employeeId)
            .update(updateData);
      } else {
        await FirebaseFirestore.instance.collection(AppConfig.colUsers).add({
          'companyId': adminUser.companyId,
          'name': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'phone': _phoneController.text.trim(),
          'employeeId': _empIdController.text.trim(),
          'role': _role,
          'department': _departmentController.text.trim(),
          'designation': _designationController.text.trim(),
          'joiningDate': FieldValue.serverTimestamp(),
          'isActive': _isActive,
          'faceRegistered': updatedFaceRegistered,
          if (updatedFaceImageUrl != null) 'faceImageUrl': updatedFaceImageUrl,
          'faceEmbeddingRef': '',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved successfully!'), backgroundColor: AppColors.success),
        );
        context.pop();
      }
    } catch (e) {
      setState(() => _error = 'Error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.employeeId != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Employee' : 'Add Employee'),
      ),
      body: _isFetching
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(children: [
                  // ── Face Photo Section ──
                  Card(
                    elevation: 0,
                    color: const Color(0xFFF8FAFF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFFDDE3F0)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.face_rounded, color: AppColors.primary, size: 18),
                              const SizedBox(width: 8),
                              const Text(
                                'Face Photo',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: Color(0xFF1A1A2E),
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: (_faceRegistered || _newPhotoFile != null)
                                      ? const Color(0xFFE8F5E9)
                                      : const Color(0xFFFFF3E0),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  (_faceRegistered || _newPhotoFile != null)
                                      ? 'Registered'
                                      : 'Not Registered',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: (_faceRegistered || _newPhotoFile != null)
                                        ? const Color(0xFF4CAF50)
                                        : const Color(0xFFFF9800),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              // Photo preview
                              GestureDetector(
                                onTap: _showPhotoOptions,
                                child: Stack(
                                  children: [
                                    Container(
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: const Color(0xFFE8F0FE),
                                        border: Border.all(
                                          color: AppColors.primary,
                                          width: 2,
                                        ),
                                      ),
                                      child: ClipOval(
                                        child: _newPhotoFile != null
                                            ? Image.file(_newPhotoFile!, fit: BoxFit.cover)
                                            : (_existingFaceImageUrl != null && _existingFaceImageUrl!.isNotEmpty)
                                                ? CachedNetworkImage(
                                                    imageUrl: _existingFaceImageUrl!,
                                                    fit: BoxFit.cover,
                                                    placeholder: (_, __) => const Center(
                                                      child: CircularProgressIndicator(strokeWidth: 2),
                                                    ),
                                                    errorWidget: (_, __, ___) => const Icon(
                                                      Icons.person_rounded,
                                                      size: 40,
                                                      color: AppColors.primary,
                                                    ),
                                                  )
                                                : const Icon(
                                                    Icons.person_rounded,
                                                    size: 40,
                                                    color: AppColors.primary,
                                                  ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        width: 26,
                                        height: 26,
                                        decoration: const BoxDecoration(
                                          color: AppColors.primary,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.edit_rounded,
                                            color: Colors.white, size: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _newPhotoFile != null
                                          ? 'New photo selected'
                                          : (_existingFaceImageUrl != null && _existingFaceImageUrl!.isNotEmpty)
                                              ? 'Face photo on file'
                                              : 'No face photo yet',
                                      style: const TextStyle(
                                          fontSize: 13, color: Color(0xFF1A1A2E),
                                          fontWeight: FontWeight.w500),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Tap photo to update.\nUsed for face recognition attendance.',
                                      style: TextStyle(fontSize: 11, color: Color(0xFF5A6A8A)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (_newPhotoFile != null) ...[
                            const SizedBox(height: 8),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.red,
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              icon: const Icon(Icons.close_rounded, size: 14),
                              label: const Text('Cancel new photo', style: TextStyle(fontSize: 12)),
                              onPressed: () => setState(() => _newPhotoFile = null),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Account Status (Approval) ──
                  if (isEdit) ...[
                    Card(
                      elevation: 0,
                      color: _isActive
                          ? const Color(0xFFE8F5E9)
                          : const Color(0xFFFFF3E0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: _isActive
                              ? const Color(0xFF4CAF50)
                              : const Color(0xFFFF9800),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            _isActive ? 'Account Active (Approved)' : 'Pending Approval',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: _isActive
                                  ? const Color(0xFF4CAF50)
                                  : const Color(0xFFFF9800),
                            ),
                          ),
                          subtitle: Text(
                            _isActive
                                ? 'Employee can log in and mark attendance'
                                : 'Employee cannot log in until approved',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF5A6A8A)),
                          ),
                          value: _isActive,
                          activeColor: const Color(0xFF4CAF50),
                          onChanged: (v) => setState(() => _isActive = v),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // ── Fields ──
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                    validator: (v) => v?.isEmpty == true ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    enabled: !isEdit,
                    validator: (v) => v?.contains('@') == false ? 'Invalid email' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(labelText: 'Phone'),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _empIdController,
                    decoration: const InputDecoration(labelText: 'Employee ID'),
                    enabled: !isEdit,
                    validator: (v) => v?.isEmpty == true ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _departmentController,
                    decoration: const InputDecoration(labelText: 'Department'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _designationController,
                    decoration: const InputDecoration(labelText: 'Designation'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _role,
                    decoration: const InputDecoration(labelText: 'Role'),
                    items: const [
                      DropdownMenuItem(value: 'employee', child: Text('Employee')),
                      DropdownMenuItem(value: 'hr', child: Text('HR')),
                      DropdownMenuItem(value: 'admin', child: Text('Admin')),
                    ],
                    onChanged: (v) => setState(() => _role = v!),
                  ),
                  if (!isEdit) ...[
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text('Active'),
                      value: _isActive,
                      onChanged: (v) => setState(() => _isActive = v),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: AppColors.error)),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _save,
                      child: _isLoading
                          ? const SizedBox(height: 20, width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Save'),
                    ),
                  ),
                ]),
              ),
            ),
    );
  }
}


