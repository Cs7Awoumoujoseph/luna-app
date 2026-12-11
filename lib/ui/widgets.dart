import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/dates.dart';
import '../core/theme.dart';
import '../data/api.dart';
import '../data/repo.dart';

const double kNavH = 66;
double navSpace(BuildContext c) => kNavH + 10 + MediaQuery.of(c).padding.bottom + 34;

// ============================================================ Icônes (mêmes tracés que Icon.vue)
const Map<String, String> _paths = {
  'home': '<path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><path d="M9 22V12h6v10"/>',
  'calendar': '<rect x="3" y="4" width="18" height="18" rx="2"/><path d="M16 2v4M8 2v4M3 10h18"/>',
  'plus': '<path d="M12 5v14M5 12h14"/>',
  'book': '<path d="M2 3h6a4 4 0 0 1 4 4v14a3 3 0 0 0-3-3H2z"/><path d="M22 3h-6a4 4 0 0 0-4 4v14a3 3 0 0 1 3-3h7z"/>',
  'menu': '<path d="M3 12h18M3 6h18M3 18h18"/>',
  'back': '<path d="M15 18l-6-6 6-6"/>',
  'prev': '<path d="M15 18l-6-6 6-6"/>',
  'next': '<path d="M9 18l6-6-6-6"/>',
  'x': '<path d="M18 6L6 18M6 6l12 12"/>',
  'user': '<path d="M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
  'drop': '<path d="M12 2.7l5.7 5.7a8 8 0 1 1-11.4 0z"/>',
  'chart': '<path d="M12 20V10M18 20V4M6 20v-4"/>',
  'heart': '<path d="M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.7l-1-1.1a5.5 5.5 0 0 0-7.8 7.8l1 1.1L12 21.2l7.8-7.7 1-1.1a5.5 5.5 0 0 0 0-7.8z"/>',
  'out': '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4M16 17l5-5-5-5M21 12H9"/>',
  'sliders': '<path d="M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M1 14h6M9 8h6M17 16h6"/>',
  'clock': '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
  'chat': '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/>',
  'send': '<path d="M22 2L11 13M22 2l-7 20-4-9-9-4z"/>',
  'dots': '<circle cx="12" cy="12" r="1"/><circle cx="19" cy="12" r="1"/><circle cx="5" cy="12" r="1"/>',
  'check': '<path d="M20 6L9 17l-5-5"/>',
  'trash': '<path d="M3 6h18M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6M10 11v6M14 11v6M9 6V4a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2"/>',
};

class LIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  const LIcon(this.name, {super.key, this.size = 22, this.color});
  @override
  Widget build(BuildContext context) {
    final c = color ?? DefaultTextStyle.of(context).style.color ?? context.pal.text;
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000000" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">${_paths[name] ?? ''}</svg>',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
    );
  }
}

// ============================================================ Logo
class LunaLogo extends StatelessWidget {
  final double width;
  const LunaLogo({super.key, this.width = 160});
  @override
  Widget build(BuildContext context) {
    final dark = context.pal.isDark;
    return SizedBox(
      width: width,
      height: width / 2,
      child: Image.asset(
        dark ? 'assets/images/logo-luna-blanc.png' : 'assets/images/logo-luna-rose.png',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      ),
    );
  }
}

// ============================================================ Fond (halos du body)
class _OrbPainter extends CustomPainter {
  final Pal p;
  _OrbPainter(this.p);
  void _orb(Canvas c, Size s, double cx, double cy, double rx, double ry, Color col, double stop) {
    c.save();
    c.translate(cx * s.width, cy * s.height);
    c.scale(rx * s.width, ry * s.height);
    final shader = ui.Gradient.radial(Offset.zero, 1, [col, col.withAlpha(0)], [0, stop]);
    c.drawCircle(Offset.zero, 1, Paint()..shader = shader);
    c.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    _orb(canvas, size, 1.0, 0.0, 0.60, 0.42, p.orb1, 0.70);
    _orb(canvas, size, 0.0, 0.38, 0.55, 0.40, p.orb2, 0.72);
    _orb(canvas, size, 1.0, 1.0, 0.60, 0.40, p.orb3, 0.70);
  }

  @override
  bool shouldRepaint(covariant _OrbPainter old) => old.p != p;
}

class Backdrop extends StatelessWidget {
  final Widget child;
  const Backdrop({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      color: p.bg,
      child: Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _OrbPainter(p))),
        child,
      ]),
    );
  }
}

