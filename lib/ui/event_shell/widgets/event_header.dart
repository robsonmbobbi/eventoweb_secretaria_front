import 'dart:convert';
import 'dart:typed_data';

import 'package:eventoweb_secretaria_front/data/models/events/dto_evento.dart';
import 'package:eventoweb_secretaria_front/domain/situacao_evento.dart';
import 'package:flutter/material.dart';

import '../../core/themes/app_tokens.dart';
import '../../core/ui/formatacao.dart';
import '../../core/ui/skeleton.dart';
import '../../core/ui/status_badge.dart';
import '../../home/widgets/event_card.dart' show estiloSituacaoEvento;

/// Item da trilha (breadcrumb).
class Trilha {
  const Trilha(this.label, [this.onTap]);

  final String label;
  final VoidCallback? onTap;
}

/// Cabeçalho do evento (todas as telas dentro do evento): trilha no desktop,
/// Voltar, logotipo, nome, badge de período e datas.
class EventHeader extends StatelessWidget {
  const EventHeader({
    super.key,
    required this.evento,
    required this.trilha,
    required this.onVoltar,
    this.loading = false,
  });

  final DTOEvento? evento;
  final List<Trilha> trilha;
  final VoidCallback onVoltar;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final mobile = AppBreakpoints.ofContext(context) == AppBreakpoint.mobile;
    final margem = AppBreakpoints.pageMargin(AppBreakpoints.ofContext(context));

    final ev = evento;
    final Widget identidade;
    if (loading || ev == null) {
      identidade = SkeletonPulse(
        label: 'Carregando o evento',
        child: Row(
          spacing: AppSpacing.s4,
          children: [
            SkeletonBox(width: mobile ? 32 : 48, height: mobile ? 32 : 48, radius: AppRadius.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s2,
                children: const [SkeletonBox(width: 260, height: 18), SkeletonBox(width: 320, height: 12)],
              ),
            ),
          ],
        ),
      );
    } else {
      final situacao = SituacaoEvento.de(ev);
      final badge = StatusBadge(
        label: situacao.descricao,
        style: estiloSituacaoEvento(context, situacao),
        dense: mobile,
      );
      final datas = [
        (Icons.how_to_reg_outlined, 'Inscrições ${Fmt.data(ev.dataInicialInscricao)} a ${Fmt.data(ev.dataFinalInscricao)}'),
        (Icons.event_outlined, 'Realização ${Fmt.data(ev.dataInicialRealizacao)} a ${Fmt.data(ev.dataFinalRealizacao)}'),
      ];
      final estiloDatas = text.bodySmall?.copyWith(fontSize: mobile ? 12 : 13, height: 18 / 13, color: cs.onSurfaceVariant);

      identidade = Row(
        crossAxisAlignment: mobile ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        spacing: mobile ? AppSpacing.s3 : AppSpacing.s4,
        children: [
          EventLogo(evento: ev, size: mobile ? 32 : 48),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: mobile ? 6 : AppSpacing.s1,
              children: [
                if (mobile)
                  badge
                else
                  Wrap(
                    spacing: AppSpacing.s3,
                    runSpacing: AppSpacing.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Semantics(header: true, child: Text(ev.nome, style: text.titleLarge)),
                      badge,
                    ],
                  ),
                Wrap(
                  spacing: AppSpacing.s4,
                  runSpacing: 2,
                  children: [
                    for (final (icone, texto) in datas)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          if (!mobile) Icon(icone, size: 16, color: cs.onSurfaceVariant),
                          Flexible(child: Text(texto, style: estiloDatas)),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (mobile) {
      return Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainerLowest,
          border: Border(bottom: BorderSide(color: cs.outlineVariant)),
        ),
        padding: EdgeInsets.fromLTRB(AppSpacing.s1, AppSpacing.s1, AppSpacing.s4, trilha.length > 2 ? AppSpacing.s1 : AppSpacing.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Voltar',
                  onPressed: onVoltar,
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: cs.onSurface,
                ),
                Expanded(
                  child: trilha.length > 2
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(trilha.last.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleMedium),
                            ),
                            Text(
                              ev?.nome ?? 'Carregando…',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ],
                        )
                      : Semantics(
                          header: true,
                          child: Text(
                            loading ? 'Carregando…' : (ev?.nome ?? 'Evento'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium,
                          ),
                        ),
                ),
              ],
            ),
            if (trilha.length <= 2)
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.s3),
                child: identidade,
              ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        border: Border(bottom: BorderSide(color: cs.outlineVariant)),
      ),
      padding: EdgeInsets.fromLTRB(margem, AppSpacing.s4, margem, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.s3,
        children: [
          _Breadcrumb(trilha),
          Row(
            spacing: AppSpacing.s4,
            children: [
              TextButton.icon(
                onPressed: onVoltar,
                style: TextButton.styleFrom(foregroundColor: cs.onSurface),
                icon: const Icon(Icons.arrow_back_rounded, size: 20),
                label: const Text('Voltar'),
              ),
              Container(width: 1, height: 32, color: cs.outlineVariant),
              Expanded(child: identidade),
            ],
          ),
        ],
      ),
    );
  }
}

class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb(this.itens);

  final List<Trilha> itens;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final estilo = Theme.of(context).textTheme.bodySmall;

    return Semantics(
      container: true,
      label: 'Trilha',
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.s1,
        children: [
          for (var i = 0; i < itens.length; i++) ...[
            if (i > 0) Icon(Icons.chevron_right_rounded, size: 16, color: cs.onSurfaceVariant),
            if (i < itens.length - 1 && itens[i].onTap != null)
              InkWell(
                onTap: itens[i].onTap,
                borderRadius: BorderRadius.circular(AppRadius.xs),
                child: Text(itens[i].label, style: estilo?.copyWith(color: AppPalette.brand700)),
              )
            else
              Text(itens[i].label, style: estilo?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ],
      ),
    );
  }
}

/// Logotipo do evento (base64) ou iniciais sobre fundo tonal.
class EventLogo extends StatelessWidget {
  const EventLogo({super.key, required this.evento, required this.size});

  final DTOEvento evento;
  final double size;

  static final _cache = <String, Uint8List?>{};

  Uint8List? get _bytes {
    final logo = evento.logotipo;
    if (logo == null || logo.isEmpty) return null;
    return _cache.putIfAbsent(logo, () {
      try {
        return base64Decode(logo);
      } on FormatException {
        return null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    final raio = BorderRadius.circular(size >= 48 ? AppRadius.md : AppRadius.sm);

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: bytes == null ? AppPalette.brand100 : Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: raio,
      ),
      alignment: Alignment.center,
      child: bytes != null
          ? Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true, semanticLabel: 'Logotipo de ${evento.nome}')
          : ExcludeSemantics(
              child: Text(
                Fmt.iniciais(evento.nome),
                style: TextStyle(color: AppPalette.brand700, fontWeight: FontWeight.w700, fontSize: size * 0.36),
              ),
            ),
    );
  }
}
