import 'package:material_ui/material_ui.dart';

import '../../../../theme/dio_lens_theme.dart';
import '../../domain/entities/dio_lens_simulation_rule.dart';
import '../../domain/entities/request_simulation_entity.dart';
import '../../domain/utils/simulation_labels.dart';

/// The `Simulated` / `SIM` tag on simulated requests.
class SimulationTag extends StatelessWidget {
  /// Creates the tag; [short] reads `SIM`.
  const SimulationTag({
    super.key,
    this.short = false,
    this.ruleName,
    this.onTap,
  });

  /// Reads `SIM` instead of `Simulated`.
  final bool short;

  /// Rule that simulated the request, for the tooltip and screen readers.
  final String? ruleName;

  /// Opens the rule.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final tag = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: theme.simulationBackground,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: theme.simulation.withValues(alpha: 0.45)),
      ),
      child: Text(
        short ? 'SIM' : 'Simulated',
        style: theme.monoTextStyle.copyWith(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: theme.simulation,
        ),
      ),
    );
    final label = ruleName == null ? 'Simulated' : 'Simulated by $ruleName';
    final child = onTap == null
        ? tag
        : GestureDetector(onTap: onTap, child: tag);
    return Tooltip(
      message: label,
      child: Semantics(label: label, button: onTap != null, child: child),
    );
  }
}

/// Uppercase label of an editor section, e.g. `WHICH REQUESTS`.
class SimulationSectionLabel extends StatelessWidget {
  /// Creates the label.
  const SimulationSectionLabel(this.text, {super.key});

  /// The label.
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.55,
          color: theme.textFaint,
        ),
      ),
    );
  }
}

/// Small bold label above a field, e.g. `Status`.
class SimulationFieldLabel extends StatelessWidget {
  /// Creates the label.
  const SimulationFieldLabel(this.text, {super.key, this.trailing});

  /// The label.
  final String text;

  /// Optional widget at the end, e.g. a caption.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            // Up to 60% of the row; the trailing widget takes the rest.
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: theme.textMuted,
                ),
              ),
            ),
            if (trailing case final trailing?) ...[
              const SizedBox(width: 8),
              Expanded(child: trailing),
            ],
          ],
        ),
      ),
    );
  }
}

/// A selectable card with a radio, a title and an optional second line.
class SimulationChoiceCard extends StatelessWidget {
  /// Creates the card.
  const SimulationChoiceCard({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.monoSubtitle = false,
    this.badge,
    this.icon,
  });

  /// Main line.
  final String title;

  /// Second line.
  final String? subtitle;

  /// Shows [subtitle] in the mono font (hosts and paths).
  final bool monoSubtitle;

  /// Small label after the title, e.g. `Default`.
  final String? badge;

  /// Icon between the radio and the text.
  final IconData? icon;

  /// Whether the card is picked.
  final bool selected;

  /// Picks the card.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final fg = selected ? theme.accent : theme.textFaint;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        button: true,
        child: Material(
          color: selected
              ? Color.alphaBlend(
                  theme.accent.withValues(alpha: 0.10),
                  theme.surface2,
                )
              : theme.surface2,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: selected ? theme.accent : theme.border),
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  _Radio(selected: selected),
                  const SizedBox(width: 12),
                  if (icon case final icon?) ...[
                    Icon(icon, size: 16, color: fg),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                title,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: theme.text,
                                ),
                              ),
                            ),
                            if (badge case final badge?) ...[
                              const SizedBox(width: 8),
                              Text(
                                badge,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: theme.textFaint,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (subtitle case final subtitle?) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textDirection: monoSubtitle
                                ? TextDirection.ltr
                                : null,
                            style:
                                (monoSubtitle
                                        ? theme.monoTextStyle
                                        : const TextStyle())
                                    .copyWith(
                                      fontSize: monoSubtitle ? 11.5 : 11.5,
                                      color: theme.textMuted,
                                    ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? theme.accent : theme.borderStrong,
          width: 1.6,
        ),
      ),
      alignment: Alignment.center,
      child: selected
          ? Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: theme.accent,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}