// ============================================================ Page
class SyncBanner extends StatelessWidget {
  const SyncBanner({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return ListenableBuilder(
      listenable: Repo.i,
      builder: (context, _) {
        final r = Repo.i;
        String? msg;
        if (!r.online) {
          msg = r.hasPending
              ? 'Hors ligne · ${r.outbox.length} saisie(s) seront envoyées au retour du réseau'
              : 'Mode hors ligne · vos données restent disponibles';
        } else if (r.hasPending) {
          msg = 'Synchronisation en cours… (${r.outbox.length})';
        }
        if (msg == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: p.primarySoft, borderRadius: BorderRadius.circular(999)),
            child: Row(children: [
              LIcon('clock', size: 15, color: p.primaryText),
              const SizedBox(width: 8),
              Expanded(child: Text(msg, style: sans(12.5, w: FontWeight.w600, color: p.primaryText))),
            ]),
          ),
        );
      },
    );
  }
}

class AppHeader extends StatelessWidget {
  final String title;
  final bool back;
  final List<Widget> actions;
  const AppHeader({super.key, required this.title, this.back = false, this.actions = const []});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Padding(
      padding: EdgeInsets.fromLTRB(back ? 8 : 18, 14, 14, 12),
      child: Row(children: [
        if (back)
          IconBtn(icon: 'back', onTap: () => Navigator.of(context).maybePop(), label: 'Retour'),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: back ? 2 : 0),
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: display(27, h: 1.15, color: p.text)),
          ),
        ),
        ...actions,
      ]),
    );
  }
}

class IconBtn extends StatelessWidget {
  final String icon;
  final VoidCallback? onTap;
  final String? label;
  final double size;
  final Color? color;
  const IconBtn({super.key, required this.icon, this.onTap, this.label, this.size = 22, this.color});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Semantics(
      label: label,
      button: true,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Opacity(
            opacity: onTap == null ? .35 : 1,
            child: LIcon(icon, size: size, color: color ?? p.text),
          ),
        ),
      ),
    );
  }
}

/// Page standard : fond à halos, en-tête, contenu défilant (max 600 px de large).
class LunaPage extends StatelessWidget {
  final String title;
  final bool back;
  final List<Widget> actions;
  final List<Widget> children;
  final bool navPad;
  final Future<void> Function()? onRefresh;
  const LunaPage({
    super.key,
    required this.title,
    this.back = false,
    this.actions = const [],
    required this.children,
    this.navPad = true,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) spaced.add(const SizedBox(height: 16));
      spaced.add(children[i]);
    }
    Widget list = ListView(
      padding: EdgeInsets.fromLTRB(18, 8, 18, navPad ? navSpace(context) : 24),
      physics: const AlwaysScrollableScrollPhysics(),
      children: spaced,
    );
    if (onRefresh != null) {
      list = RefreshIndicator(color: p.primary, onRefresh: onRefresh!, child: list);
    }
    return Scaffold(
      backgroundColor: p.bg,
      body: Backdrop(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(children: [
                AppHeader(title: title, back: back, actions: actions),
                const SyncBanner(),
                Expanded(child: list),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================ Cartes, boutons, textes
List<BoxShadow> shadow(Pal p) => [
      BoxShadow(color: const Color.fromRGBO(120, 50, 80, .05), blurRadius: 2, offset: const Offset(0, 1)),
      BoxShadow(
          color: p.isDark ? const Color.fromRGBO(0, 0, 0, .6) : const Color.fromRGBO(120, 50, 80, .18),
          blurRadius: 28,
          spreadRadius: -12,
          offset: const Offset(0, 10)),
    ];

class LCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  const LCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.radius = 24});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.line),
        boxShadow: shadow(p),
      ),
      child: child,
    );
  }
}

class CardTitle extends StatelessWidget {
  final String text;
  const CardTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: display(19, color: context.pal.text)),
      );
}

class Muted extends StatelessWidget {
  final String text;
  final bool center;
  final double size;
  const Muted(this.text, {super.key, this.center = false, this.size = 14});
  @override
  Widget build(BuildContext context) => Text(text,
      textAlign: center ? TextAlign.center : TextAlign.start,
      style: sans(size, color: context.pal.muted, h: 1.45));
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(text, style: display(18, italic: true, color: context.pal.primaryText)),
      );
}

class Loader extends StatelessWidget {
  const Loader({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Center(child: Text('Chargement…', style: display(17, italic: true, color: context.pal.muted))),
      );
}

class ErrorBox extends StatelessWidget {
  final String text;
  const ErrorBox(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: p.dangerBg, borderRadius: BorderRadius.circular(14)),
      child: Text(text, style: sans(14, color: p.danger)),
    );
  }
}

