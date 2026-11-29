
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/profile_service.dart';

class EditProfilePage extends StatefulWidget {
  final ProfileData profile;

  const EditProfilePage({
    super.key,
    required this.profile,
  });

  @override
  State<EditProfilePage> createState() =>
      _EditProfilePageState();
}

class _EditProfilePageState
    extends State<EditProfilePage> {

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  bool _loading = false;

  static const _navy = Color(0xFF0B1F3A);
  static const _blue = Color(0xFF2459E8);
  static const _bg = Color(0xFFF5F7FA);

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.profile.name,
    );

    _phoneController = TextEditingController(
      text: widget.profile.phone,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_loading || !_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _loading = true);

    try {
      await ProfileService.updateProfile(
        fullName: _nameController.text,
        phone: _phoneController.text,
      );

      if (!mounted) return;

      Navigator.pop(context, true);

    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AuthService.friendlyError(e),
          ),
        ),
      );

    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  InputDecoration _decoration(
    String label,
    IconData icon, {
    bool readOnly = false,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: _blue),
      filled: true,
      fillColor: readOnly
          ? const Color(0xFFE9EDF3)
          : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,

      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        centerTitle: true,
        title: const Text(
          'Akun Saya',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 520,
            ),

            child: Form(
              key: _formKey,

              child: ListView(
                padding: const EdgeInsets.all(20),

                children: [

                  Center(
                    child: Container(
                      width: 80,
                      height: 80,
                      alignment: Alignment.center,

                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(25),

                        gradient: const LinearGradient(
                          colors: [_navy, _blue],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),

                      child: Text(
                        widget.profile.initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    widget.profile.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Nama lengkap
                  TextFormField(
                    controller: _nameController,
                    enabled: !_loading,
                    decoration: _decoration(
                      'Nama lengkap',
                      Icons.person_outline,
                    ),
                    validator: (value) {
                      if (value == null ||
                          value.trim().isEmpty) {
                        return 'Nama lengkap wajib diisi';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  // Username
                  TextFormField(
                    initialValue: widget.profile.username,
                    readOnly: true,
                    decoration: _decoration(
                      'Username',
                      Icons.alternate_email,
                      readOnly: true,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Email
                  TextFormField(
                    initialValue: widget.profile.email,
                    readOnly: true,
                    decoration: _decoration(
                      'Email',
                      Icons.email_outlined,
                      readOnly: true,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Nomor telepon
                  TextFormField(
                    controller: _phoneController,
                    enabled: !_loading,
                    keyboardType: TextInputType.phone,
                    decoration: _decoration(
                      'Nomor telepon',
                      Icons.phone_outlined,
                    ),

                    validator: (value) {
                      final phone = (value ?? '')
                          .trim()
                          .replaceAll(RegExp(r'[\s-]'), '');

                      if (phone.isEmpty) {
                        return 'Nomor telepon wajib diisi';
                      }

                      if (!RegExp(r'^\+?[0-9]+$')
                          .hasMatch(phone)) {
                        return 'Nomor telepon tidak valid';
                      }

                      final normalized =
                          AuthService.normalizePhone(phone);

                      final digitCount = normalized
                          .replaceAll('+', '')
                          .length;

                      if (digitCount < 10 ||
                          digitCount > 15) {
                        return 'Nomor telepon harus 10–15 digit';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 30),

                  FilledButton(
                    onPressed: _loading
                        ? null
                        : _saveProfile,

                    style: FilledButton.styleFrom(
                      backgroundColor: _blue,
                      minimumSize:
                          const Size(double.infinity, 50),

                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                    ),

                    child: Text(
                      _loading
                          ? 'Menyimpan...'
                          : 'Simpan Perubahan',

                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}