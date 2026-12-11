import 'package:flutter/material.dart';
import 'icons.dart';
import 'theme.dart';

/// Hand-built widgets matching the Android/iOS apps' card/section look exactly -- same colors,
/// same padding/corner-radius/font-size constants -- so all three platforms read as one design.
class Style {
  Style._();

  static Widget screenHeader({required String iconId, required String title}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            color: const Color(0xFFE3F0FB),
            alignment: Alignment.center,
            child: IconGlyph(id: iconId, size: 22, color: Ci360Colors.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Ci360Colors.text),
            ),
          ),
        ],
      ),
    );
  }

  static Widget get divider => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Container(height: 1, color: Ci360Colors.border),
      );

  static Widget sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Ci360Colors.muted, letterSpacing: 0.6),
      ),
    );
  }

  static Widget cardGroup(List<Widget> rows) {
    final children = <Widget>[];
    for (var i = 0; i < rows.length; i++) {
      if (i > 0) children.add(Container(height: 1, color: Ci360Colors.border));
      children.add(rows[i]);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Container(
        decoration: BoxDecoration(
          color: Ci360Colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Ci360Colors.border, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      ),
    );
  }

  static Widget cardRow({
    required String title,
    String? subtitle,
    bool navigable = false,
    String? iconId,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            if (iconId != null) ...[
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Ci360Colors.forToken(Ci360Icons.colorToken(iconId)).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconGlyph(id: iconId, size: 18, color: Ci360Colors.forToken(Ci360Icons.colorToken(iconId))),
              ),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Ci360Colors.text)),
                  if (subtitle != null && subtitle.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(subtitle, style: const TextStyle(fontSize: 13, color: Ci360Colors.muted)),
                    ),
                ],
              ),
            ),
            if (navigable)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Text('›', style: TextStyle(fontSize: 20, color: Ci360Colors.light)),
              ),
          ],
        ),
      ),
    );
  }

  static Widget bodyText(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Text(text, style: const TextStyle(fontSize: 14, color: Ci360Colors.muted)),
    );
  }

  static Widget valueRow({required String label, required String value, bool selectable = false}) {
    final valueWidget = selectable
        ? SelectableText(value, style: const TextStyle(fontSize: 15, color: Ci360Colors.text), textAlign: TextAlign.right)
        : Text(value, style: const TextStyle(fontSize: 15, color: Ci360Colors.text), textAlign: TextAlign.right);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 15, color: Ci360Colors.muted)),
          const SizedBox(width: 8),
          Expanded(child: Align(alignment: Alignment.centerRight, child: valueWidget)),
        ],
      ),
    );
  }

  static Widget fieldRow({required String label, required TextEditingController controller, bool obscure = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: Ci360Colors.muted)),
          TextField(
            controller: controller,
            obscureText: obscure,
            style: const TextStyle(fontSize: 16, color: Ci360Colors.text),
            decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.symmetric(vertical: 6)),
          ),
          Container(height: 1, color: Ci360Colors.border, margin: const EdgeInsets.only(top: 4)),
        ],
      ),
    );
  }

  static Widget _button({required String label, required Color background, required VoidCallback onPressed}) {
    return Expanded(
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 0,
        ),
        child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
      ),
    );
  }

  static Widget primaryButton(String label, VoidCallback onPressed) =>
      _button(label: label, background: Ci360Colors.primary, onPressed: onPressed);

  static Widget dangerButton(String label, VoidCallback onPressed) =>
      _button(label: label, background: Ci360Colors.danger, onPressed: onPressed);

  static Widget buttonRow(List<Widget> buttons) {
    final children = <Widget>[];
    for (var i = 0; i < buttons.length; i++) {
      if (i > 0) children.add(const SizedBox(width: 12));
      children.add(buttons[i]);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Row(children: children),
    );
  }

  static Widget debugTableRow({
    required String timestamp,
    required String type,
    required String source,
    required String code,
    bool header = false,
    Color? typeColor,
    VoidCallback? onTap,
  }) {
    final textColor = Ci360Colors.text;
    Widget cell(String text, double? width, Color color, {bool flex = false}) {
      final child = Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 11, color: color, fontWeight: header ? FontWeight.bold : FontWeight.normal),
      );
      return flex ? Expanded(child: child) : SizedBox(width: width, child: child);
    }

    return InkWell(
      onTap: onTap,
      child: Container(
        color: header ? const Color(0xFFF1F1F1) : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            cell(timestamp, 64, textColor),
            cell(type, 56, header ? textColor : (typeColor ?? textColor)),
            cell(source, 76, textColor),
            cell(code, null, header ? textColor : Ci360Colors.primary, flex: true),
          ],
        ),
      ),
    );
  }

  static Widget filterChip({required String label, required bool active, bool danger = false, required VoidCallback onTap}) {
    final color = danger ? Ci360Colors.danger : (active ? Ci360Colors.primary : Ci360Colors.muted);
    return InkWell(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(border: Border.all(color: color, width: 1), borderRadius: BorderRadius.circular(6)),
        child: Text(label.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
      ),
    );
  }
}

class ScreenScroll extends StatelessWidget {
  final List<Widget> children;
  const ScreenScroll({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Ci360Colors.background,
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
      ),
    );
  }
}
