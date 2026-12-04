import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'mp_widgets.dart';
import 'countries.dart';
import 'country_picker.dart';

/// Saved delivery addresses. In select mode, tapping an address returns it.
class AddressListScreen extends StatefulWidget {
  final bool select;
  const AddressListScreen({super.key, this.select = false});

  @override
  State<AddressListScreen> createState() => _AddressListScreenState();
}

class _AddressListScreenState extends State<AddressListScreen> {
  List<Map> items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final l = await EcomApi.addresses();
    if (!mounted) return;
    setState(() {
      items = l;
      loading = false;
    });
  }

  Future<void> edit([Map? a]) async {
    await Get.to(() => AddressFormScreen(address: a));
    load();
  }

  @override
  Widget build(BuildContext context) {
    return mpPage(
        widget.select ? 'Choose address' : 'Saved addresses',
        loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.all(16), children: [
                if (items.isEmpty)
                  const Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: Center(child: Text('No saved address yet.'))),
                for (final a in items)
                  mpCard(
                      onTap: widget.select ? () => Get.back(result: a) : null,
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.location_on_outlined),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Text('${a['label'] ?? ''}'.isEmpty ? 'Address' : '${a['label']}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(width: 8),
                            if (mpInt(a['is_default']) == 1) mpChip('Default', Colors.green),
                          ]),
                          const SizedBox(height: 4),
                          Text('${a['name']} · ${a['phone']}\n${a['address']}${'${a['city'] ?? ''}'.isEmpty ? '' : ', ${a['city']}'}'),
                          const SizedBox(height: 4),
                          Text(
                              '${a['country'] ?? ''}'.isEmpty
                                  ? 'Country missing: tap edit and choose it'
                                  : '${countryFlag('${a['country']}')} ${countryName('${a['country']}')}',
                              style: TextStyle(
                                  color: '${a['country'] ?? ''}'.isEmpty ? Colors.red : Colors.grey, fontSize: 12)),
                        ])),
                        Column(children: [
                          IconButton(onPressed: () => edit(a), icon: const Icon(Icons.edit_outlined, size: 20)),
                          IconButton(
                              onPressed: () async {
                                if (!await mpConfirm('Delete address?', 'This address will be removed.')) return;
                                await EcomApi.addressDelete(mpInt(a['id']));
                                load();
                              },
                              icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red)),
                        ]),
                      ])),
                const SizedBox(height: 6),
                mpButton('Add new address', () => edit()),
              ]));
  }
}

class AddressFormScreen extends StatefulWidget {
  final Map? address;
  const AddressFormScreen({super.key, this.address});

  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  late final label = TextEditingController(text: '${widget.address?['label'] ?? ''}');
  late final name = TextEditingController(text: '${widget.address?['name'] ?? ''}');
  late final phone = TextEditingController(text: '${widget.address?['phone'] ?? ''}');
  late final address = TextEditingController(text: '${widget.address?['address'] ?? ''}');
  late final city = TextEditingController(text: '${widget.address?['city'] ?? ''}');
  late String? country = '${widget.address?['country'] ?? ''}'.isEmpty ? null : '${widget.address!['country']}'.toUpperCase();
  late bool isDefault = mpInt(widget.address?['is_default']) == 1;
  bool saving = false;

  Future<void> save() async {
    if (saving) return;
    if (name.text.trim().isEmpty || phone.text.trim().isEmpty || address.text.trim().isEmpty) {
      AppUtil.showToast(message: 'Enter name, phone and address.', isSuccess: false);
      return;
    }
    if (country == null) {
      AppUtil.showToast(message: 'Choose the country.', isSuccess: false);
      return;
    }
    if (city.text.trim().isEmpty) {
      AppUtil.showToast(message: 'Enter the city.', isSuccess: false);
      return;
    }
    setState(() => saving = true);
    final ok = await EcomApi.addressSave({
      if (widget.address != null) 'id': mpInt(widget.address!['id']),
      'label': label.text.trim(),
      'name': name.text.trim(),
      'phone': phone.text.trim(),
      'address': address.text.trim(),
      'city': city.text.trim(),
      'country': country,
      'area': 'inside',
      'is_default': isDefault ? 1 : 0,
    });
    if (!mounted) return;
    setState(() => saving = false);
    if (ok) Get.back(result: true);
  }

  @override
  Widget build(BuildContext context) {
    return mpPage(
        widget.address == null ? 'New address' : 'Edit address',
        ListView(padding: const EdgeInsets.all(16), children: [
          mpField(label, 'Label (Home, Office…)'),
          mpField(name, 'Full name'),
          mpField(phone, 'Phone', type: TextInputType.phone),
          mpField(address, 'Full address', maxLines: 3),
          mpField(city, 'City'),
          mpCard(
              onTap: () async {
                final c = await pickCountry(selected: country);
                if (c != null) setState(() => country = c);
              },
              child: Row(children: [
                Text(country == null ? '🌍' : countryFlag(country), style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(child: Text(country == null ? 'Choose country' : countryName(country), style: const TextStyle(fontWeight: FontWeight.w600))),
                const Icon(Icons.chevron_right),
              ])),
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: isDefault,
              onChanged: (v) => setState(() => isDefault = v),
              title: const Text('Make this my default address')),
          const SizedBox(height: 8),
          mpButton(saving ? 'Saving…' : 'Save address', saving ? null : save),
        ]));
  }
}
