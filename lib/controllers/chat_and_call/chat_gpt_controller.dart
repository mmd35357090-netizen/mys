import 'dart:async';
import 'package:flutter/widgets.dart' show Characters, CharacterExtension;
import 'package:foap/api_handler/api_wrapper.dart';
import 'package:get/get.dart';

class ChatGPTMessage {
  String content;
  bool isSent;
  bool isError;
  int shown; // typing effect: characters revealed so far (assistant replies)

  ChatGPTMessage(
      {required this.content,
      required this.isSent,
      this.isError = false,
      bool animate = false})
      : shown = animate ? 0 : content.characters.length;

  bool get done => shown >= content.characters.length;
  String get visible => done ? content : content.characters.take(shown).toString();
}

/// Talks to our own server (shop-extra/ai-ask). The AI key never reaches the phone.
class ChatGPTController extends GetxController {
  RxList<ChatGPTMessage> messages = <ChatGPTMessage>[].obs;
  RxBool busy = false.obs;
  RxInt remaining = (-1).obs; // -1 = unknown yet
  RxInt limit = 0.obs;
  RxBool disabled = false.obs;
  Timer? _typer;

  @override
  void onClose() {
    _typer?.cancel();
    super.onClose();
  }

  void _startTyping(ChatGPTMessage m) {
    _typer?.cancel();
    final len = m.content.characters.length;
    final step = len > 240 ? (len / 80).ceil() : 3;
    _typer = Timer.periodic(const Duration(milliseconds: 28), (t) {
      m.shown += step;
      messages.refresh();
      if (m.done) t.cancel();
    });
  }

  @override
  void onInit() {
    super.onInit();
    loadStatus();
  }

  Future<void> loadStatus() async {
    try {
      final r = await ApiWrapper().getApi(url: 'shop-extra/ai-status');
      if (r?.success == true && r!.data is Map) {
        final d = Map<String, dynamic>.from(r.data);
        remaining.value = int.tryParse('${d['remaining']}') ?? -1;
        limit.value = int.tryParse('${d['limit']}') ?? 0;
        disabled.value = d['enabled'] == false;
      }
    } catch (_) {}
  }

  List<Map<String, String>> _history() {
    final ok = messages.where((m) => !m.isError).toList();
    final tail = ok.length > 6 ? ok.sublist(ok.length - 6) : ok;
    return tail
        .map((m) => {'role': m.isSent ? 'user' : 'assistant', 'content': m.content})
        .toList();
  }

  Future<void> sendMessage(String text) async {
    final t = text.trim();
    if (t.isEmpty || busy.value) return;
    final history = _history();
    _typer?.cancel();
    for (final m in messages) {
      m.shown = m.content.characters.length;
    }
    messages.add(ChatGPTMessage(content: t, isSent: true));
    busy.value = true;
    try {
      final r = await ApiWrapper().postApi(
          url: 'shop-extra/ai-ask', param: {'message': t, 'history': history});
      if (r?.success == true && r!.data is Map) {
        final d = Map<String, dynamic>.from(r.data);
        if (d['remaining'] != null) {
          remaining.value = int.tryParse('${d['remaining']}') ?? remaining.value;
        }
        if (d['limit'] != null) limit.value = int.tryParse('${d['limit']}') ?? limit.value;
        if (d['ok'] == true) {
          final reply = ChatGPTMessage(content: '${d['reply']}', isSent: false, animate: true);
          messages.add(reply);
          _startTyping(reply);
        } else {
          if (d['code'] == 'disabled') disabled.value = true;
          messages.add(ChatGPTMessage(
              content: '${d['note'] ?? 'Could not answer right now.'}',
              isSent: false,
              isError: true));
        }
      } else {
        messages.add(ChatGPTMessage(
            content: 'Could not reach the assistant. Please try again.',
            isSent: false,
            isError: true));
      }
    } catch (_) {
      messages.add(ChatGPTMessage(
          content: 'Network error. Please try again.',
          isSent: false,
          isError: true));
    }
    busy.value = false;
  }

  /// Tell the team a reply was wrong or unsafe.
  Future<bool> report(ChatGPTMessage reply) async {
    final i = messages.indexOf(reply);
    final q = (i > 0 && messages[i - 1].isSent) ? messages[i - 1].content : '';
    try {
      final r = await ApiWrapper().postApi(
          url: 'shop-extra/ai-report',
          param: {'question': q, 'answer': reply.content});
      return r?.success == true;
    } catch (_) {
      return false;
    }
  }
}
