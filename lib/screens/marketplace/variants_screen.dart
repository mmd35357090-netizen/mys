import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/api_handler/apis/ecom_api.dart';
import 'mp_widgets.dart';
import 'mp_upload.dart';

String _san(String v) {
  final t = v.replaceAll(RegExp(r'[^\p{L}\p{N}\-/ ,.&+()]', unicode: true), '').trim();
  return t.length > 30 ? t.substring(0, 30).trim() : t;
}

const Map<String, List<String>> _suggest = {
  'colour': ['Red', 'Green', 'Blue', 'Black', 'White', 'Yellow', 'Pink', 'Orange', 'Purple', 'Grey', 'Brown'],
  'color': ['Red', 'Green', 'Blue', 'Black', 'White', 'Yellow', 'Pink', 'Orange', 'Purple', 'Grey', 'Brown'],
  'size': ['XS', 'S', 'M', 'L', 'XL', 'XXL', 'Free size', '36', '38', '40', '42', '44'],
  'material': ['Cotton', 'Leather', 'Silk', 'Wool', 'Plastic', 'Metal', 'Wood'],
  'storage': ['64GB', '128GB', '256GB', '512GB', '1TB'],
};
const List<String> _quickNames = ['Colour', 'Size', 'Material', 'Storage'];

class _Opt {
  final TextEditingController name = TextEditingController();
  final TextEditingController add = TextEditingController();
  final List<String> values = [];
}

class _Row {
  final TextEditingController stock = TextEditingController(text: '0');
  final TextEditingController price = TextEditingController();
  final TextEditingController sku = TextEditingController();
  MpUploaded? image; // newly uploaded
  String? imageFile; // already saved
  String? imageUrl;
}

/// Seller screen: define options (for example Colour, Size) and fill stock / price / image for every combination.
class VariantsScreen extends StatefulWidget {
  final int adId;
  final String title;
  /// Draft mode (new product, adId == 0): nothing is sent to the server; the screen returns the filled data.
  final bool draft;
  final Map? initial;
  final double draftPrice;
  const VariantsScreen(
      {super.key,
      required this.adId,
      required this.title,
      this.draft = false,
      this.initial,
      this.draftPrice = 0});

  @override
  State<VariantsScreen> createState() => _VariantsScreenState();
}

