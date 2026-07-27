import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class AddressScreen extends StatelessWidget {
  const AddressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final list = auth.appUser?.addressList ?? [];

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Your Addresses"),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFDCEBFF), // light blue chip style
        elevation: 6,
        icon: const Icon(Icons.add, color: Color(0xFF0A2A47)),
        label: const Text(
          "Add Address",
          style: TextStyle(
            color: Color(0xFF0A2A47),
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: () {
          if (list.length >= 3) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("You can save only 3 addresses")),
            );
            return;
          }

          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => AddAddressScreen()),
          );
        },
      ),

      body: list.isEmpty
          ? const Center(
              child: Text(
                "No saved addresses",
                style: TextStyle(fontSize: 16, color: Colors.black54),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final a = list[i];

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              a["name"],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (a["isDefault"] == true)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                "Default",
                                style: TextStyle(
                                  color: Colors.blue.shade700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // LABEL CHIP (Home / Work / Other)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          a["title"] ?? "",
                          style: TextStyle(
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Address
                      Row(
                        children: [
                          const Text(
                            "Address: ",
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Expanded(child: Text(a["details"] ?? "")),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // City
                      if (a["city"] != null && a["city"].toString().isNotEmpty)
                        Row(
                          children: [
                            const Text(
                              "City: ",
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Expanded(child: Text(a["city"])),
                          ],
                        ),
                      const SizedBox(height: 6),

                      // Phone
                      Row(
                        children: [
                          const Text(
                            "Phone: ",
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Expanded(child: Text(a["phone"] ?? "")),
                        ],
                      ),
                      const SizedBox(height: 12),

                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.blue.shade700,
                            ),
                            child: Text(
                              a["isDefault"] == true
                                  ? "Default"
                                  : "Set as Default",
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onPressed: () async {
                              for (var item in list) {
                                item["isDefault"] = false;
                              }
                              list[i]["isDefault"] = true;
                              await auth.updateAddressList(List.from(list));
                            },
                          ),

                          Row(
                            children: [
                              IconButton(
                                tooltip: "Edit",
                                icon: const Icon(
                                  Icons.edit,
                                  color: Colors.black87,
                                ),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          AddAddressScreen(index: i, data: a),
                                    ),
                                  );
                                },
                              ),
                              IconButton(
                                tooltip: "Delete",
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () async {
                                  list.removeAt(i);
                                  await auth.updateAddressList(List.from(list));
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

Widget _row(String key, String value) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        "$key: ",
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
      Expanded(
        child: Text(
          value,
          style: const TextStyle(fontSize: 15, color: Colors.black87),
        ),
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// ADD / EDIT ADDRESS SCREEN (VALIDATIONS FIXED)
// ---------------------------------------------------------------------------

class AddAddressScreen extends StatefulWidget {
  final int? index;
  final Map<String, dynamic>? data;

  const AddAddressScreen({super.key, this.index, this.data});

  @override
  State<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends State<AddAddressScreen> {
  final _formKey = GlobalKey<FormState>();

  final fullName = TextEditingController();
  // final title = TextEditingController(); // Removed controller
  String selectedLabel = 'Home'; // Added state variable
  final details = TextEditingController();
  final city = TextEditingController();
  final phone = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.data != null) {
      fullName.text = widget.data!["name"];
      selectedLabel = widget.data!["title"] ?? 'Home'; // Initialize from data
      details.text = widget.data!["details"];
      city.text = widget.data!["city"] ?? "";
      phone.text = widget.data!["phone"];
    }
  }

  bool isValidPakPhone(String number) {
    final regex = RegExp(r'^03[0-9]{9}$');
    return regex.hasMatch(number);
  }

  bool isValidPakAddress(String v) {
    return v.trim().length >= 10;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final list = auth.appUser?.addressList ?? [];

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text(widget.data == null ? "Add Address" : "Edit Address"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),

      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _box(
              TextFormField(
                controller: fullName,
                decoration: const InputDecoration(
                  labelText: "Recipient Name",
                  border: InputBorder.none,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
                ],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return "Required field";
                  if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(v.trim())) {
                    return "Only alphabets allowed";
                  }
                  if (v.trim().length < 3)
                    return "Minimum 3 characters required";
                  return null;
                },
              ),
            ),

            const SizedBox(height: 14),

            _box(
              DropdownButtonFormField<String>(
                initialValue: selectedLabel,
                decoration: const InputDecoration(
                  labelText: "Label",
                  border: InputBorder.none,
                ),
                items: ['Home', 'Work', 'Other']
                    .map(
                      (label) =>
                          DropdownMenuItem(value: label, child: Text(label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => selectedLabel = v);
                },
              ),
            ),

            const SizedBox(height: 14),

            _box(
              TextFormField(
                controller: details,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: "Full Address",
                  border: InputBorder.none,
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return "Full address is required";
                  }

                  final value = v.trim();

                  if (value.length < 10) {
                    return "Minimum 10 characters required";
                  }

                  if (value.length > 50) {
                    return "Maximum 50 characters allowed";
                  }

                  // Check: address cannot be only numbers
                  if (RegExp(r'^[0-9]+$').hasMatch(value)) {
                    return "Address cannot be only numbers";
                  }

                  // Allowed characters: letters, numbers, spaces, , . / # -
                  if (!RegExp(r'^[a-zA-Z0-9 ,./#\-]+$').hasMatch(value)) {
                    return "Invalid characters in address";
                  }

                  return null;
                },
              ),
            ),

            const SizedBox(height: 14),

            _box(
              TextFormField(
                controller: city,
                decoration: const InputDecoration(
                  labelText: "City",
                  border: InputBorder.none,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
                ],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return "City is required";
                  }

                  final value = v.trim();

                  // minimum 3 alphabets
                  if (value.length < 3) {
                    return "Minimum 3 letters required";
                  }

                  // must be alphabets only (space allowed)
                  if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(value)) {
                    return "Only alphabets allowed";
                  }

                  return null;
                },
              ),
            ),

            const SizedBox(height: 14),

            _box(
              TextFormField(
                controller: phone,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(11),
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  labelText: "Phone (03xxxxxxxxx)",
                  border: InputBorder.none,
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return "Phone is required";
                  if (!isValidPakPhone(v)) {
                    return "Enter valid Pakistani number";
                  }
                  return null;
                },
              ),
            ),

            const SizedBox(height: 24),

            // Replace the old SizedBox/FilledButton block with this:
            SizedBox(
              height: 56,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.save, color: Color(0xFF0A2A47)),
                label: const Text(
                  "Save",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(
                    0xFFDCEBFF,
                  ), // same as Add Address FAB
                  foregroundColor: const Color(0xFF0A2A47),
                  elevation: 6,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;

                  final newData = {
                    "name": fullName.text.trim(),
                    "title": selectedLabel, // Use selectedLabel
                    "details": details.text.trim(),
                    "city": city.text.trim(),
                    "phone": phone.text.trim(),
                    "isDefault": widget.data?["isDefault"] ?? false,
                  };

                  if (widget.index == null) {
                    list.add(newData);
                  } else {
                    list[widget.index!] = newData;
                  }

                  await auth.updateAddressList(List.from(list));

                  if (mounted) Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _box(Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black12.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
