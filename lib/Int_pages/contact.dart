import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';
import 'common_layout.dart';

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final TextEditingController _nameController = TextEditingController();
  String _phoneNumber = '';
  int _selectedOrder = 1;
  final User? user = FirebaseAuth.instance.currentUser;

  Future<void> _addContact() async {
    final ownerName = _nameController.text.trim();
    final uid = user?.uid;

    if (_phoneNumber.isEmpty || ownerName.isEmpty || uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter all fields')),
      );
      return;
    }

    try {
      // Check for duplicate priority
      final existingOrder = await FirebaseFirestore.instance
          .collection('contact')
          .where('uid', isEqualTo: uid)
          .where('order', isEqualTo: _selectedOrder)
          .get();

      if (existingOrder.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This priority is already used')),
        );
        return;
      }

      // Add contact
      await FirebaseFirestore.instance.collection('contact').add({
        'number': _phoneNumber,
        'owner_name': ownerName,
        'uid': uid,
        'order': _selectedOrder,
      });

      _nameController.clear();
      _phoneNumber = '';
      _selectedOrder = 1;
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _deleteContact(String id) async {
    try {
      await FirebaseFirestore.instance.collection('contact').doc(id).delete();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error deleting: $e')),
      );
    }
  }

  Future<void> _swapOrder(DocumentSnapshot a, DocumentSnapshot b) async {
    final orderA = a['order'];
    final orderB = b['order'];

    final batch = FirebaseFirestore.instance.batch();
    batch.update(a.reference, {'order': orderB});
    batch.update(b.reference, {'order': orderA});

    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    return CommonLayout(
      selectedIndex: 2,
      body: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.redAccent, Colors.black],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 40),
            const Text(
              'Manage Your Emergency Contacts',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Owner Name',
                labelStyle: const TextStyle(color: Colors.white70),
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: Colors.white.withOpacity(0.2),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            InternationalPhoneNumberInput(
              onInputChanged: (PhoneNumber number) {
                _phoneNumber = number.phoneNumber ?? '';
              },
              selectorConfig: const SelectorConfig(
                selectorType: PhoneInputSelectorType.DROPDOWN,
              ),
              initialValue: PhoneNumber(isoCode: 'LK'),
              inputDecoration: InputDecoration(
                labelText: 'Phone Number',
                labelStyle: const TextStyle(color: Colors.white70),
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: Colors.white.withOpacity(0.2),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              keyboardType: TextInputType.phone,
              inputBorder: const OutlineInputBorder(
                borderSide: BorderSide.none,
              ),
              textStyle: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('Priority:',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                const SizedBox(width: 10),
                DropdownButton<int>(
                  value: _selectedOrder,
                  dropdownColor: Colors.white,
                  items: [1, 2, 3].map((int value) {
                    return DropdownMenuItem<int>(
                      value: value,
                      child: Text('Priority $value'),
                    );
                  }).toList(),
                  onChanged: (int? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _selectedOrder = newValue;
                      });
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _addContact,
              child: const Text('Add Contact'),
            ),
            const SizedBox(height: 20),
            const Text(
              'Your Contacts',
              style: TextStyle(fontSize: 18, color: Colors.white),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: user == null
                  ? const Center(
                      child: Text('Please log in to see contacts',
                          style: TextStyle(color: Colors.white)),
                    )
                  : StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('contact')
                          .where('uid', isEqualTo: user!.uid)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Center(
                            child: Text('Error loading contacts',
                                style: TextStyle(color: Colors.white)),
                          );
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }

                        final docs = snapshot.data!.docs;
                        docs.sort((a, b) =>
                            (a['order'] as int).compareTo(b['order'] as int));

                        if (docs.isEmpty) {
                          return const Center(
                            child: Text('No contacts added yet',
                                style: TextStyle(color: Colors.white)),
                          );
                        }

                        return ListView.builder(
                          itemCount: docs.length,
                          itemBuilder: (context, index) {
                            final data =
                                docs[index].data() as Map<String, dynamic>;
                            final id = docs[index].id;
                            final number = data['number'] ?? '';
                            final ownerName = data['owner_name'] ?? 'Unknown';
                            final order = data['order'] ?? index + 1;

                            return Card(
                              child: ListTile(
                                title: Text('$order. $ownerName'),
                                subtitle: Text(number),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.arrow_upward),
                                      onPressed: index > 0
                                          ? () => _swapOrder(
                                              docs[index], docs[index - 1])
                                          : null,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.arrow_downward),
                                      onPressed: index < docs.length - 1
                                          ? () => _swapOrder(
                                              docs[index], docs[index + 1])
                                          : null,
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red),
                                      onPressed: () => _deleteContact(id),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
