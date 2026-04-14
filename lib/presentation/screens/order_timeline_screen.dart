import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/historique_commande.dart';
import '../providers/order_provider.dart';
import '../providers/historique_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Écran principal
// ─────────────────────────────────────────────────────────────────────────────
class OrderTimelineScreen extends ConsumerStatefulWidget {
  final String cmdId;
  final CmdEntry order;
  final bool isEmbedded;

  const OrderTimelineScreen({
    super.key,
    required this.cmdId,
    required this.order,
    this.isEmbedded = false,
  });

  @override
  ConsumerState<OrderTimelineScreen> createState() =>
      _OrderTimelineScreenState();
}

class _OrderTimelineScreenState extends ConsumerState<OrderTimelineScreen> {
  // ── Design tokens ──────────────────────────────────────────────────────────
  static const _blue = Color(0xFF2351BE);
  static const _blueLight = Color(0xFFEEF2FF);
  static const Color _green = Color(0xFF00897B);
  static const Color _orange = Color(0xFFE65100);
  static const Color _purple = Color(0xFF6A1B9A);
  static const Color _teal = Color(0xFF00838F);
  static const Color _lime = Color(0xFF558B2F);
  static const Color _indigo = Color(0xFF3949AB);
  static const Color _red = Color(0xFFC62828);

  bool _dialogShown = false;

