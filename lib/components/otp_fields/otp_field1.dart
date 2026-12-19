import 'package:flutter/services.dart';
import 'package:foap/helper/imports/common_import.dart';

class OTPFieldViewConstants {
  static double width = 50;
  static double height = 50;
  static double separatorWidth = 10;
  static int length = 4;
  static BoxDecoration decoration = BoxDecoration(
    border: Border.all(color: Colors.black),
    borderRadius: BorderRadius.circular(10),
  );
  static TextStyle textStyle =
      TextStyle(color: AppColorConstants.mainTextColor, fontSize: 25);
}

class PinTheme {
  final double? width;
  final double? height;
  final TextStyle? textStyle;
  final BoxDecoration? decoration;

  PinTheme({this.width, this.height, this.textStyle, this.decoration});
}

/// OTP input: one digit per box, supports paste of the whole code
/// (the digits are spread over all boxes), numeric only, digits never clipped.
/// [onChanged] receives the whole code typed so far, [onSubmitted] is called
/// every time all boxes are filled.
class OTPFieldView extends StatefulWidget {
  final PinTheme? defaultPinTheme;
  final PinTheme? currentFocusFieldTheme;
  final PinTheme? nextFieldTheme;
  final PinTheme? submittedPinTheme;
  final ValueChanged<String> onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool? obscureText;
  final double? separatorWidth;
  final int? length;
  final TextInputType keyboardType;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BoxDecoration? containerDecoration;

  const OTPFieldView({
    super.key,
    this.defaultPinTheme,
    this.currentFocusFieldTheme,
    this.nextFieldTheme,
    this.submittedPinTheme,
    required this.onSubmitted,
    this.onChanged,
    this.obscureText,
    this.separatorWidth,
    this.length,
    this.keyboardType = TextInputType.number,
    this.padding,
    this.margin,
    this.containerDecoration,
  });

  @override
  State<OTPFieldView> createState() => _OTPFieldViewState();
}

class _OTPFieldViewState extends State<OTPFieldView> {
  late List<TextEditingController> controllers;
  late List<FocusNode> focusNodes;
  late List<String> previous;

  int numberOfFields = OTPFieldViewConstants.length;

  @override
  void initState() {
    super.initState();
    numberOfFields = widget.length ?? OTPFieldViewConstants.length;
    controllers =
        List.generate(numberOfFields, (index) => TextEditingController());
    focusNodes = List.generate(numberOfFields, (index) {
      final node = FocusNode();
      node.addListener(() {
        if (mounted) setState(() {});
      });
      return node;
    });
    previous = List.filled(numberOfFields, '');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focusNodes.first.requestFocus();
    });
  }

  @override
  void dispose() {
    for (var node in focusNodes) {
      node.dispose();
    }
    for (var controller in controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _setBox(int i, String v) {
    controllers[i].value = TextEditingValue(
        text: v, selection: TextSelection.collapsed(offset: v.length));
    previous[i] = v;
  }

  void _onFieldChanged(int index, String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final prev = previous[index];

    if (digits.isEmpty) {
      _setBox(index, '');
      if (index > 0) focusNodes[index - 1].requestFocus();
    } else if (digits.length == 1) {
      _setBox(index, digits);
      if (index < numberOfFields - 1) focusNodes[index + 1].requestFocus();
    } else if (prev.isNotEmpty && digits.length == 2) {
      // typed a new digit into an already filled box: keep the new one
      final typed = digits.startsWith(prev) ? digits[1] : digits[0];
      _setBox(index, typed);
      if (index < numberOfFields - 1) focusNodes[index + 1].requestFocus();
    } else {
      // pasted a code: spread over the boxes
      int start = digits.length >= numberOfFields ? 0 : index;
      int last = start;
      for (int k = 0; k < digits.length && start + k < numberOfFields; k++) {
        _setBox(start + k, digits[k]);
        last = start + k;
      }
      if (index != start) {
        // the box that received the paste may hold stale text
        if (index < start) _setBox(index, '');
      }
      final next = last < numberOfFields - 1 ? last + 1 : last;
      focusNodes[next].requestFocus();
    }

    setState(() {});
    final otp = _getOTP();
    widget.onChanged?.call(otp);
    if (otp.length == numberOfFields) {
      widget.onSubmitted.call(otp);
    }
  }

  PinTheme? _themeFor(int index) {
    if (focusNodes[index].hasFocus) {
      return widget.currentFocusFieldTheme ?? widget.defaultPinTheme;
    }
    if (controllers[index].text.isNotEmpty) {
      return widget.submittedPinTheme ?? widget.defaultPinTheme;
    }
    return widget.defaultPinTheme;
  }

  @override
  Widget build(BuildContext context) {
    final sep = widget.separatorWidth ?? OTPFieldViewConstants.separatorWidth;
    return LayoutBuilder(builder: (context, constraints) {
      final wanted =
          widget.defaultPinTheme?.width ?? OTPFieldViewConstants.width;
      final available = constraints.maxWidth.isFinite
          ? constraints.maxWidth
          : (wanted + sep) * numberOfFields;
      final boxWidth =
          ((available - sep * (numberOfFields - 1)) / numberOfFields)
              .clamp(30.0, wanted);
      final boxHeight =
          widget.defaultPinTheme?.height ?? OTPFieldViewConstants.height;

      return Container(
        decoration: widget.containerDecoration,
        padding: widget.padding,
        margin: widget.margin,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(numberOfFields, (index) {
            final theme = _themeFor(index);
            final focused = focusNodes[index].hasFocus;
            BoxDecoration decoration = theme?.decoration ??
                widget.defaultPinTheme?.decoration ??
                OTPFieldViewConstants.decoration;
            if (focused && widget.currentFocusFieldTheme == null) {
              decoration = decoration.copyWith(
                  border: Border.all(
                      color: AppColorConstants.themeColor, width: 1.6));
            }
            final style = (theme?.textStyle ??
                    widget.defaultPinTheme?.textStyle ??
                    OTPFieldViewConstants.textStyle)
                .copyWith(height: 1.2);
            final textColor = style.color ?? AppColorConstants.mainTextColor;
            return Container(
              width: boxWidth,
              height: boxHeight,
              margin: EdgeInsets.only(
                  right: index < numberOfFields - 1 ? sep : 0),
              decoration: decoration,
              alignment: Alignment.center,
              child: TextField(
                controller: controllers[index],
                focusNode: focusNodes[index],
                textAlign: TextAlign.center,
                textAlignVertical: TextAlignVertical.center,
                style: style.copyWith(color: textColor),
                obscureText: widget.obscureText ?? false,
                keyboardType: widget.keyboardType,
                enableSuggestions: false,
                autocorrect: false,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  isDense: true,
                  isCollapsed: true,
                  contentPadding: EdgeInsets.zero,
                  counterText: '',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onChanged: (value) => _onFieldChanged(index, value),
              ),
            );
          }),
        ),
      );
    });
  }

  String _getOTP() {
    String otp = '';
    for (var controller in controllers) {
      otp += controller.text;
    }
    return otp;
  }
}
