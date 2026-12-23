import 'dart:ui';
import 'package:foap/helper/imports/common_import.dart';
import 'package:foap/model/call_model.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../controllers/chat_and_call/agora_call_controller.dart';
import 'call_widgets.dart';

/// Incoming call screen: blurred background, avatar, slide to answer, decline.
class AcceptCallScreen extends StatefulWidget {
  final Call call;

  const AcceptCallScreen({
    super.key,
    required this.call,
  });

  @override
  State<AcceptCallScreen> createState() => _AcceptCallScreenState();
}

class _AcceptCallScreenState extends State<AcceptCallScreen> {
  final AgoraCallController agoraCallController = Get.find();

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable(); // Turn on wakelock feature till call is running
    // this phone has the invite and is ringing: the caller's screen changes from Calling to Ringing
    WidgetsBinding.instance.addPostFrameCallback((_) {
      agoraCallController.sendRingingAck(widget.call);
    });
  }

  @override
  void dispose() {
    WakelockPlus.disable(); // Turn off wakelock feature after call end
    super.dispose();
  }

  Widget _background() {
    final String? pic = widget.call.opponent.picture;
    final Widget plain = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        ),
      ),
    );
    if (pic == null || pic.isEmpty) return plain;
    return Stack(
      fit: StackFit.expand,
      children: [
        plain,
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Image.network(
            pic,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) => const SizedBox(),
          ),
        ),
        Container(color: Colors.black.withValues(alpha: 0.55)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isVideo = widget.call.callType != 1;
    return AppScaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          _background(),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 56),
                Text(
                  isVideo ? 'Incoming video call' : 'Incoming voice call',
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    widget.call.opponent.userName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: PulseAvatar(
                      size: 170,
                      color: Colors.white,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                            shape: BoxShape.circle, color: Colors.white24),
                        child: UserAvatarView(
                          user: widget.call.opponent,
                          size: 160,
                          onTapHandler: () {},
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: SlideToAnswer(onAnswer: () {
                    agoraCallController.initiateAcceptCall(call: widget.call);
                  }),
                ),
                const SizedBox(height: 28),
                GestureDetector(
                  onTap: () => agoraCallController.declineCall(call: widget.call),
                  child: Column(
                    children: [
                      Container(
                        height: 68,
                        width: 68,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: const Color(0xFFEF4444)
                                    .withValues(alpha: 0.45),
                                blurRadius: 16,
                                offset: const Offset(0, 6))
                          ],
                        ),
                        child: const Icon(Icons.call_end_rounded,
                            color: Colors.white, size: 32),
                      ),
                      const SizedBox(height: 8),
                      const Text('Decline',
                          style: TextStyle(color: Colors.white70, fontSize: 14)),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