class InfoBox extends StatelessWidget {
  final String text;
  const InfoBox(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: p.okBg, borderRadius: BorderRadius.circular(14)),
      child: Text(text, style: sans(14, color: p.ok)),
    );
  }
}

enum BtnKind { primary, ghost, danger, link }

class LBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final BtnKind kind;
  final bool block;
  final bool busy;
  final String? trailingIcon;
  const LBtn(this.label,
      {super.key, this.onTap, this.kind = BtnKind.primary, this.block = true, this.busy = false, this.trailingIcon});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final disabled = onTap == null || busy;
    Color fg;
    BoxDecoration deco;
    switch (kind) {
      case BtnKind.ghost:
        fg = p.primaryText;
        deco = BoxDecoration(color: p.primarySoft, borderRadius: BorderRadius.circular(999));
        break;
      case BtnKind.danger:
        fg = Colors.white;
        deco = BoxDecoration(color: p.danger, borderRadius: BorderRadius.circular(999));
        break;
      case BtnKind.link:
        fg = p.primaryText;
        deco = BoxDecoration(borderRadius: BorderRadius.circular(999));
        break;
      case BtnKind.primary:
        fg = p.onPrimary;
        deco = BoxDecoration(
          gradient: primaryGradient(p),
          borderRadius: BorderRadius.circular(999),
          boxShadow: [BoxShadow(color: p.glow, blurRadius: 24, spreadRadius: -10, offset: const Offset(0, 12))],
        );
        break;
    }
    final pad = kind == BtnKind.link
        ? const EdgeInsets.all(8)
        : const EdgeInsets.symmetric(horizontal: 24, vertical: 15);
    final content = Row(
      mainAxisSize: block ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(busy ? '…' : label, style: sans(15, w: FontWeight.w700, color: fg)),
        if (trailingIcon != null) ...[const SizedBox(width: 8), LIcon(trailingIcon!, size: 18, color: fg)],
      ],
    );
    return Opacity(
      opacity: disabled ? .5 : 1,
      child: DecoratedBox(
        decoration: deco,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: disabled ? null : onTap,
            child: Padding(padding: pad, child: content),
          ),
        ),
      ),
    );
  }
}

class ItemTile extends StatelessWidget {
  final String? icon;
  final String title;
  final String? subtitle;
  final String? subtitle2;
  final VoidCallback? onTap;
  final bool chevron;
  final Widget? trailing;
  const ItemTile(
      {super.key, this.icon, required this.title, this.subtitle, this.subtitle2, this.onTap, this.chevron = true, this.trailing});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.line),
        boxShadow: shadow(p),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              if (icon != null) ...[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: p.primarySoft, borderRadius: BorderRadius.circular(15)),
                  child: Center(child: LIcon(icon!, size: 22, color: p.primaryText)),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: sans(15.5, w: FontWeight.w600, color: p.text)),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(subtitle!, style: sans(13, color: p.muted))),
                  if (subtitle2 != null && subtitle2!.isNotEmpty)
                    Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(subtitle2!, style: sans(13, color: p.muted))),
                ]),
              ),
              if (trailing != null) trailing!,
              if (trailing == null && chevron && onTap != null) LIcon('next', size: 18, color: p.muted),
            ]),
          ),
        ),
      ),
    );
  }
}

// ============================================================ Formulaires
InputDecoration fieldDecoration(Pal p, {String? hint, Widget? suffix}) => InputDecoration(
      hintText: hint,
      hintStyle: sans(15, color: alpha(p.muted, .7)),
      filled: true,
      fillColor: p.field,
      isDense: false,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.lineStrong)),
      disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.lineStrong)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.primary2, width: 1.5)),
    );

class FieldLabel extends StatelessWidget {
  final String label;
  final Widget child;
  const FieldLabel(this.label, this.child, {super.key});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(label, style: sans(13, w: FontWeight.w600, color: context.pal.muted)),
        ),
        child,
      ]);
}

class LField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboard;
  final bool obscure;
  final int maxLines;
  final int? minLines;
  final String? hint;
  final bool enabled;
  final int? maxLength;
  final List<String>? autofill;
  const LField(this.label, this.controller,
      {super.key,
      this.keyboard,
      this.obscure = false,
      this.maxLines = 1,
      this.minLines,
      this.hint,
      this.enabled = true,
      this.maxLength,
      this.autofill});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return FieldLabel(
      label,
      TextField(
        controller: controller,
        keyboardType: keyboard,
        obscureText: obscure,
        maxLines: obscure ? 1 : maxLines,
        minLines: minLines,
        enabled: enabled,
        maxLength: maxLength,
        autofillHints: autofill,
        style: sans(15.5, color: p.text),
        decoration: fieldDecoration(p, hint: hint).copyWith(counterText: ''),
      ),
    );
  }
}

