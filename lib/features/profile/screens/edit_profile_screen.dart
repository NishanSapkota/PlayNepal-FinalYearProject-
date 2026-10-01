import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/services/api_service.dart';
import '../../auth/validators/auth_validators.dart';
import '../../auth/widgets/auth_text_field.dart';
import '../../auth/widgets/primary_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, this.user});

  final AuthUser? user;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user?.fullName ?? '');
    _emailController = TextEditingController(text: widget.user?.email ?? '');
    _phoneController = TextEditingController(
      text: widget.user?.phone != null
          ? AuthValidators.normalizeNepalPhone(widget.user!.phone)
          : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final user = widget.user;
    if (user == null || user.id.isEmpty) {
      setState(() => _errorMessage = 'User session is invalid. Please log in again.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final formattedPhone = _phoneController.text.trim().isNotEmpty
          ? AuthValidators.toE164Nepal(_phoneController.text.trim())
          : '';

      final response = await ApiService.updateProfile(
        userId: user.id,
        token: user.token ?? '',
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: formattedPhone,
      );

      final userData = response['user'] as Map<String, dynamic>? ?? {};

      final updatedUser = user.copyWith(
        fullName: userData['fullName']?.toString() ?? _nameController.text.trim(),
        email: userData['email']?.toString() ?? _emailController.text.trim(),
        phone: userData['phone']?.toString() ?? formattedPhone,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.pitch,
          content: Text('Profile updated successfully!'),
        ),
      );

      Navigator.of(context).pop(updatedUser);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.sand,
      appBar: AppBar(
        title: const Text('Edit Profile'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: AppColors.error, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              AuthTextField(
                controller: _nameController,
                label: 'Full Name',
                hint: 'Enter your full name',
                prefixIcon: Icons.person_outline,
                textInputAction: TextInputAction.next,
                validator: AuthValidators.fullName,
              ),
              const SizedBox(height: 16),
              AuthTextField(
                controller: _emailController,
                label: 'Email Address',
                hint: 'name@example.com',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: AuthValidators.email,
              ),
              const SizedBox(height: 16),
              AuthTextField(
                controller: _phoneController,
                label: 'Phone Number',
                hint: '9812345678',
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                prefix: const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Text(
                    '+977',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                validator: AuthValidators.nepalPhone,
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Save Changes',
                isLoading: _isLoading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