/// A row of equal segments with one picked, e.g. `Always · Next N ·
/// Sometimes`.
class SimulationSegmented<T> extends StatelessWidget {
  /// Creates the control.
  const SimulationSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
  });

  /// The segments, in order.
  final List<T> options;

  /// The picked segment.
  final T selected;

  /// Label of a segment.
  final String Function(T option) labelOf;

  /// Picks a segment.
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.surface2,
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final option in options)
              Expanded(
                child: Semantics(
                  selected: option == selected,
                  button: true,
                  child: Material(
                    color: option == selected
                        ? theme.accent
                        : Colors.transparent,
                    child: InkWell(
                      onTap: () => onChanged(option),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 10,
                        ),
                        child: Center(
                          child: Text(
                            labelOf(option),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: option == selected
                                  ? theme.onAccent
                                  : theme.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A muted info box with an icon.
class SimulationNote extends StatelessWidget {
  /// Creates the note; [warning] tints it.
  const SimulationNote(this.text, {super.key, this.warning = false});

  /// The note.
  final String text;

  /// Shows it as a warning.
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final fg = warning ? theme.warning : theme.textMuted;
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: warning ? theme.warningBackground : theme.surface2,
        border: Border.all(
          color: warning ? theme.warning.withValues(alpha: 0.4) : theme.border,
        ),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            warning ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
            size: 16,
            color: fg,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: warning ? theme.text : theme.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Overview tab's Simulation box: which rule simulated the request and
/// what it did, with a way to turn the rule off.
class SimulationOverviewBox extends StatelessWidget {
  /// Creates the box; [rule] is null once the rule is deleted.
  const SimulationOverviewBox({
    super.key,
    required this.simulation,
    this.rule,
    this.onOpenRule,
    this.onTurnOff,
    this.onShowSent,
  });

  /// Shows the request as it was sent, on the Request tab.
  final VoidCallback? onShowSent;

  /// What was recorded when the rule fired.
  final RequestSimulationEntity simulation;

  /// The rule as it is now.
  final DioLensSimulationRule? rule;

  /// Opens the rule.
  final VoidCallback? onOpenRule;

  /// Turns the rule off.
  final VoidCallback? onTurnOff;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final rule = this.rule;
    final behavior = DioLensSimulationBehavior.values
        .where((b) => b.name == simulation.behavior)
        .firstOrNull;
    final behaviorText = [
      if (behavior != null) behaviorLabel(behavior),
      if (rule != null &&
          rule.behavior == DioLensSimulationBehavior.networkFailure)
        networkFailureLabel(rule.networkFailure).title
      else if (rule?.statusCode case final code?)
        '$code ${statusReason(code)}',
    ].join(' · ');
    Widget row(String label, Widget value) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: theme.textFaint,
            ),
          ),
          const SizedBox(height: 4),
          value,
        ],
      ),
    );
    final mono = theme.monoTextStyle.copyWith(
      fontSize: 12.5,
      color: theme.text,
    );
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border.all(color: theme.simulation.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: theme.simulationBackground,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'SIMULATION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: theme.simulation,
                    ),
                  ),
                ),
                const SimulationTag(short: true),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                row(
                  'Rule',
                  rule == null
                      ? Text(
                          '${simulation.ruleName} (deleted)',
                          style: TextStyle(fontSize: 13, color: theme.text),
                        )
                      : InkWell(
                          onTap: onOpenRule,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  rule.name,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: theme.text,
                                    decoration: TextDecoration.underline,
                                    decorationColor: theme.textFaint,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 16,
                                color: theme.textMuted,
                              ),
                            ],
                          ),
                        ),
                ),
                if (behaviorText.isNotEmpty)
                  row('Behavior', Text(behaviorText, style: mono)),
                row(
                  'Delay',
                  Text(
                    rule?.delay == null ? 'None' : delayLabel(rule!.delay!),
                    style: mono,
                  ),
                ),
                if (rule != null)
                  row(
                    'Match',
                    Text(
                      rule.match.label,
                      textDirection: TextDirection.ltr,
                      style: mono,
                    ),
                  ),
                if (simulation.headerChanges.isNotEmpty)
                  row(
                    'Response headers',
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final c in simulation.headerChanges)
                          Text(
                            c,
                            textDirection: TextDirection.ltr,
                            style: mono.copyWith(
                              color: c.startsWith('−')
                                  ? theme.danger
                                  : theme.accent,
                            ),
                          ),
                      ],
                    ),
                  ),
                if (simulation.sentAs case final sent?)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.surface2,
                      border: Border.all(color: theme.border),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        row(
                          'Sent as',
                          Text(
                            '${sent.method} ${readableUri(sent.uri)}',
                            textDirection: TextDirection.ltr,
                            style: mono,
                            // A GraphQL document in the URL is long; the
                            // sent request has it in full.
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        for (final c in sent.changes)
                          Text(
                            c,
                            textDirection: TextDirection.ltr,
                            style: mono.copyWith(
                              fontSize: 12,
                              color: c.startsWith('−')
                                  ? theme.danger
                                  : theme.accent,
                            ),
                          ),
                        const SizedBox(height: 6),
                        TextButton.icon(
                          onPressed: () {
                            onShowSent?.call();
                            DefaultTabController.maybeOf(context)?.animateTo(1);
                          },
                          icon: const Icon(Icons.north_east_rounded, size: 16),
                          label: const Text('Show sent request'),
                        ),
                      ],
                    ),
                  ),
                if (rule != null && rule.enabled)
                  OutlinedButton.icon(
                    onPressed: onTurnOff,
                    icon: const Icon(Icons.block_rounded, size: 16),
                    label: const Text('Turn off this rule'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.danger,
                      backgroundColor: theme.dangerBackground,
                      side: BorderSide(
                        color: theme.danger.withValues(alpha: 0.4),
                      ),
                    ),
                  )
                else
                  Text(
                    'This rule is off. Requests go to the server as usual.',
                    style: TextStyle(fontSize: 12, color: theme.textFaint),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A card with a title and a one-line summary that opens to show [child]
/// in place, e.g. Response headers.
class SimulationCollapsible extends StatelessWidget {
  /// Creates the card.
  const SimulationCollapsible({
    super.key,
    required this.title,
    required this.summary,
    required this.open,
    required this.onToggle,
    required this.child,
  });

  /// Title.
  final String title;

  /// Shown under the title.
  final String summary;

  /// Whether [child] is shown.
  final bool open;

  /// Opens or closes the card.
  final VoidCallback onToggle;

  /// The content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.surface2,
        border: Border.all(color: theme.border),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: open,
            button: true,
            child: InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: theme.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            summary,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: theme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: open ? 0.25 : 0,
                      duration: const Duration(milliseconds: 150),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: theme.textFaint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: child,
            ),
        ],
      ),
    );
  }
}

