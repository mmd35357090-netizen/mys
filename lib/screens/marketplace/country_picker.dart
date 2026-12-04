import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'countries.dart';
import 'mp_widgets.dart';

/// Pick one country. Returns its 2-letter code, or null when closed.
Future<String?> pickCountry({String? selected}) {
  return Get.bottomSheet<String>(
      _CountrySheet(multi: false, selected: {if (selected != null) selected}),
      isScrollControlled: true);
}

/// Pick several countries. [exclude] is hidden (the seller's own country).
Future<List<String>?> pickCountries({Set<String>? selected, String? exclude}) {
  return Get.bottomSheet<List<String>>(
      _CountrySheet(multi: true, selected: selected ?? {}, exclude: exclude),
      isScrollControlled: true);
}

class _CountrySheet extends StatefulWidget {
  final bool multi;
  final Set<String> selected;
  final String? exclude;
  const _CountrySheet({required this.multi, required this.selected, this.exclude});

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  late final Set<String> sel = {...widget.selected};
  String q = '';

  void toggle(String c) => setState(() {
        if (!sel.remove(c)) sel.add(c);
      });

  @override
  Widget build(BuildContext context) {
    final list = kCountries
        .where((c) =>
            c[0] != widget.exclude &&
            (q.isEmpty || c[1].toLowerCase().contains(q) || c[0].toLowerCase() == q))
        .toList();
    return SafeArea(
        child: Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
          color: AppColorConstants.backgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18))),
      child: Column(children: [
        const SizedBox(height: 10),
        Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2))),
        Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
                onChanged: (v) => setState(() => q = v.trim().toLowerCase()),
                decoration: InputDecoration(
                    hintText: 'Search country',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))))),
        Expanded(
            child: ListView.builder(
                itemCount: list.length,
                itemBuilder: (c, i) {
                  final e = list[i];
                  final on = sel.contains(e[0]);
                  return ListTile(
                      dense: true,
                      leading: Text(countryFlag(e[0]), style: const TextStyle(fontSize: 22)),
                      title: Text(e[1]),
                      trailing: widget.multi
                          ? Checkbox(value: on, onChanged: (_) => toggle(e[0]))
                          : (on ? const Icon(Icons.check, color: Colors.green) : null),
                      onTap: () => widget.multi ? toggle(e[0]) : Get.back(result: e[0]));
                })),
        if (widget.multi)
          Padding(
              padding: const EdgeInsets.all(12),
              child: mpButton('Done (${sel.length})', () => Get.back(result: sel.toList()))),
      ]),
    ));
  }
}
