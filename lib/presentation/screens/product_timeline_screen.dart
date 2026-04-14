import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities.dart';
import '../../domain/production_models.dart';
import '../providers/product_provider.dart';

class TimelineScreen extends ConsumerStatefulWidget {
  final String productId;
  const TimelineScreen({super.key, required this.productId});

  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  // Selection State
  bool _isSelectionMode = false;
  final List<TimelineEvent> _selectedEvents = [];

  void _toggleSelection(TimelineEvent event) {
    setState(() {
      if (_selectedEvents.contains(event)) {
        _selectedEvents.remove(event);
        if (_selectedEvents.isEmpty) _isSelectionMode = false;
      } else {
        _selectedEvents.add(event);
        _isSelectionMode = true;
      }
    });
  }

  void _showComparisonDialog() {
    if (_selectedEvents.length < 2) return;
    
    // Sort selected events by date to ensure logical progression
    _selectedEvents.sort((a, b) => a.date.compareTo(b.date));

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.all(16),
        child: Container(
          width: double.maxFinite,
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("Comparaison (${_selectedEvents.length} éléments)", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _selectedEvents.map((e) {
                     return Padding(
                       padding: const EdgeInsets.symmetric(horizontal: 12.0),
                       child: _buildCompareCol(e, _extractCost(e.costinfo), e.color),
                     );
                  }).toList(),
                ),
              ),
              const Divider(height: 30),
              _buildComparisonAnalysis(),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Fermer"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComparisonAnalysis() {
    if (_selectedEvents.isEmpty) return const SizedBox();
    
    final first = _selectedEvents.first;
    final last = _selectedEvents.last;
    final c1 = _extractCost(first.costinfo);
    final c2 = _extractCost(last.costinfo);
    
    String analysis = "";
    Color color = Colors.blue.shade50;
    
    if (c1 != null && c2 != null) {
      final diff = c2 - c1;
      final percent = (diff / c1 * 100).toStringAsFixed(1);
      final isIncrease = diff > 0;
      
      analysis = "💰 **Évolution des Coûts** : ${isIncrease ? '+' : ''}${diff.toStringAsFixed(2)} € ($percent%)\n\n"
          "🔍 **Pourquoi cette différence ?**\n"
          "Le coût a ${isIncrease ? 'augmenté' : 'diminué'} entre '${first.title}' et '${last.title}'.\n"
          "${isIncrease ? 'Causes : Ajout de valeur, transformation matière, ou non-qualité.' : 'Causes : Optimisation ou périmètre réduit.'}";
      color = isIncrease ? Colors.orange.shade50 : Colors.green.shade50;
    } else {
      analysis = "🔍 **Analyse Séquentielle**\n"
          "Vous comparez des événements de nature différente (${first.title} ➔ ${last.title}).\n"
          "Le flux semble cohérent avec le cycle de vie produit standart.";
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        analysis,
        style: const TextStyle(fontSize: 15, height: 1.4),
        textAlign: TextAlign.justify,
      ),
    );
  }
  
  double? _extractCost(String? info) {
    if (info == null) return null;
    final regex = RegExp(r'(\d+(\.\d+)?)');
    final match = regex.firstMatch(info);
    return match != null ? double.tryParse(match.group(0)!) : null;
  }
  
  Widget _buildCompareCol(TimelineEvent e, double? cost, Color color) {
    return Column(
      children: [
        Icon(e.icon, color: e.color, size: 32),
        const SizedBox(height: 8),
        Text(e.title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('${e.date.day}/${e.date.month}', style: const TextStyle(color: Colors.grey, fontSize: 14)),
        const SizedBox(height: 8),
        Text(
          cost != null ? "$cost €" : "N/A",
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: e.color),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailProvider(widget.productId));
    final ordersAsync = ref.watch(productionOrdersProvider(widget.productId));
    final inspectionsAsync = ref.watch(qualityInspectionsProvider(widget.productId));
    final salesAsync = ref.watch(productSalesProvider(widget.productId));
    final versionsAsync = ref.watch(productVersionsProvider(widget.productId));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Row(
          children: [
            Image.asset('assets/logo_etc.png', height: 30, fit: BoxFit.contain),
            const SizedBox(width: 8),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('S4TRACK', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF2351BE), letterSpacing: 1.5)),
                Text('Historique & Versions', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1A1F36))),
              ],
            ),
          ],
        ),
        leading: _isSelectionMode
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
                tooltip: 'Retour',
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/products');
                  }
                },
              ),
        actions: [
          if (_isSelectionMode)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _selectedEvents.clear();
                  _isSelectionMode = false;
                });
              },
            ),
        ],
      ),
      floatingActionButton: _isSelectionMode && _selectedEvents.length >= 2
          ? FloatingActionButton.extended(
              onPressed: _showComparisonDialog,
              label: Text("Comparer (${_selectedEvents.length})"),
              icon: const Icon(Icons.compare),
              backgroundColor: Colors.purple,
              foregroundColor: Colors.white,
            )
          : null,
      body: productAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur: $e')),
        data: (product) => Column(
          children: [
             if (!_isSelectionMode)
              Container(
                padding: const EdgeInsets.all(8),
                color: Colors.blue.shade50,
                child: const Row(
                  children: [
                     Icon(Icons.info_outline, size: 18, color: Colors.blue),
                     SizedBox(width: 8),
                     Expanded(child: Text("Appuyez longuement sur un élément pour comparer.", style: TextStyle(fontSize: 14, color: Colors.blue))),
                  ],
                ),
              ),
            Expanded(
              child: _buildTimelineContent(
                product,
                versionsAsync.value ?? [],
                ordersAsync.value ?? [],
                inspectionsAsync.value ?? [],
                salesAsync.value ?? [],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineContent(
    Product product,
    List<ProductVersion> versions,
    List<ProductionOrder> orders,
    List<QualityInspection> inspections,
    List<SalesOrder> sales,
  ) {
    final List<TimelineEvent> events = [];

    for (var v in versions) {
      events.add(TimelineEvent(
        date: v.date,
        title: 'Version ${v.versionId}',
        description: v.changeDescription,
        icon: Icons.history_edu,
        color: Colors.blue,
        costinfo: 'Coût Est.: 12.50€',
      ));
    }

    for (var o in orders) {
      events.add(TimelineEvent(
        date: o.startDate,
        title: 'Prod: ${o.id}',
        description: 'Qté: ${o.producedQuantity}',
        icon: Icons.precision_manufacturing,
        color: Colors.orange,
        costinfo: 'Coût Réel: 4.50€',
      ));
    }

    for (var q in inspections) {
      events.add(TimelineEvent(
        date: q.date,
        title: 'Qualité: ${q.id}',
        description: 'Résultat: ${q.result}',
        icon: Icons.verified,
        color: Colors.teal,
        costinfo: q.costImpact > 0 ? '+${q.costImpact}€' : null,
      ));
    }

    for (var s in sales) {
      events.add(TimelineEvent(
        date: s.deliveryDate,
        title: 'Expé: ${s.id}',
        description: 'Client: ${s.customerName}',
        icon: Icons.local_shipping,
        color: Colors.purple,
        costinfo: 'Marge: 15%',
      ));
    }

    events.sort((a, b) => a.date.compareTo(b.date));

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _buildTimelineHeader(product),
        const SizedBox(height: 32),
        ...events.asMap().entries.map((entry) {
          final index = entry.key;
          final event = entry.value;
          final isSelected = _selectedEvents.contains(event);
          
          return GestureDetector(
            onLongPress: () => _toggleSelection(event),
            onTap: _isSelectionMode ? () => _toggleSelection(event) : null,
            child: _buildTimelineItem(
              event.title,
              '${event.date.day}/${event.date.month}/${event.date.year}\n${event.description}',
              event.icon,
              event.color,
              isFirst: index == 0,
              isLast: index == events.length - 1,
              costInfo: event.costinfo,
              isSelected: isSelected,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTimelineHeader(Product product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(product.description,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        Text('Code: ${product.code}',
            style: TextStyle(color: Colors.grey.shade600)),
      ],
    );
  }

  Widget _buildTimelineItem(
    String title,
    String description,
    IconData icon,
    Color color, {
    bool isFirst = false,
    bool isLast = false,
    String? costInfo,
    bool isSelected = false,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 2,
                  height: 24,
                  color: isFirst ? Colors.transparent : Colors.grey.shade300,
                ),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.purple : color.withAlpha(20),
                    shape: BoxShape.circle,
                    border: Border.all(color: isSelected ? Colors.purple : color, width: 2),
                  ),
                  child: Icon(isSelected ? Icons.check : icon, size: 18, color: isSelected ? Colors.white : color),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? Colors.transparent : Colors.grey.shade300,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 0, 0, 32),
              child: Container(
                decoration: BoxDecoration(
                  color: isSelected ? Colors.purple.withAlpha(10) : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                        if (costInfo != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(costInfo, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(description, style: TextStyle(color: Colors.grey.shade600, fontSize: 15)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TimelineEvent {
  final DateTime date;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final String? costinfo;

  TimelineEvent({
    required this.date,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    this.costinfo,
  });
}
