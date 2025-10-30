import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'common_layout.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final User? user = FirebaseAuth.instance.currentUser;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _nicController = TextEditingController();
  final TextEditingController _vehicleController = TextEditingController();
  final TextEditingController _medicalNotesController = TextEditingController();

  String? _selectedBloodGroup;
  bool _isLoading = true;
  bool _isEditing = false;

  final List<String> bloodGroups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    if (user == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('safemate').doc(user!.uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        _emailController.text = data['email'] ?? '';
        _nameController.text = data['full_name'] ?? '';
        _nicController.text = data['nic'] ?? '';
        _vehicleController.text = data['vehicle_number'] ?? '';
        _medicalNotesController.text = data['medical_notes'] ?? '';
        _selectedBloodGroup = data['blood_group'];
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load profile: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveProfile() async {
    if (user == null) return;

    final email = _emailController.text.trim();
    final fullName = _nameController.text.trim();
    final nic = _nicController.text.trim();
    final vehicleNumber = _vehicleController.text.trim();
    final medicalNotes = _medicalNotesController.text.trim();
    final bloodGroup = _selectedBloodGroup;

    if (email.isEmpty ||
        fullName.isEmpty ||
        nic.isEmpty ||
        vehicleNumber.isEmpty ||
        bloodGroup == null ||
        bloodGroup.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields')),
      );
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('safemate').doc(user!.uid).set({
        'email': email,
        'full_name': fullName,
        'nic': nic,
        'vehicle_number': vehicleNumber,
        'medical_notes': medicalNotes,
        'blood_group': bloodGroup,
        'created_at': FieldValue.serverTimestamp(), // optional: update timestamp
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile saved successfully')),
      );
      setState(() {
        _isEditing = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving profile: $e')),
      );
    }
  }

  void _cancelEditing() {
    // Reset fields to original data
    _loadUserProfile();
    setState(() {
      _isEditing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return CommonLayout(
      selectedIndex: 1,
      body: Container(
        width: double.infinity,
        height: MediaQuery.of(context).size.height,
        padding: const EdgeInsets.all(16.0),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.redAccent, Colors.black],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Colors.white))
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 40),
                    Text(
                      _isEditing ? 'Edit Profile' : 'Your Profile',
                      style: const TextStyle(
                          fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),

                    // Email
                    _isEditing
                        ? _buildInputField(_emailController, 'Email')
                        : _buildDisplayField('Email', _emailController.text),

                    const SizedBox(height: 10),

                    // Full Name
                    _isEditing
                        ? _buildInputField(_nameController, 'Full Name')
                        : _buildDisplayField('Full Name', _nameController.text),

                    const SizedBox(height: 10),

                    // NIC
                    _isEditing
                        ? _buildInputField(_nicController, 'NIC')
                        : _buildDisplayField('NIC', _nicController.text),

                    const SizedBox(height: 10),

                    // Vehicle Number
                    _isEditing
                        ? _buildInputField(_vehicleController, 'Vehicle Number')
                        : _buildDisplayField('Vehicle Number', _vehicleController.text),

                    const SizedBox(height: 10),

                    // Blood Group
                    _isEditing
                        ? DropdownButtonFormField<String>(
                            value: _selectedBloodGroup,
                            decoration: InputDecoration(
                              labelText: 'Blood Group',
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.2),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              labelStyle: const TextStyle(color: Colors.white),
                            ),
                            dropdownColor: Colors.black87,
                            style: const TextStyle(color: Colors.white),
                            items: bloodGroups
                                .map((group) => DropdownMenuItem(
                                      value: group,
                                      child: Text(group),
                                    ))
                                .toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedBloodGroup = value;
                              });
                            },
                          )
                        : _buildDisplayField('Blood Group', _selectedBloodGroup ?? ''),

                    const SizedBox(height: 10),

                    // Medical Notes
                    _isEditing
                        ? _buildInputField(_medicalNotesController,
                            'Medical Notes / Allergies / Disabilities',
                            maxLines: 4, hintColor: Colors.white70)
                        : _buildDisplayField('Medical Notes', _medicalNotesController.text),

                    const SizedBox(height: 20),

                    // Buttons
                    _isEditing
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              ElevatedButton(
                                onPressed: _saveProfile,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                ),
                                child:
                                    const Text('Save', style: TextStyle(color: Colors.black)),
                              ),
                              ElevatedButton(
                                onPressed: _cancelEditing,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.grey[700],
                                ),
                                child:
                                    const Text('Cancel', style: TextStyle(color: Colors.white)),
                              ),
                            ],
                          )
                        : ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _isEditing = true;
                              });
                            },
                            child: const Text('Edit Profile'),
                          ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildInputField(TextEditingController controller, String label,
      {int maxLines = 1, Color hintColor = Colors.white70}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: TextStyle(color: hintColor),
        filled: true,
        fillColor: Colors.white.withOpacity(0.2),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildDisplayField(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: RichText(
        text: TextSpan(
          text: '$label: ',
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
          children: [
            TextSpan(
              text: value.isNotEmpty ? value : 'Not set',
              style: const TextStyle(fontWeight: FontWeight.normal),
            ),
          ],
        ),
      ),
    );
  }
}