class _VariantsScreenState extends State<VariantsScreen> {
  bool loading = true;
  bool saving = false;
  double basePrice = 0;
  final List<_Opt> opts = [];
  final Map<String, _Row> rows = {};
  String? busyKey;
  String? defaultKey; // the option shown first to buyers
  final TextEditingController sizeGuide = TextEditingController();

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (widget.draft) {
      final ini = widget.initial;
      setState(() {
        loading = false;
        basePrice = widget.draftPrice;
        if (ini != null) {
          for (final o in (ini['options'] as List? ?? []).whereType<Map>()) {
            final x = _newOpt();
            x.name.text = '${o['name']}';
            x.values.addAll((o['values'] as List? ?? []).map((e) => '$e'));
            opts.add(x);
          }
          sizeGuide.text = '${ini['size_guide'] ?? ''}';
          final dk0 = '${ini['default_key'] ?? ''}';
          defaultKey = dk0.isEmpty ? null : dk0;
          final urls = (ini['urls'] is Map) ? ini['urls'] as Map : {};
          for (final v in (ini['variants'] as List? ?? []).whereType<Map>()) {
            final row = _Row();
            row.stock.text = '${v['stock']}';
            row.price.text = '${v['price'] ?? ''}';
            row.sku.text = '${v['sku'] ?? ''}';
            final f = '${v['image'] ?? ''}';
            row.imageFile = f.isEmpty ? null : f;
            final u = urls['${v['key']}'];
            row.imageUrl = u == null ? null : '$u';
            rows['${v['key']}'] = row;
          }
        }
      });
      return;
    }
    final r = await EcomApi.variants(widget.adId, toast: true);
    if (!mounted) return;
    setState(() {
      loading = false;
      basePrice = mpNum(r?['base_price']);
      opts.clear();
      rows.clear();
      defaultKey = null;
      sizeGuide.text = '${r?['size_guide'] ?? ''}';
      for (final o in (r?['options'] as List? ?? []).whereType<Map>()) {
        final x = _newOpt();
        x.name.text = '${o['name']}';
        x.values.addAll((o['values'] as List? ?? []).map((e) => '$e'));
        opts.add(x);
      }
      for (final v in (r?['variants'] as List? ?? []).whereType<Map>()) {
        final vo = v['options'];
        if (vo is! Map) continue;
        final key = opts.map((o) => '${vo['${o.name.text}']}').join('|');
        final row = _Row();
        row.stock.text = '${mpInt(v['stock'])}';
        row.price.text = v['own_price'] == null ? '' : '${v['own_price']}';
        row.sku.text = '${v['sku'] ?? ''}';
        row.imageFile = (v['image'] == null || '${v['image']}'.isEmpty) ? null : '${v['image']}';
        row.imageUrl = (v['image_url'] == null || '${v['image_url']}'.isEmpty) ? null : '${v['image_url']}';
        rows[key] = row;
        if (mpInt(v['is_default']) == 1) defaultKey = key;
      }
    });
  }

  /// Every combination of the filled options, last option changing fastest.
  List<List<String>> get combos {
    final used = opts.where((o) => _san(o.name.text).isNotEmpty && o.values.isNotEmpty).toList();
    if (used.isEmpty) return [];
    List<List<String>> out = [[]];
    for (final o in used) {
      final next = <List<String>>[];
      for (final c in out) {
        for (final v in o.values) {
          next.add([...c, v]);
        }
      }
      out = next;
    }
    return out;
  }

  _Opt _newOpt([String name = '']) {
    final o = _Opt();
    o.name.text = name;
    o.name.addListener(() {
      Future.microtask(() {
        if (mounted) setState(() {});
      });
    });
    return o;
  }

  void addQuick(String name) {
    if (opts.length >= 3) return;
    setState(() => opts.add(_newOpt(name)));
  }

  void addSuggested(_Opt o, String v) {
    if (o.values.any((e) => e.toLowerCase() == v.toLowerCase())) return;
    if (o.values.length >= 20) return;
    setState(() => o.values.add(v));
  }

  _Row _row(String key) => rows.putIfAbsent(key, () => _Row());

  void addValue(_Opt o) {
    final v = _san(o.add.text);
    if (v.isEmpty) return;
    if (o.values.any((e) => e.toLowerCase() == v.toLowerCase())) {
      o.add.clear();
      return;
    }
    if (o.values.length >= 20) {
      AppUtil.showToast(message: 'An option can have up to 20 values.', isSuccess: false);
      return;
    }
    setState(() {
      o.values.add(v);
      o.add.clear();
    });
  }

  Future<void> pickImage(String key) async {
    setState(() => busyKey = key);
    final u = await mpPickAndUpload(type: UploadMediaType.shop);
    if (u != null) {
      final r = _row(key);
      r.image = u;
      r.imageFile = u.file;
      r.imageUrl = u.url;
    }
    if (mounted) setState(() => busyKey = null);
  }

  Future<void> save({bool clear = false}) async {
    if (saving) return;
    final List<Map> optList = [];
    final List<Map> varList = [];
    if (!clear) {
      final names = <String>{};
      for (final o in opts) {
        final n = _san(o.name.text);
        if (n.isEmpty && o.values.isEmpty) continue;
        if (n.isEmpty || o.values.isEmpty) {
          AppUtil.showToast(message: 'Every option needs a name and at least one value.', isSuccess: false);
          return;
        }
        if (!names.add(n.toLowerCase())) {
          AppUtil.showToast(message: 'Option names must be different.', isSuccess: false);
          return;
        }
        optList.add({'name': n, 'values': o.values});
      }
      final cs = combos;
      if (cs.length > 50) {
        AppUtil.showToast(message: 'Too many combinations (${cs.length}). The limit is 50.', isSuccess: false);
        return;
      }
      for (final c in cs) {
        final key = c.join('|');
        final r = _row(key);
        final st = int.tryParse(r.stock.text.trim());
        if (st == null || st < 0) {
          AppUtil.showToast(message: 'Enter a stock number for ${c.join(' / ')}.', isSuccess: false);
          return;
        }
        varList.add({
          'key': key,
          'stock': st,
          'price': r.price.text.trim(),
          'sku': r.sku.text.trim(),
          'image': r.imageFile ?? '',
        });
      }
      if (optList.isEmpty) {
        AppUtil.showToast(message: 'Add at least one option, or tap Remove variants.', isSuccess: false);
        return;
      }
    }
    final dk = (defaultKey != null && combos.any((c) => c.join('|') == defaultKey)) ? defaultKey! : '';
    if (widget.draft) {
      final urls = <String, String>{};
      for (final v in varList) {
        final u = rows['${v['key']}']?.imageUrl;
        if (u != null) urls['${v['key']}'] = u;
      }
      Navigator.of(context).pop({'options': optList, 'variants': varList, 'urls': urls, 'default_key': dk, 'size_guide': sizeGuide.text.trim()});
      return;
    }
    setState(() => saving = true);
    final res = await EcomApi.variantsSave({'ad_id': widget.adId, 'options': optList, 'variants': varList, 'default_key': dk, 'size_guide': sizeGuide.text.trim()});
    if (!mounted) return;
    setState(() => saving = false);
    if (res != null) {
      AppUtil.showToast(message: '${res['message'] ?? 'Saved'}', isSuccess: true);
      load();
    }
  }

  Widget _optCard(int i, _Opt o) => mpCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: mpField(o.name, 'Option name (e.g. Colour, Size)')),
          IconButton(
              onPressed: () => setState(() => opts.removeAt(i)),
              icon: const Icon(Icons.delete_outline, color: Colors.red)),
        ]),
        if (o.values.isNotEmpty)
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final v in o.values)
              Chip(label: Text(v), onDeleted: () => setState(() => o.values.remove(v))),
          ]),
        Builder(builder: (_) {
          final sg = _suggest[o.name.text.trim().toLowerCase()];
          if (sg == null) return const SizedBox.shrink();
          final left = sg.where((v) => !o.values.any((e) => e.toLowerCase() == v.toLowerCase())).toList();
          if (left.isEmpty) return const SizedBox.shrink();
          return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(spacing: 6, runSpacing: 6, children: [
                for (final v in left)
                  ActionChip(label: Text('+ $v'), onPressed: () => addSuggested(o, v)),
              ]));
        }),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: TextField(
                  controller: o.add,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => addValue(o),
                  decoration: InputDecoration(
                      hintText: 'Add a value (e.g. Red) and tap +',
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))))),
          IconButton(onPressed: () => addValue(o), icon: Icon(Icons.add_circle, color: AppColorConstants.themeColor)),
        ]),
      ]));

  Widget _varCard(List<String> c) {
    final key = c.join('|');
    final r = _row(key);
    final busy = busyKey == key;
    return mpCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(c.join(' / '), style: const TextStyle(fontWeight: FontWeight.bold))),
        if (defaultKey == key)
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.star, size: 14, color: Colors.green),
                SizedBox(width: 3),
                Text('Default', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.w700)),
              ]))
        else
          TextButton(
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 28)),
              onPressed: () => setState(() => defaultKey = key),
              child: const Text('Make default', style: TextStyle(fontSize: 12))),
      ]),
      const SizedBox(height: 8),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
            onTap: busy ? null : () => pickImage(key),
            child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: (r.imageUrl != null)
                    ? Image.network(r.imageUrl!,
                        width: 64,
                        height: 64,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(width: 64, height: 64, color: Colors.grey.shade300, child: const Icon(Icons.image)))
                    : Container(
                        width: 64,
                        height: 64,
                        color: Colors.grey.withValues(alpha: 0.15),
                        child: busy
                            ? const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.add_a_photo_outlined, color: Colors.grey)))),
        const SizedBox(width: 10),
        Expanded(
            child: Column(children: [
          Row(children: [
            Expanded(child: mpField(r.stock, 'Stock', type: TextInputType.number)),
            const SizedBox(width: 8),
            Expanded(child: mpField(r.price, 'Price', type: const TextInputType.numberWithOptions(decimal: true), hint: 'Blank = ${mpMoney(basePrice)}')),
          ]),
          mpField(r.sku, 'SKU (optional)'),
        ])),
      ]),
      if (r.imageFile != null)
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
                onPressed: () => setState(() {
                      r.imageFile = null;
                      r.imageUrl = null;
                      r.image = null;
                    }),
                child: const Text('Remove image'))),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return mpPage('Variants', const Center(child: CircularProgressIndicator()));
    final cs = combos;
    return mpPage(
        'Variants',
        ListView(padding: const EdgeInsets.all(16), children: [
          Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          const Text('Add options like Colour or Size. Each combination gets its own stock, an optional price and an optional image. '
              'The total stock of the product becomes the sum of all variants. Tap "Make default" on the option you want buyers to see first (usually the one with the most stock).',
              style: TextStyle(color: Colors.grey, fontSize: 12.5)),
          const SizedBox(height: 12),
          if (opts.length < 3)
            Wrap(spacing: 8, runSpacing: 4, children: [
              const Padding(padding: EdgeInsets.only(top: 10), child: Text('Quick add:')),
              for (final q in _quickNames)
                if (!opts.any((o) => o.name.text.trim().toLowerCase() == q.toLowerCase()))
                  ActionChip(label: Text('+ $q'), onPressed: () => addQuick(q)),
            ]),
          const SizedBox(height: 8),
          for (int i = 0; i < opts.length; i++) _optCard(i, opts[i]),
          if (opts.length < 3)
            mpButton('Add option', () => setState(() => opts.add(_newOpt())), outlined: true),
          if (cs.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Variants (${cs.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (final c in cs) _varCard(c),
          ],
          const SizedBox(height: 12),
          mpCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Size guide (optional)', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Buyers see this as a Size guide on the product page. Example: S = chest 36 in, M = 38 in, L = 40 in',
                style: TextStyle(color: Colors.grey, fontSize: 12.5)),
            const SizedBox(height: 8),
            TextField(
                controller: sizeGuide,
                minLines: 3,
                maxLines: 8,
                maxLength: 1500,
                decoration: InputDecoration(
                    hintText: 'Write your sizes and measurements here',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)))),
          ])),
          mpButton(saving ? 'Saving...' : (widget.draft ? 'Done' : 'Save variants'), saving ? null : () => save()),
          const SizedBox(height: 8),
          if (!widget.draft && (rows.isNotEmpty || opts.isNotEmpty))
            mpButton('Remove variants', saving ? null : () async {
              if (await mpConfirm('Remove variants', 'This product becomes a simple product again. Items with variants in buyers\' carts are removed.')) {
                save(clear: true);
              }
            }, outlined: true, color: Colors.red),
          const SizedBox(height: 30),
        ]));
  }
}