class DateField extends StatelessWidget {
  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? max;
  final bool required;
  const DateField(this.label, this.value, this.onChanged, {super.key, this.max, this.required = true});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return FieldLabel(
      label,
      InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final maxD = max != null ? parseD(max!) : DateTime(2100);
          var init = value != null && value!.isNotEmpty ? parseD(value!) : DateTime.now();
          if (init.isAfter(maxD)) init = maxD;
          final d = await showDatePicker(
            context: context,
            locale: const Locale('fr'),
            initialDate: init,
            firstDate: DateTime(1940),
            lastDate: maxD,
          );
          if (d != null) onChanged(iso(d));
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
          decoration: BoxDecoration(
            color: p.field,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.lineStrong),
          ),
          child: Row(children: [
            Expanded(
              child: Text(
                value == null || value!.isEmpty ? 'jj/mm/aaaa' : fmt(value!, 'dd/MM/yyyy'),
                style: sans(15.5, color: value == null || value!.isEmpty ? alpha(p.muted, .7) : p.text),
              ),
            ),
            if (!required && value != null && value!.isNotEmpty)
              GestureDetector(onTap: () => onChanged(null), child: LIcon('x', size: 18, color: p.muted))
            else
              LIcon('calendar', size: 18, color: p.muted),
          ]),
        ),
      ),
    );
  }
}

class LSelect extends StatelessWidget {
  final String label;
  final String? value;
  final List<MapEntry<String, String>> items;
  final ValueChanged<String?> onChanged;
  final String? hint;
  const LSelect(this.label, this.value, this.items, this.onChanged, {super.key, this.hint});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final v = items.any((e) => e.key == value) ? value : null;
    return FieldLabel(
      label,
      DropdownButtonFormField<String>(
        key: ValueKey('${v ?? ''}|${items.length}'),
        value: v,
        isExpanded: true,
        hint: hint == null ? null : Text(hint!, style: sans(15, color: alpha(p.muted, .7))),
        dropdownColor: p.card,
        borderRadius: BorderRadius.circular(14),
        icon: LIcon('next', size: 18, color: p.muted),
        decoration: fieldDecoration(p),
        style: sans(15.5, color: p.text),
        items: [for (final e in items) DropdownMenuItem(value: e.key, child: Text(e.value))],
        onChanged: onChanged,
      ),
    );
  }
}

class ChipsRow extends StatelessWidget {
  final List<MapEntry<String, String>> items;
  final String? selected;
  final ValueChanged<String> onSelect;
  const ChipsRow({super.key, required this.items, required this.selected, required this.onSelect});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 6),
      child: Row(children: [
        for (final e in items)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onSelect(e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  gradient: e.key == selected ? primaryGradient(p) : null,
                  color: e.key == selected ? null : p.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: e.key == selected ? Colors.transparent : p.lineStrong),
                  boxShadow: e.key == selected
                      ? [BoxShadow(color: p.glow, blurRadius: 18, spreadRadius: -8, offset: const Offset(0, 8))]
                      : null,
                ),
                child: Text(e.value,
                    style: sans(14, w: FontWeight.w500, color: e.key == selected ? Colors.white : p.text)),
              ),
            ),
          ),
      ]),
    );
  }
}

class Seg extends StatelessWidget {
  final List<MapEntry<String, String>> items;
  final String selected;
  final ValueChanged<String> onSelect;
  const Seg({super.key, required this.items, required this.selected, required this.onSelect});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: p.segBg, borderRadius: BorderRadius.circular(999)),
      child: Row(children: [
        for (final e in items)
          Expanded(
            child: GestureDetector(
              onTap: () => onSelect(e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: e.key == selected ? p.card : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: e.key == selected
                      ? [const BoxShadow(color: Color.fromRGBO(90, 30, 60, .25), blurRadius: 8, spreadRadius: -2, offset: Offset(0, 2))]
                      : null,
                ),
                child: Center(
                  child: Text(e.value,
                      style: sans(14,
                          w: e.key == selected ? FontWeight.w700 : FontWeight.w500,
                          color: e.key == selected ? p.text : p.muted)),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class Stars extends StatelessWidget {
  final int value;
  final double size;
  final ValueChanged<int>? onPick;
  const Stars({super.key, required this.value, this.size = 24, this.onPick});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var n = 1; n <= 5; n++)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPick == null ? null : () => onPick!(n),
          child: Padding(
            padding: EdgeInsets.all(onPick == null ? 0.5 : 2),
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 150),
              style: TextStyle(fontSize: size, height: 1, color: n <= value ? p.star : alpha(p.muted, .38)),
              child: const Text('★'),
            ),
          ),
        ),
    ]);
  }
}

