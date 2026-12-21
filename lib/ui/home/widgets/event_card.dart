import 'dart:convert';
import 'dart:typed_data';

import 'package:eventoweb_secretaria_front/data/models/events/dto_evento.dart';
import 'package:eventoweb_secretaria_front/domain/situacao_evento.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/themes/app_colors.dart';
import '../../core/themes/app_tokens.dart';
import '../../core/ui/status_badge.dart';

/// Estilo do badge para cada situação de evento.
StatusStyle estiloSituacaoEvento(BuildContext context, SituacaoEvento situacao) {
  final status = StatusColors.of(context);
  return switch (situacao) {
    SituacaoEvento.inscricoesAbertas => status.periodoInscricoesAbertas,
    SituacaoEvento.emAndamento => status.periodoEmAndamento,
    SituacaoEvento.emBreve => status.periodoEmBreve,
    SituacaoEvento.inscricoesEncerradas => status.periodoInscricoesEncerradas,
    SituacaoEvento.encerrado => status.periodoEncerrado,
  };
}

/// Card de evento. Vertical no desktop/tablet; horizontal no mobile.
/// O card inteiro é clicável e leva ao evento.
class EventCard extends StatefulWidget {
  const EventCard({
    required this.evento,
    required this.onGerenciarClick,
    this.horizontal = false,
    super.key,
  });

  final DTOEvento evento;
  final VoidCallback onGerenciarClick;
  final bool horizontal;

  @override
  State<EventCard> createState() => _EventCardState();
}

class _EventCardState extends State<EventCard> {
  static final _dateFormat = DateFormat('dd/MM/yyyy');
  bool _hover = false;
  Uint8List? _logo;

  @override
  void initState() {
    super.initState();
    _decodeLogo();
  }

  @override
  void didUpdateWidget(covariant EventCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.evento.logotipo != widget.evento.logotipo) _decodeLogo();
  }

  void _decodeLogo() {
    final logotipo = widget.evento.logotipo;
    if (logotipo == null || logotipo.isEmpty) {
      _logo = null;
      return;
    }
    try {
      _logo = base64Decode(logotipo);
    } on FormatException {
      _logo = null;
    }
  }

  String get _inscricoes =>
      '${_dateFormat.format(widget.evento.dataInicialInscricao)} a ${_dateFormat.format(widget.evento.dataFinalInscricao)}';

  String get _realizacao =>
      '${_dateFormat.format(widget.evento.dataInicialRealizacao)} a ${_dateFormat.format(widget.evento.dataFinalRealizacao)}';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final situacao = SituacaoEvento.de(widget.evento);
    final borderColor = _hover ? AppColors.of(context).borderHover : cs.outlineVariant;

    return Semantics(
      button: true,
      label: 'Gerenciar ${widget.evento.nome}',
      excludeSemantics: false,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: borderColor),
          boxShadow: _hover ? AppShadows.elevation1 : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onGerenciarClick,
            onHover: (value) => setState(() => _hover = value),
            child: widget.horizontal ? _buildHorizontal(context, situacao) : _buildVertical(context, situacao),
          ),
        ),
      ),
    );
  }

  Widget _buildVertical(BuildContext context, SituacaoEvento situacao) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 120,
          decoration: BoxDecoration(
            color: _logo == null ? AppPalette.brand50 : cs.surfaceContainerLow,
            border: Border(bottom: BorderSide(color: cs.surfaceContainerHigh)),
          ),
          padding: const EdgeInsets.all(AppSpacing.s3),
          alignment: Alignment.center,
          child: _Logo(bytes: _logo, nome: widget.evento.nome, placeholderSize: 72),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.s4, 14, AppSpacing.s4, AppSpacing.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusBadge(label: situacao.descricao, style: estiloSituacaoEvento(context, situacao)),
                const SizedBox(height: 10),
                Text(
                  widget.evento.nome,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(height: 22 / 16, letterSpacing: 0),
                ),
                const SizedBox(height: 10),
                _InfoRow(icon: Icons.how_to_reg_outlined, text: 'Inscrições: $_inscricoes'),
                const SizedBox(height: 6),
                _InfoRow(icon: Icons.event_outlined, text: 'Realização: $_realizacao'),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4, vertical: 10),
          decoration: BoxDecoration(
            color: _hover ? const Color(0xFFFBF1E8) : null,
            border: Border(top: BorderSide(color: cs.surfaceContainerHigh)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            spacing: AppSpacing.s1,
            children: [
              Flexible(
                child: Text(
                  'Gerenciar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge?.copyWith(color: AppPalette.brand700),
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, size: 18, color: AppPalette.brand700),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHorizontal(BuildContext context, SituacaoEvento situacao) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.s3,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: _logo == null ? AppPalette.brand100 : cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            padding: _logo == null ? EdgeInsets.zero : const EdgeInsets.all(AppSpacing.s1),
            alignment: Alignment.center,
            child: _Logo(bytes: _logo, nome: widget.evento.nome, placeholderSize: 72, fontSize: 22),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                StatusBadge(
                  label: situacao.descricao,
                  style: estiloSituacaoEvento(context, situacao),
                  dense: true,
                ),
                Text(
                  widget.evento.nome,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(height: 22 / 16, letterSpacing: 0),
                ),
                Text(
                  'Inscrições: $_inscricoes\nRealização: $_realizacao',
                  style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(
            height: 72,
            child: Center(child: Icon(Icons.chevron_right_rounded, color: AppPalette.brand700)),
          ),
        ],
      ),
    );
  }
}

/// Logotipo do evento ou, sem imagem, as iniciais sobre fundo tonal.
class _Logo extends StatelessWidget {
  const _Logo({required this.bytes, required this.nome, required this.placeholderSize, this.fontSize = 26});

  final Uint8List? bytes;
  final String nome;
  final double placeholderSize;
  final double fontSize;

  static const _ignorar = {'de', 'da', 'do', 'das', 'dos', 'e', 'a', 'o', 'com', 'em', 'para', '-', '—'};

  static String iniciais(String nome) {
    final palavras = nome
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty && !_ignorar.contains(p.toLowerCase()) && RegExp(r'^[A-Za-zÀ-ÿ]').hasMatch(p))
        .toList();
    if (palavras.isEmpty) return '?';
    if (palavras.length == 1) return palavras.first.substring(0, 1).toUpperCase();
    return (palavras[0][0] + palavras[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    if (bytes != null) {
      return Image.memory(
        bytes!,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        semanticLabel: 'Logotipo de $nome',
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => ExcludeSemantics(
        child: Container(
          width: placeholderSize,
          height: placeholderSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppPalette.brand100,
            borderRadius: BorderRadius.circular(placeholderSize / 4),
          ),
          child: Text(
            iniciais(nome),
            style: TextStyle(color: AppPalette.brand700, fontSize: fontSize, fontWeight: FontWeight.w700),
          ),
        ),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      spacing: 6,
      children: [
        Icon(icon, size: 16, color: color),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