/// [uri] with its query decoded, e.g. `?query=query User($id: ID!) {…}`
/// rather than `?query=query+User%28%24id…`.
String readableUri(Uri uri) {
  if (!uri.hasQuery) return '$uri';
  final base = uri.replace(query: '').toString();
  final query = [for (final part in uri.query.split('&')) _decode(part)]
      .join('&');
  return '${base.endsWith('?') ? base : '$base?'}$query';
}

String _decode(String part) {
  try {
    return Uri.decodeQueryComponent(part);
  } on FormatException {
    return part;
  } on ArgumentError {
    return part;
  }
}

/// Top of the Response tab for a simulated request: says whether the response
/// was made up or came from the server through the rule, and what the rule
/// changed in it.
class SimulatedResponseBanner extends StatelessWidget {
  /// Creates the banner.
  const SimulatedResponseBanner({
    super.key,
    required this.simulation,
    this.onOpenRule,
  });

  /// What was recorded when the rule fired.
  final RequestSimulationEntity simulation;

  /// Opens the rule; null hides the link.
  final VoidCallback? onOpenRule;

  @override
  Widget build(BuildContext context) {
    final theme = DioLensTheme.of(context);
    final behavior = DioLensSimulationBehavior.values
        .where((b) => b.name == simulation.behavior)
        .firstOrNull;
    final (title, detail) = switch (behavior) {
      DioLensSimulationBehavior.realResponse => (
        'Real response, through a rule',
        'From the server; the rule may change its status, headers or timing',
      ),
      DioLensSimulationBehavior.networkFailure => (
        'Simulated network failure',
        "The server wasn't called",
      ),
      DioLensSimulationBehavior.malformedBody => (
        'Simulated malformed body',
        'The body was broken on purpose',
      ),
      DioLensSimulationBehavior.httpError => (
        'Simulated HTTP error',
        "Made up by the rule; the server wasn't called",
      ),
      DioLensSimulationBehavior.mockResponse || null => (
        'Simulated response',
        "Made up by the rule; the server wasn't called",
      ),
    };
    final mono = theme.monoTextStyle.copyWith(fontSize: 12, color: theme.text);
    return Semantics(
      container: true,
      label: '$title by ${simulation.ruleName}',
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: theme.simulationBackground,
          border: Border.all(color: theme.simulation.withValues(alpha: 0.5)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.science_outlined,
                    size: 16,
                    color: theme.simulation,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: theme.simulation,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const SimulationTag(short: true),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              detail,
              style: TextStyle(fontSize: 12, color: theme.textMuted),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: onOpenRule,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Rule ',
                      style: TextStyle(color: theme.textMuted),
                    ),
                    TextSpan(
                      text: simulation.ruleName,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: theme.text,
                        decoration: onOpenRule == null
                            ? null
                            : TextDecoration.underline,
                        decorationColor: theme.textFaint,
                      ),
                    ),
                    if (simulation.effect.isNotEmpty)
                      TextSpan(
                        text: ' · ${simulation.effect}',
                        style: TextStyle(color: theme.textMuted),
                      ),
                  ],
                ),
                style: const TextStyle(fontSize: 12),
              ),
            ),
            if (simulation.headerChanges.isNotEmpty) ...[
              const SizedBox(height: 6),
              for (final c in simulation.headerChanges)
                Text(
                  c,
                  textDirection: TextDirection.ltr,
                  style: mono.copyWith(
                    color: c.startsWith('−') ? theme.danger : theme.accent,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
