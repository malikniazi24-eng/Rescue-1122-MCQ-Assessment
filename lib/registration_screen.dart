import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'candidate_storage.dart';
import 'login_screen.dart';
import 'signature_footer.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  static const List<String> _punjabDistricts = [
    'Sheikhupura',
    'Lahore',
    'Rawalpindi',
    'Faisalabad',
    'Multan',
    'Gujranwala',
    'Sialkot',
    'Bahawalpur',
    'Sargodha',
    'Sahiwal',
    'DG Khan',
    'Jhelum',
    'Attock',
    'Chakwal',
    'Mianwali',
    'Bhakkar',
    'Khushab',
    'Hafizabad',
    'Mandi Bahauddin',
    'Narowal',
    'Kasur',
    'Nankana Sahib',
    'Okara',
    'Pakpattan',
    'Vehari',
    'Khanewal',
    'Lodhran',
    'Muzaffargarh',
    'Kot Addu',
    'Layyah',
    'Rajanpur',
    'Rahim Yar Khan',
    'Toba Tek Singh',
    'Jhang',
    'Chiniot',
    'Bahawalnagar',
  ];

  static const List<String> _registrationDesignations = [
    'RSO',
    'SC',
    'SI',
    'LFR',
    'JCO',
    'FDR',
    'EMT',
    'HTV',
    'LTV',
    'Community Member',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _contactController = TextEditingController();
  final _employeeCodeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _selectedDesignation = _registrationDesignations.first;
  String _selectedDistrict = 'Sheikhupura';
  bool _isSaving = false;

  bool get _isCommunityMember => _selectedDesignation == 'Community Member';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    _employeeCodeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _registerCandidate() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final contactNumber = _contactController.text.trim();
    final rawEmpCode = _employeeCodeController.text.trim();
    final employeeCode =
        _isCommunityMember && rawEmpCode.isEmpty ? 'N/A' : rawEmpCode;
    final password = _passwordController.text;

    setState(() => _isSaving = true);

    try {
      await CandidateStorage.saveCandidate(
        name: name,
        email: email,
        password: password,
      );

      await FirebaseFirestore.instance
          .collection('candidates')
          .doc(email.toLowerCase())
          .set({
        'name': name,
        'email': email,
        'contactNumber': contactNumber,
        'designation': _selectedDesignation,
        'employeeCode': employeeCode,
        'district': _selectedDistrict,
        'registeredAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.green,
          content: Text('Registration complete! Please log in.'),
        ),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => LoginScreen(
            prefilledEmail: email,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text('Registration error: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Candidate Registration')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Create Candidate Account',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 6),
                  const Text('Fill in your details below to register.'),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _nameController,
                    enabled: !_isSaving,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter your name'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _emailController,
                    enabled: !_isSaving,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final email = v?.trim() ?? '';
                      final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                      if (email.isEmpty) return 'Enter your email';
                      if (!regex.hasMatch(email)) return 'Enter a valid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _contactController,
                    enabled: !_isSaving,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Contact Number',
                      hintText: 'e.g. 03024027069',
                      prefixIcon: Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      final digitsOnly =
                          (v ?? '').replaceAll(RegExp(r'[\s\-]'), '');
                      if (digitsOnly.isEmpty) {
                        return 'Enter your contact number';
                      }
                      final pkMobile = RegExp(r'^(03\d{9}|\+923\d{9})$');
                      if (!pkMobile.hasMatch(digitsOnly)) {
                        return 'Enter a valid mobile number (e.g. 03024027069)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedDesignation,
                    decoration: const InputDecoration(
                      labelText: 'Designation',
                      prefixIcon: Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: _registrationDesignations
                        .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                        .toList(),
                    onChanged: _isSaving
                        ? null
                        : (val) {
                            if (val != null) {
                              setState(() => _selectedDesignation = val);
                            }
                          },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _employeeCodeController,
                    enabled: !_isSaving,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: _isCommunityMember
                          ? 'Employee Code (Optional for Community Member)'
                          : 'Employee Code',
                      prefixIcon: const Icon(Icons.numbers_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (_isCommunityMember) return null;
                      if (v == null || v.trim().isEmpty) {
                        return 'Enter employee code';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedDistrict,
                    decoration: const InputDecoration(
                      labelText: 'District',
                      prefixIcon: Icon(Icons.location_city_outlined),
                      border: OutlineInputBorder(),
                    ),
                    items: _punjabDistricts
                        .map((dist) =>
                            DropdownMenuItem(value: dist, child: Text(dist)))
                        .toList(),
                    onChanged: _isSaving
                        ? null
                        : (val) {
                            if (val != null) {
                              setState(() => _selectedDistrict = val);
                            }
                          },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _passwordController,
                    enabled: !_isSaving,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Create Password',
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.length < 4)
                        ? 'Password must be at least 4 characters'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _confirmPasswordController,
                    enabled: !_isSaving,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirm Password',
                      prefixIcon: Icon(Icons.lock_reset_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return 'Confirm your password';
                      }
                      if (v != _passwordController.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _registerCandidate,
                    icon: const Icon(Icons.person_add_alt_1),
                    label: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14.0),
                      child: Text(
                        _isSaving ? 'Registering...' : 'Complete Registration',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const AppSignatureFooter(),
          ],
        ),
      ),
    );
  }
}