  @override
  void initState() {
    super.initState();
    // Déclencher le chargement après le premier frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(historiqueProvider(widget.cmdId).notifier).load();
    });
  }

  // ── Dialogue API indisponible ──────────────────────────────────────────────
  void _showApiErrorDialog(String message) {
    if (_dialogShown) return;
    _dialogShown = true;

    showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _red.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.cloud_off_rounded, color: _red, size: 22),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Service indisponible',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1F36),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8F0),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _orange.withAlpha(60)),
              ),
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF5D4037),
                  height: 1.5,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Souhaitez-vous utiliser les données locales (JSON) à la place ?',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF3D4566),
                height: 1.5,
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          OutlinedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref
                  .read(historiqueProvider(widget.cmdId).notifier)
                  .declineFallback();
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF8A93A6),
              side: const BorderSide(color: Color(0xFFCDD5E0)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Non, continuer sans'),
          ),
          const SizedBox(width: 6),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref
                  .read(historiqueProvider(widget.cmdId).notifier)
                  .useLocalFallback();
            },
            style: FilledButton.styleFrom(
              backgroundColor: _blue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Oui, données locales'),
          ),
        ],
      ),
    ).then((_) => _dialogShown = false);
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(historiqueProvider(widget.cmdId));

    // Afficher le dialogue si l'API a échoué
    if (state.apiFailedAndUserDeciding &&
        !_dialogShown &&
        state.errorMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showApiErrorDialog(state.errorMessage!);
      });
    }

    if (widget.isEmbedded) {
      return _buildContent(state);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FF),
      body: SafeArea(child: _buildContent(state)),
    );
  }

  Widget _buildContent(HistoriqueState state) {
    return Column(
      children: [
        if (!widget.isEmbedded) _buildTopBar(),
        _buildSourceBadge(state),
        Expanded(
          child: state.isLoading
              ? _buildLoading()
              : state.data == null
              ? _buildEmptyState(state.errorMessage)
              : Stack(
                  children: [
                    _buildTimelineTab(state.data!),
                    Positioned(
                      bottom: 16,
                      right: 16,
                      child: FloatingActionButton.extended(
                        onPressed: () => _showAnalyseDialog(state.data!),
                        backgroundColor: _indigo,
                        icon: const Icon(Icons.analytics_rounded, color: Colors.white, size: 20),
                        label: const Text('Analyse', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        elevation: 4,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  // ── Top Bar ────────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _blueLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: _blue,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Image.asset('assets/logo_etc.png', height: 28, fit: BoxFit.contain),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'S4TRACK',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: _blue,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  'Historique · CMD ${widget.order.cmd}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1F36),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Bouton refresh
          IconButton(
            onPressed: () {
              _dialogShown = false;
              ref.read(historiqueProvider(widget.cmdId).notifier).refresh();
            },
            icon: const Icon(Icons.refresh_rounded, color: _blue),
            tooltip: 'Actualiser',
          ),
        ],
      ),
    );
  }

  // ── Badge source (API / JSON) ──────────────────────────────────────────────
  Widget _buildSourceBadge(HistoriqueState state) {
    if (state.source == HistoriqueSource.none && !state.isLoading) {
      return const SizedBox.shrink();
    }
    if (state.isLoading) return const SizedBox.shrink();

    final isApi = state.source == HistoriqueSource.api;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isApi ? _green.withAlpha(20) : _orange.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isApi ? Icons.cloud_done_rounded : Icons.folder_open_rounded,
            size: 14,
            color: isApi ? _green : _orange,
          ),
          const SizedBox(width: 6),
          Text(
            isApi ? 'Données API SAP en direct' : 'Données locales (JSON)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isApi ? _green : _orange,
            ),
          ),
        ],
      ),
    );
  }

  // ── Loading ────────────────────────────────────────────────────────────────
  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: _blue),
          const SizedBox(height: 16),
          Text(
            'Chargement de l\'historique…',
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
        ],
      ),
    );
  }

  // ── État vide / erreur ─────────────────────────────────────────────────────
  Widget _buildEmptyState(String? message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _blueLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.history_toggle_off_rounded,
                size: 48,
                color: _blue,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Aucune donnée disponible',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1F36),
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Color(0xFF8A93A6)),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                _dialogShown = false;
                ref.read(historiqueProvider(widget.cmdId).notifier).refresh();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Analyse Button ──
  Widget _buildAnalyseButton(HistoriqueCommande h) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: FilledButton.icon(
        onPressed: () => _showAnalyseDialog(h),
        icon: const Icon(Icons.analytics_rounded),
        label: const Text('Analyse des temps de production'),
        style: FilledButton.styleFrom(
          backgroundColor: _indigo,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  void _showAnalyseDialog(HistoriqueCommande h) {
    DateTime? parseCustom(String d, String t) {
      try {
        final parts = d.split('.');
        if (parts.length != 3) return null;
        int year = int.parse(parts[2]);
        int month = int.parse(parts[1]);
        int day = int.parse(parts[0]);
        int hour = 0;
        int min = 0;
        int sec = 0;
        if (t.isNotEmpty) {
          final tparts = t.split(':');
          if (tparts.isNotEmpty) hour = int.parse(tparts[0]);
          if (tparts.length > 1) min = int.parse(tparts[1]);
          if (tparts.length > 2) sec = int.parse(tparts[2]);
        }
        return DateTime(year, month, day, hour, min, sec);
      } catch (e) {
        return null;
      }
    }

    final phaseMap = <String, DateTime>{};

    void add(String t, String d, String hr) {
      if (HistoriqueCommande.isValidDate(d)) {
        final dt = parseCustom(d, hr);
        if (dt != null) {
          if (!phaseMap.containsKey(t) || dt.isBefore(phaseMap[t]!)) {
            phaseMap[t] = dt;
          }
        }
      }
    }

    add('Création', h.dateCr, h.heureCr);
    add('Patronage', h.datePatronage, h.heurePatronage);
    add('Signature', h.dateSign, '');
    add('Lancement', h.dateOfCoup, '');
    for (var i in h.coup) add('Coupe', i.dateC, i.heureC);
    for (var i in h.blCoup) add('Expédition Conf.', i.dateBl, i.heureBl);
    for (var i in h.recpConf) add('Réception Conf.', i.dateBl, i.heureBl);
    for (var i in h.blAnimation) add('Animation', i.dateBl, i.heureBl);
    for (var i in h.blLava) add('Expédition Lavage', i.dateBl, i.heureBl);
    for (var i in h.recpLava) add('Réception Lavage', i.dateBl, i.heureBl);
    for (var i in h.blRetour) add('Retour Matière', i.dateBl, i.heureBl);
    for (var i in h.listeColisage) add('Colisage', i.dateEx, '');

    final flatItems = phaseMap.entries.map((e) => {'title': e.key, 'dt': e.value}).toList();

    flatItems.sort(
      (a, b) => (a['dt'] as DateTime).compareTo(b['dt'] as DateTime),
    );

    List<Widget> analysisRows = [];
    if (flatItems.length < 2) {
      analysisRows.add(const Text('Pas assez de données pour l\'analyse.'));
    } else {
      Duration total = (flatItems.last['dt'] as DateTime).difference(
        flatItems.first['dt'] as DateTime,
      );
      analysisRows.add(
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: Colors.indigo.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'Durée totale : ${total.inDays} jours et ${total.inHours % 24} h',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.indigo,
            ),
          ),
        ),
      );

      for (int i = 1; i < flatItems.length; i++) {
        final prev = flatItems[i - 1];
        final curr = flatItems[i];
        final Duration diff = (curr['dt'] as DateTime).difference(
          prev['dt'] as DateTime,
        );
        analysisRows.add(
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.timer_outlined, color: Colors.blueGrey),
            title: Text(
              '${prev['title']}  ➔  ${curr['title']}',
              style: const TextStyle(fontSize: 14),
            ),
            subtitle: Text(
              'Délai : ${diff.inDays} j ${diff.inHours % 24} h',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
                fontSize: 13,
              ),
            ),
          ),
        );
        analysisRows.add(const Divider(height: 1));
      }
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Analyse des temps de production',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(shrinkWrap: true, children: analysisRows),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Fermer',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // TAB 1 : TIMELINE GLOBALE
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildTimelineTab(HistoriqueCommande h) {
    final groups = <_TimelineGroup>[];

    groups.add(
      _TimelineGroup(
        title: 'Création de la commande',
        icon: Icons.receipt_long_rounded,
        color: _blue,
        isCompleted: HistoriqueCommande.isValidDate(h.dateCr),
        items: HistoriqueCommande.isValidDate(h.dateCr)
            ? [
                _TimelineItem(
                  date: h.dateCr,
                  heure: h.heureCr,
                  subtitle: 'Par ${h.userCr.isNotEmpty ? h.userCr : "—"}',
                  badge: 'CMD ${h.vbeln}',
                ),
              ]
            : [],
      ),
    );

    groups.add(
      _TimelineGroup(
        title: 'Patronage',
        icon: Icons.design_services_rounded,
        color: _indigo,
        isCompleted: HistoriqueCommande.isValidDate(h.datePatronage),
        items: HistoriqueCommande.isValidDate(h.datePatronage)
            ? [
                _TimelineItem(
                  date: h.datePatronage,
                  heure: h.heurePatronage,
                  subtitle: 'Validation du patron de coupe',
                ),
              ]
            : [],
      ),
    );

    groups.add(
      _TimelineGroup(
        title: 'Signature',
        icon: Icons.draw_rounded,
        color: _purple,
        isCompleted: HistoriqueCommande.isValidDate(h.dateSign),
        items: HistoriqueCommande.isValidDate(h.dateSign)
            ? [
                _TimelineItem(
                  date: h.dateSign,
                  heure: '',
                  subtitle: 'Commande signée',
                ),
              ]
            : [],
      ),
    );

    groups.add(
      _TimelineGroup(
        title: 'Ordre de fabrication Coupe',
        icon: Icons.content_cut_rounded,
        color: _teal,
        isCompleted: HistoriqueCommande.isValidDate(h.dateOfCoup),
        items: HistoriqueCommande.isValidDate(h.dateOfCoup)
            ? [
                _TimelineItem(
                  date: h.dateOfCoup,
                  heure: '',
                  subtitle: 'Lancement de la coupe',
                ),
              ]
            : [],
      ),
    );

    // REMOVED: Demandé par client phase as per user request

    final coupeItems = h.coup
        .where((c) => HistoriqueCommande.isValidDate(c.dateC))
        .map(
          (c) => _TimelineItem(
            date: c.dateC,
            heure: c.heureC,
            subtitle: '',
            badge: '${c.qteC} pcs',
          ),
        )
        .toList();
    groups.add(
      _TimelineGroup(
        title: 'Coupe réalisée',
        icon: Icons.cut_rounded,
        color: _teal,
        isCompleted: coupeItems.isNotEmpty,
        items: coupeItems,
      ),
    );

    final blCoupItems = h.blCoup
        .where((c) => HistoriqueCommande.isValidDate(c.dateBl))
        .map(
          (c) => _TimelineItem(
            date: c.dateBl,
            heure: c.heureBl,
            subtitle:
                'BL ${c.bl} · ${c.destination}\nChauffeur: ${c.chauffeur}',
            badge: '${c.qte} pcs',
          ),
        )
        .toList();
    groups.add(
      _TimelineGroup(
        title: 'Expédition → Confection',
        icon: Icons.local_shipping_rounded,
        color: _orange,
        isCompleted: blCoupItems.isNotEmpty,
        items: blCoupItems,
      ),
    );

    final recpConfItems = h.recpConf
        .where((c) => HistoriqueCommande.isValidDate(c.dateBl))
        .map(
          (c) => _TimelineItem(
            date: c.dateBl,
            heure: c.heureBl,
            subtitle: 'BL ${c.bl} · ${c.destination}',
            badge: '${c.qte} pcs',
          ),
        )
        .toList();
    groups.add(
      _TimelineGroup(
        title: 'Réception Confection',
        icon: Icons.factory_outlined,
        color: _green,
        isCompleted: recpConfItems.isNotEmpty,
        items: recpConfItems,
      ),
    );

    final animItems = h.blAnimation
        .where((c) => HistoriqueCommande.isValidDate(c.dateBl))
        .map(
          (c) => _TimelineItem(
            date: c.dateBl,
            heure: c.heureBl,
            subtitle: 'BL ${c.bl} · ${c.destination}',
            badge: '${c.qte} pcs',
          ),
        )
        .toList();
    groups.add(
      _TimelineGroup(
        title: 'Animation',
        icon: Icons.architecture_rounded,
        color: _indigo,
        isCompleted: animItems.isNotEmpty,
        items: animItems,
      ),
    );

    final blLavaItems = h.blLava
        .where((c) => HistoriqueCommande.isValidDate(c.dateBl))
        .map(
          (c) => _TimelineItem(
            date: c.dateBl,
            heure: c.heureBl,
            subtitle:
                'BL ${c.bl} · ${c.destination}\nChauffeur: ${c.chauffeur}',
            badge: '${c.qte} pcs',
          ),
        )
        .toList();
    groups.add(
      _TimelineGroup(
        title: 'Expédition → Lavage',
        icon: Icons.local_laundry_service_rounded,
        color: _teal,
        isCompleted: blLavaItems.isNotEmpty,
        items: blLavaItems,
      ),
    );

    final recpLavaItems = h.recpLava
        .where((c) => HistoriqueCommande.isValidDate(c.dateBl))
        .map(
          (c) => _TimelineItem(
            date: c.dateBl,
            heure: c.heureBl,
            subtitle: 'BL ${c.bl} · ${c.destination}',
            badge: '${c.qte} pcs',
          ),
        )
        .toList();
    groups.add(
      _TimelineGroup(
        title: 'Réception Lavage',
        icon: Icons.dry_cleaning_rounded,
        color: _lime,
        isCompleted: recpLavaItems.isNotEmpty,
        items: recpLavaItems,
      ),
    );

    final retourItems = h.blRetour
        .where((c) => HistoriqueCommande.isValidDate(c.dateBl))
        .map(
          (c) => _TimelineItem(
            date: c.dateBl,
            heure: c.heureBl,
            subtitle:
                'BL ${c.bl} · ${c.destination}\nChauffeur: ${c.chauffeur}',
            badge: '${c.qte} pcs',
          ),
        )
        .toList();
    groups.add(
      _TimelineGroup(
        title: 'Retour Matière',
        icon: Icons.undo_rounded,
        color: _red,
        isCompleted: retourItems.isNotEmpty,
        items: retourItems,
      ),
    );

    final coliItems = h.listeColisage
        .where((c) => HistoriqueCommande.isValidDate(c.dateEx))
        .map(
          (c) => _TimelineItem(
            date: c.dateEx,
            heure: '',
            subtitle: '${c.nCol} colis',
            badge: '${c.qteEmb} pcs',
          ),
        )
        .toList();
    groups.add(
      _TimelineGroup(
        title: 'Colisage & Expédition',
        icon: Icons.inventory_2_rounded,
        color: _purple,
        isCompleted: coliItems.isNotEmpty,
        items: coliItems,
      ),
    );

    final Map<String, _TimelineItem> uniqueFactures = {};
    for (var c in h.listeColisage) {
       if (HistoriqueCommande.isValidDate(c.dateEx) && c.nFact.isNotEmpty) {
           if (!uniqueFactures.containsKey(c.nFact)) {
               uniqueFactures[c.nFact] = _TimelineItem(
                 date: c.dateEx,
                 heure: '',
                 subtitle: 'Facture générée',
                 badge: 'Fact. ${c.nFact}',
               );
           }
       }
    }
    final factItems = uniqueFactures.values.toList();

    groups.add(
      _TimelineGroup(
        title: 'Facturation',
        icon: Icons.receipt_long_rounded,
        color: _indigo,
        isCompleted: factItems.isNotEmpty,
        items: factItems,
      ),
    );

    // Find last achieved step
    int lastCompletedIndex = -1;
    for (int i = 0; i < groups.length; i++) {
      if (groups[i].isCompleted) {
        lastCompletedIndex = i;
      }
    }

    final displayGroups = lastCompletedIndex >= 0
        ? groups.sublist(0, lastCompletedIndex + 1)
        : <_TimelineGroup>[];

    if (displayGroups.isEmpty) {
      return Center(
        child: Text("Aucune étape d\'historique n\'a été atteinte."),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        _buildKpisRow(h),
        const SizedBox(height: 20),
        ...displayGroups.asMap().entries.map(
          (e) => _buildTimelineGroup(
            e.value,
            isFirst: e.key == 0,
            isLast: e.key == displayGroups.length - 1,
            delayToNext: _calculateDelay(e.key, displayGroups),
          ),
        ),
      ],
    );
  }

  String? _calculateDelay(int currentIndex, List<_TimelineGroup> displayGroups) {
    if (!displayGroups[currentIndex].isCompleted) return null;
    
    DateTime? currentDt;
    for (var item in displayGroups[currentIndex].items) {
       final dt = _parseEventDate(item.date, item.heure);
       if (dt != null) {
         if (currentDt == null || dt.isBefore(currentDt)) currentDt = dt;
       }
    }
    
    if (currentDt == null) return null;
    
    DateTime? nextDt;
    for (int j = currentIndex + 1; j < displayGroups.length; j++) {
       if (!displayGroups[j].isCompleted) continue;
       for (var item in displayGroups[j].items) {
          final dt = _parseEventDate(item.date, item.heure);
          if (dt != null) {
            if (nextDt == null || dt.isBefore(nextDt)) nextDt = dt;
          }
       }
       if (nextDt != null) break;
    }
    
    if (nextDt != null) {
       final diff = nextDt.difference(currentDt);
       if (!diff.isNegative) {
          if (diff.inDays > 0) {
             return '${diff.inDays} j ${diff.inHours % 24} h';
          } else if (diff.inHours > 0) {
             return '${diff.inHours} h ${diff.inMinutes % 60} min';
          } else {
             return '${diff.inMinutes} min';
          }
       }
    }
    return null;
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: Color(0xFF8A93A6)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1F36),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── KPIs row ───────────────────────────────────────────────────────────────
  Widget _buildKpisRow(HistoriqueCommande h) {
    bool isWide = MediaQuery.of(context).size.width > 900;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1A1A27) : const Color(0xFFF5F3FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withAlpha(20) : const Color(0xFFE0D4FC)),
      ),
      child: isWide
          ? Row(
              children: [
                _kpiCard('Demandé', '${widget.order.qte}', Icons.shopping_cart_rounded, _orange),
                const SizedBox(width: 8),
                _kpiCard('Coupées', '${h.totalQteCoupee}', Icons.content_cut_rounded, _teal),
                const SizedBox(width: 8),
                _kpiCard('Confection', '${h.totalQteConf}', Icons.factory_outlined, _orange),
                const SizedBox(width: 8),
                _kpiCard('Lavage', '${h.totalQteLavage}', Icons.local_laundry_service_rounded, _indigo),
                const SizedBox(width: 8),
                _kpiCard('Emballées', '${h.totalQteEmballee}', Icons.inventory_2_rounded, _purple),
                const SizedBox(width: 8),
                _kpiCard('Fini', '${h.totalQteEmballee}', Icons.check_circle_rounded, _green),
              ],
            )
          : Column(
              children: [
                Row(
                  children: [
                    _kpiCard('Demandé', '${widget.order.qte}', Icons.shopping_cart_rounded, _orange),
                    const SizedBox(width: 8),
                    _kpiCard('Coupées', '${h.totalQteCoupee}', Icons.content_cut_rounded, _teal),
                    const SizedBox(width: 8),
                    _kpiCard('Confection', '${h.totalQteConf}', Icons.factory_outlined, _orange),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _kpiCard('Lavage', '${h.totalQteLavage}', Icons.local_laundry_service_rounded, _indigo),
                    const SizedBox(width: 8),
                    _kpiCard('Emballées', '${h.totalQteEmballee}', Icons.inventory_2_rounded, _purple),
                    const SizedBox(width: 8),
                    _kpiCard('Fini', '${h.totalQteEmballee}', Icons.check_circle_rounded, _green),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _kpiCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2D2D44) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(7),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(fontSize: 9, color: Color(0xFF8A93A6)),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
      ),
    );
  }

  // ── Item timeline ──────────────────────────────────────────────────────────
  Widget _buildTimelineGroup(
    _TimelineGroup group, {
    bool isFirst = false,
    bool isLast = false,
    String? delayToNext,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Ligne + Bulle
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Container(
                  width: 2,
                  height: 20,
                  color: isFirst ? Colors.transparent : const Color(0xFFCDD5E0),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: group.isCompleted
                        ? group.color.withAlpha(25)
                        : Colors.grey.withAlpha(25),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: group.isCompleted ? group.color : Colors.grey,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    group.icon,
                    size: 15,
                    color: group.isCompleted ? group.color : Colors.grey,
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast
                        ? Colors.transparent
                        : const Color(0xFFCDD5E0),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Contenu
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(6),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            group.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: group.isCompleted
                                  ? const Color(0xFF1A1F36)
                                  : Colors.grey,
                            ),
                          ),
                        ),
                        if (group.isCompleted && group.items.length > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: group.color.withAlpha(20),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Total: ${_groupTotal(group)} pcs',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: group.color,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (!group.isCompleted) ...[
                      const SizedBox(height: 4),
                      Text(
                        "0 pcs (Étape non accomplie)",
                        style: TextStyle(
                          color: Colors.red[300],
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ] else ...[
                      ...group.items
                          .map(
                            (item) => Container(
                              margin: const EdgeInsets.only(top: 8),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF9FAFB),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${item.date}${item.heure.isNotEmpty ? "  " + item.heure : ""}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            color: Color(0xFF5A6376),
                                          ),
                                        ),
                                        if (item.subtitle.isNotEmpty)
                                          Text(
                                            item.subtitle,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF8A93A6),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (item.badge.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: group.color.withAlpha(20),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        item.badge,
                                        style: TextStyle(
                                          color: group.color,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      if (delayToNext != null)
                        Container(
                          margin: const EdgeInsets.only(top: 14),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: group.color.withAlpha(15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: group.color.withAlpha(30)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.timer_outlined, size: 16, color: group.color),
                              const SizedBox(width: 8),
                              Text(
                                'Délai : $delayToNext',
                                style: TextStyle(
                                  fontSize: 13, 
                                  color: group.color, 
                                  fontWeight: FontWeight.bold
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _groupTotal(_TimelineGroup group) {
    int total = 0;
    for (var item in group.items) {
      final match = RegExp(r'(\d+)').firstMatch(item.badge);
      if (match != null) total += int.parse(match.group(1)!);
    }
    return total;
  }
}

DateTime? _parseEventDate(String d, String h) {
  if (d.isEmpty || d.startsWith('0000')) return null;
  try {
    final parts = d.split('.');
    if (parts.length != 3) return null;
    int year = int.parse(parts[2]);
    int month = int.parse(parts[1]);
    int day = int.parse(parts[0]);
    int hour = 0, min = 0, sec = 0;
    if (h.isNotEmpty) {
      final tparts = h.split(':');
      if (tparts.isNotEmpty) hour = int.parse(tparts[0]);
      if (tparts.length > 1) min = int.parse(tparts[1]);
      if (tparts.length > 2) sec = int.parse(tparts[2]);
    }
    return DateTime(year, month, day, hour, min, sec);
  } catch (e) {
    return null;
  }
}

class _TimelineItem {
  final String date;
  final String heure;
  final String subtitle;
  final String badge;
  _TimelineItem({
    required this.date,
    required this.heure,
    required this.subtitle,
    this.badge = '',
  });
}

class _TimelineGroup {
  final String title;
  final IconData icon;
  final Color color;
  final bool isCompleted;
  final List<_TimelineItem> items;
  _TimelineGroup({
    required this.title,
    required this.icon,
    required this.color,
    required this.isCompleted,
    required this.items,
  });
}