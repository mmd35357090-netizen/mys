import 'package:flutter/material.dart';
import 'package:foap/helper/imports/common_import.dart';

double mpNum(dynamic v) => double.tryParse('${v ?? 0}') ?? 0;
int mpInt(dynamic v) => int.tryParse('${v ?? 0}') ?? mpNum(v).toInt();
String mpMoney(dynamic v) => '\$${mpNum(v).toStringAsFixed(2)}';

String mpDate(dynamic ts) {
  final t = mpInt(ts);
  if (t <= 0) return '-';
  final d = DateTime.fromMillisecondsSinceEpoch(t * 1000);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}

const Map<int, String> mpOrderStatus = {
  1: 'Placed',
  2: 'Confirmed',
  3: 'Shipped',
  4: 'Delivered',
  5: 'Completed',
  6: 'Cancelled',
  7: 'Dispute',
};

Color mpStatusColor(int s) {
  switch (s) {
    case 5:
      return Colors.green;
    case 6:
      return Colors.grey;
    case 7:
      return Colors.red;
    case 3:
    case 4:
      return Colors.blue;
    default:
      return Colors.orange;
  }
}

Widget mpChip(String text, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20)),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );

Widget mpCard({required Widget child, EdgeInsets? margin, VoidCallback? onTap}) {
  final box = Container(
    width: double.infinity,
    margin: margin ?? const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
        color: AppColorConstants.cardColor,
        borderRadius: BorderRadius.circular(12)),
    child: child,
  );
  return onTap == null ? box : InkWell(onTap: onTap, child: box);
}

Widget mpButton(String text, VoidCallback? onPress,
    {Color? color, bool outlined = false}) {
  final c = color ?? AppColorConstants.themeColor;
  return SizedBox(
    width: double.infinity,
    height: 46,
    child: outlined
        ? OutlinedButton(
            onPressed: onPress,
            style: OutlinedButton.styleFrom(
                side: BorderSide(color: c),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            child: Text(text, style: TextStyle(color: c)))
        : ElevatedButton(
            onPressed: onPress,
            style: ElevatedButton.styleFrom(
                backgroundColor: c,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            child: Text(text, style: const TextStyle(color: Colors.white))),
  );
}

Widget mpField(TextEditingController c, String label,
    {TextInputType? type, int maxLines = 1, String? hint}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      keyboardType: type,
      maxLines: maxLines,
      decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
    ),
  );
}

Widget mpRow(String k, String v, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(color: Colors.grey)),
            const SizedBox(width: 12),
            Flexible(
                child: Text(v,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                        fontWeight: bold ? FontWeight.bold : FontWeight.normal))),
          ]),
    );

/// Simple page frame: back bar + scrolling content + optional pull to refresh.
Widget mpPage(String title, Widget body) {
  return AppScaffold(
      backgroundColor: AppColorConstants.backgroundColor,
      body: Column(children: [
        backNavigationBar(title: title),
        Expanded(child: body),
      ]));
}

Future<String?> mpAskText(String title, String hint, {bool required = false}) {
  final c = TextEditingController();
  return Get.dialog<String>(AlertDialog(
    title: Text(title),
    content: TextField(controller: c, maxLines: 3, decoration: InputDecoration(hintText: hint)),
    actions: [
      TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
      TextButton(
          onPressed: () {
            if (required && c.text.trim().isEmpty) return;
            Get.back(result: c.text.trim());
          },
          child: const Text('OK')),
    ],
  ));
}

Future<bool> mpConfirm(String title, String body) async {
  final r = await Get.dialog<bool>(AlertDialog(
    title: Text(title),
    content: Text(body),
    actions: [
      TextButton(onPressed: () => Get.back(result: false), child: const Text('No')),
      TextButton(onPressed: () => Get.back(result: true), child: const Text('Yes')),
    ],
  ));
  return r == true;
}