class TrackRow extends StatelessWidget {
  final Widget left;
  final Widget right;
  final bool last;
  const TrackRow({super.key, required this.left, required this.right, this.last = false});
  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      padding: EdgeInsets.fromLTRB(0, 12, 0, last ? 0 : 12),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: p.line))),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: left), const SizedBox(width: 10), right]),
    );
  }
}

// ============================================================ Feuille du bas, boîte de confirmation, toasts
Future<T?> showSheet<T>(BuildContext context, String title, Widget Function(BuildContext) builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    barrierColor: context.pal.overlay,
    builder: (ctx) {
      final p = ctx.pal;
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 600, maxHeight: MediaQuery.of(ctx).size.height * .9),
            child: Container(
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                boxShadow: [BoxShadow(color: Colors.black.withAlpha(60), blurRadius: 40)],
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Center(
                        child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(color: p.lineStrong, borderRadius: BorderRadius.circular(4)))),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: Text(title, style: display(24, italic: true, color: p.text))),
                      IconBtn(icon: 'x', size: 20, label: 'Fermer', onTap: () => Navigator.of(ctx).pop()),
                    ]),
                    const SizedBox(height: 14),
                    builder(ctx),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

Future<bool> confirmDialog(BuildContext context,
    {required String title, String message = '', String confirmLabel = 'Confirmer', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierColor: context.pal.overlay,
    builder: (ctx) {
      final p = ctx.pal;
      return Dialog(
        backgroundColor: p.card,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(title, style: display(23, color: p.text)),
              if (message.isNotEmpty) ...[const SizedBox(height: 10), Muted(message)],
              const SizedBox(height: 18),
              Row(children: [
                Expanded(child: LBtn('Annuler', kind: BtnKind.ghost, onTap: () => Navigator.of(ctx).pop(false))),
                const SizedBox(width: 10),
                Expanded(
                    child: LBtn(confirmLabel,
                        kind: danger ? BtnKind.danger : BtnKind.primary, onTap: () => Navigator.of(ctx).pop(true))),
              ]),
            ]),
          ),
        ),
      );
    },
  );
  return r ?? false;
}

class Toasts {
  static final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
  static int _active = 0;
  static void ok(String m) => _show(m, true);
  static void err(String m) => _show(m, false);

  static void _show(String text, bool ok) {
    final overlay = navKey.currentState?.overlay;
    if (overlay == null || text.isEmpty) return;
    final slot = _active++;
    late OverlayEntry entry;
    entry = OverlayEntry(builder: (ctx) {
      final p = ctx.pal;
      return Positioned(
        left: 0,
        right: 0,
        bottom: navSpace(ctx) + slot * 54,
        child: IgnorePointer(
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              builder: (c, t, child) =>
                  Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 30 * (1 - t)), child: child)),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                constraints: const BoxConstraints(maxWidth: 520),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                decoration: BoxDecoration(
                  color: ok ? const Color(0xFF2F7A56) : const Color(0xFFB3263E),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [BoxShadow(color: Colors.black.withAlpha(70), blurRadius: 30, offset: const Offset(0, 12))],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Text(text, textAlign: TextAlign.center, style: sans(14, w: FontWeight.w500, color: Colors.white)),
                ),
              ),
            ),
          ),
        ),
      );
    });
    overlay.insert(entry);
    Timer(const Duration(milliseconds: 4500), () {
      entry.remove();
      _active = (_active - 1).clamp(0, 99);
    });
  }
}

/// Exécute une action, affiche un toast de succès ou d'erreur. Renvoie true si elle a réussi.
Future<bool> act(Future<dynamic> Function() fn, [String? success]) async {
  try {
    await fn();
    if (success != null) Toasts.ok(success);
    return true;
  } catch (e) {
    Toasts.err(errorMessage(e));
    return false;
  }
}

String numStr(dynamic v) => v is num ? num1(v) : (v?.toString() ?? '');
num toNum(dynamic v) => v is num ? v : (num.tryParse('$v') ?? 0);
