import 'package:flutter/material.dart';

void main() => runApp(const IrrigaSmartApp());

class IrrigaSmartApp extends StatelessWidget {
  const IrrigaSmartApp({super.key});

  @override
  Widget build(BuildContext context) {
    const forest = Color(0xFF153D2B);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'IrrigaSmart',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: forest, brightness: Brightness.light),
        scaffoldBackgroundColor: const Color(0xFFF3F6F1),
        appBarTheme: const AppBarTheme(backgroundColor: forest, foregroundColor: Colors.white),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFDCE5DC)),
          ),
        ),
      ),
      home: const DashboardPage(),
    );
  }
}

enum Recommendation { ligar, manter, desligar }

extension RecommendationLabel on Recommendation {
  String get label => switch (this) {
    Recommendation.ligar => 'LIGAR',
    Recommendation.manter => 'MANTER',
    Recommendation.desligar => 'DESLIGAR',
  };
  Color get color => switch (this) {
    Recommendation.ligar => const Color(0xFF176333),
    Recommendation.manter => const Color(0xFF285B80),
    Recommendation.desligar => const Color(0xFFA32F29),
  };
  Color get background => switch (this) {
    Recommendation.ligar => const Color(0xFFE2F4E7),
    Recommendation.manter => const Color(0xFFE8EFF5),
    Recommendation.desligar => const Color(0xFFFCE8E6),
  };
}

class Pivot {
  Pivot({
    required this.id,
    required this.name,
    required this.crop,
    required this.area,
    required this.recommendation,
    required this.reason,
    required this.rain,
    required this.humidity,
    required this.temperature,
    this.active = true,
  });

  final String id;
  String name;
  String crop;
  double area;
  Recommendation recommendation;
  String reason;
  double rain;
  double humidity;
  double temperature;
  bool active;
}

class DecisionRecord {
  DecisionRecord({
    required this.pivotName,
    required this.recommendation,
    required this.followed,
    required this.time,
    this.executedAction,
    this.justification,
    this.pendingSync = false,
  });

  final String pivotName;
  final Recommendation recommendation;
  final bool followed;
  final DateTime time;
  final String? executedAction;
  final String? justification;
  final bool pendingSync;
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int selectedIndex = 0;
  bool offline = false;
  String farmName = 'Fazenda Boa Vista';
  String userRole = 'Operador';

  final List<Pivot> pivots = [
    Pivot(
      id: 'p1', name: 'Pivô 01', crop: 'Milho', area: 85,
      recommendation: Recommendation.ligar,
      reason: 'O solo está seco e não há previsão de chuva significativa.',
      rain: 2, humidity: 31, temperature: 29,
    ),
    Pivot(
      id: 'p2', name: 'Pivô 02', crop: 'Soja', area: 62,
      recommendation: Recommendation.manter,
      reason: 'A umidade do solo está adequada para a fase atual da cultura.',
      rain: 8, humidity: 68, temperature: 26,
    ),
    Pivot(
      id: 'p3', name: 'Pivô 03', crop: 'Milho', area: 94,
      recommendation: Recommendation.desligar,
      reason: 'A chuva recente já forneceu água suficiente ao solo.',
      rain: 24, humidity: 82, temperature: 25,
    ),
  ];

  final Map<String, DecisionRecord> decisions = {};
  final List<DecisionRecord> history = [];

  void registerDecision(Pivot pivot, {required bool followed, String? action, String? reason}) {
    setState(() {
      final record = DecisionRecord(
        pivotName: pivot.name,
        recommendation: pivot.recommendation,
        followed: followed,
        time: DateTime.now(),
        executedAction: action,
        justification: reason,
        pendingSync: offline,
      );
      decisions[pivot.id] = record;
      history.insert(0, record);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(offline ? 'Decisão salva. Aguardando sincronização.' : 'Decisão registrada.')),
    );
  }

  void undoDecision(Pivot pivot) {
    setState(() => decisions.remove(pivot.id));
  }

  Future<void> showDifferentDecision(Pivot pivot) async {
    String? action;
    String? reason;
    final note = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Registrar decisão diferente'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'O que foi feito?'),
                items: ['LIGAR', 'DESLIGAR', 'MANTER']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (v) => setDialogState(() => action = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Motivo'),
                items: ['Falta de energia', 'Manutenção', 'Decisão do gerente',
                  'Condição observada no campo', 'Outro']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (v) => setDialogState(() => reason = v),
              ),
              const SizedBox(height: 12),
              TextField(controller: note, decoration: const InputDecoration(labelText: 'Observação (opcional)')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            FilledButton(
              onPressed: action == null || reason == null ? null : () {
                Navigator.pop(context);
                registerDecision(pivot, followed: false, action: action,
                  reason: '$reason${note.text.isEmpty ? '' : ' — ${note.text}'}');
              },
              child: const Text('Salvar decisão'),
            ),
          ],
        ),
      ),
    );
    note.dispose();
  }

  Future<void> showPivotForm({Pivot? pivot}) async {
    final name = TextEditingController(text: pivot?.name ?? '');
    final area = TextEditingController(text: pivot?.area.toString() ?? '');
    String crop = pivot?.crop ?? 'Milho';
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(pivot == null ? 'Adicionar pivô' : 'Editar pivô'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'Nome do pivô')),
                TextField(controller: area, keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Área (hectares)')),
                DropdownButtonFormField<String>(
                  value: crop,
                  decoration: const InputDecoration(labelText: 'Cultura'),
                  items: ['Milho', 'Soja', 'Feijão', 'Algodão', 'Café', 'Outra']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setDialogState(() => crop = v ?? crop),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final parsedArea = double.tryParse(area.text.replaceAll(',', '.'));
                if (name.text.trim().isEmpty || parsedArea == null || parsedArea <= 0) return;
                setState(() {
                  if (pivot == null) {
                    pivots.add(Pivot(
                      id: DateTime.now().microsecondsSinceEpoch.toString(),
                      name: name.text.trim(), crop: crop, area: parsedArea,
                      recommendation: Recommendation.manter,
                      reason: 'Aguardando dados para gerar recomendação.',
                      rain: 0, humidity: 0, temperature: 0,
                    ));
                  } else {
                    pivot.name = name.text.trim();
                    pivot.crop = crop;
                    pivot.area = parsedArea;
                  }
                });
                Navigator.pop(context);
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    area.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    final pages = [
      _todayPage(),
      _historyPage(),
      _pivotsPage(),
      _profilePage(),
    ];
    final destinations = const [
      NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Hoje'),
      NavigationDestination(icon: Icon(Icons.history), label: 'Histórico'),
      NavigationDestination(icon: Icon(Icons.water_drop_outlined), selectedIcon: Icon(Icons.water_drop), label: 'Pivôs'),
      NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 18,
        title: Row(children: [
          const Icon(Icons.eco, color: Color(0xFFB7E4C7), size: 30),
          const SizedBox(width: 10),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('IrrigaSmart', style: TextStyle(fontWeight: FontWeight.bold)),
            Text('GESTÃO INTELIGENTE DE IRRIGAÇÃO', style: TextStyle(fontSize: 9, letterSpacing: 1.1)),
          ]),
          const Spacer(),
          if (wide) Text(farmName, style: const TextStyle(fontSize: 14)),
        ]),
      ),
      body: Row(children: [
        if (wide)
          NavigationRail(
            selectedIndex: selectedIndex,
            onDestinationSelected: (i) => setState(() => selectedIndex = i),
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), label: Text('Hoje')),
              NavigationRailDestination(icon: Icon(Icons.history), label: Text('Histórico')),
              NavigationRailDestination(icon: Icon(Icons.water_drop_outlined), label: Text('Pivôs')),
              NavigationRailDestination(icon: Icon(Icons.person_outline), label: Text('Perfil')),
            ],
          ),
        Expanded(
          child: Column(children: [
            Material(
              color: offline ? const Color(0xFFFFF2D9) : const Color(0xFFE0F2E5),
              child: InkWell(
                onTap: () => setState(() {
                  offline = !offline;
                  if (!offline) {
                    // Protótipo: marca as decisões pendentes como sincronizadas localmente.
                  }
                }),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  child: Row(children: [
                    Icon(offline ? Icons.cloud_off : Icons.cloud_done,
                      color: offline ? const Color(0xFF94600F) : const Color(0xFF176333)),
                    const SizedBox(width: 9),
                    Expanded(child: Text(
                      offline ? 'Sem conexão — decisões aguardando sincronização' : 'Conexão ativa',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    )),
                    Text(offline ? 'Voltar' : 'Simular offline',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  ]),
                ),
              ),
            ),
            Expanded(child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: pages[selectedIndex],
              ),
            )),
          ]),
        ),
      ]),
      bottomNavigationBar: wide ? null : NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (i) => setState(() => selectedIndex = i),
        destinations: destinations,
      ),
    );
  }

  Widget _pagePadding(Widget child) => SingleChildScrollView(
    padding: const EdgeInsets.all(20), child: child,
  );

  Widget _todayPage() {
    final active = pivots.where((p) => p.active).toList();
    final pending = active.where((p) => !decisions.containsKey(p.id)).length;
    return _pagePadding(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('O que fazer hoje?', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
        color: const Color(0xFF153D2B), fontWeight: FontWeight.bold)),
      const Text('Confira as recomendações dos seus pivôs.'),
      const SizedBox(height: 18),
      Wrap(spacing: 12, runSpacing: 12, children: [
        _stat('Pivôs ativos', '${active.length}'),
        _stat('Pendentes', '$pending'),
        _stat('Concluídos', '${active.length - pending}'),
      ]),
      const SizedBox(height: 22),
      Text('Recomendações do dia', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth > 850 ? 3 : constraints.maxWidth > 560 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns, crossAxisSpacing: 14, mainAxisSpacing: 14,
            mainAxisExtent: 330,
          ),
          itemCount: active.length,
          itemBuilder: (context, index) => _pivotCard(active[index]),
        );
      }),
      const SizedBox(height: 18),
      const Card(child: Padding(
        padding: EdgeInsets.all(14),
        child: Text('Importante: as recomendações e leituras são fictícias neste protótipo. Não utilize estes dados para operar a irrigação real.'),
      )),
    ]));
  }

  Widget _stat(String label, String value) => SizedBox(
    width: 150,
    child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Colors.black54, fontSize: 13)),
        Text(value, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.bold, color: Color(0xFF153D2B))),
      ],
    ))),
  );

  Widget _pivotCard(Pivot p) {
    final decision = decisions[p.id];
    return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(p.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
          if (decision != null) const Chip(label: Text('Feito'))
          else Chip(label: Text(p.recommendation == Recommendation.ligar ? 'Alta' : 'Normal')),
        ]),
        Text('${p.crop} · ${p.area.toStringAsFixed(0)} ha', style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 14),
        Container(
          width: double.infinity, padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: p.recommendation.background, borderRadius: BorderRadius.circular(13)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.recommendation.label, style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: p.recommendation.color)),
            const SizedBox(height: 5),
            Text(p.reason, maxLines: 3, overflow: TextOverflow.ellipsis),
          ]),
        ),
        TextButton.icon(
          onPressed: () => showDialog<void>(context: context, builder: (context) => AlertDialog(
            title: Text('${p.name} — Por quê?'),
            content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.reason), const SizedBox(height: 12),
              Text('Chuva: ${p.rain} mm'), Text('Umidade do solo: ${p.humidity}%'),
              Text('Temperatura: ${p.temperature} °C'),
              const SizedBox(height: 8),
              const Text('Dados ilustrativos, sem sensores ou integração meteorológica.',
                style: TextStyle(fontSize: 12, color: Colors.black54)),
            ]),
            actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fechar'))],
          )),
          icon: const Icon(Icons.info_outline, size: 18), label: const Text('Ver por quê?'),
        ),
        const Spacer(),
        if (decision == null) ...[
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: () => registerDecision(p, followed: true),
            icon: const Icon(Icons.check), label: const Text('Fiz como recomendado'),
          )),
          SizedBox(width: double.infinity, child: OutlinedButton(
            onPressed: () => showDifferentDecision(p), child: const Text('Fiz diferente'),
          )),
        ] else ...[
          Text(decision.followed ? '✓ Feito como recomendado' : '✓ Decisão diferente registrada',
            style: const TextStyle(color: Color(0xFF176333), fontWeight: FontWeight.w600)),
          TextButton(onPressed: () => undoDecision(p), child: const Text('Desfazer decisão')),
        ],
      ],
    )));
  }

  Widget _historyPage() => _pagePadding(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Histórico', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
    const Text('Acompanhe as decisões registradas.'),
    const SizedBox(height: 16),
    if (history.isEmpty) const Card(child: Padding(
      padding: EdgeInsets.all(24), child: Center(child: Text('Nenhuma decisão registrada ainda.')),
    )),
    ...history.map((h) => Card(child: ListTile(
      leading: Icon(h.followed ? Icons.check_circle : Icons.edit_note, color: const Color(0xFF23613D)),
      title: Text('${h.pivotName} · ${h.recommendation.label}'),
      subtitle: Text('${h.followed ? 'Seguiu recomendação' : 'Divergiu: ${h.executedAction ?? ''}'}\n${h.time.toLocal()}${h.justification == null ? '' : '\n${h.justification}'}'),
      isThreeLine: true,
      trailing: h.pendingSync ? const Icon(Icons.cloud_upload_outlined) : null,
    ))),
  ]));

  Widget _pivotsPage() => _pagePadding(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Meus pivôs', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
    const Text('Cadastro demonstrativo da propriedade.'),
    const SizedBox(height: 12),
    Align(alignment: Alignment.centerLeft, child: FilledButton.icon(
      onPressed: () => showPivotForm(), icon: const Icon(Icons.add), label: const Text('Adicionar pivô'),
    )),
    const SizedBox(height: 12),
    ...pivots.map((p) => Card(child: ListTile(
      leading: const Icon(Icons.water_drop_outlined, color: Color(0xFF23613D)),
      title: Text(p.name),
      subtitle: Text('${p.crop} · ${p.area} ha · ${p.active ? 'Ativo' : 'Inativo'}'),
      trailing: PopupMenuButton<String>(
        onSelected: (v) {
          if (v == 'edit') showPivotForm(pivot: p);
          if (v == 'toggle') setState(() => p.active = !p.active);
        },
        itemBuilder: (context) => [
          const PopupMenuItem(value: 'edit', child: Text('Editar')),
          PopupMenuItem(value: 'toggle', child: Text(p.active ? 'Desativar' : 'Ativar')),
        ],
      ),
    ))),
    const SizedBox(height: 10),
    const Text('No produto final, o cadastro será restrito ao perfil Técnico/Gerente.',
      style: TextStyle(color: Colors.black54, fontSize: 12)),
  ]));

  Widget _profilePage() => _pagePadding(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text('Perfil', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        const CircleAvatar(radius: 26, child: Icon(Icons.person)),
        const SizedBox(height: 12),
        const Text('Usuário de demonstração', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        const Text('operador@irrigasmart.com', style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 16),
        TextFormField(initialValue: farmName, decoration: const InputDecoration(labelText: 'Propriedade'),
          onChanged: (v) => farmName = v),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: userRole,
          decoration: const InputDecoration(labelText: 'Perfil de acesso (simulado)'),
          items: ['Operador', 'Técnico/Gerente'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: (v) => setState(() => userRole = v ?? userRole),
        ),
      ],
    ))),
    const Card(child: ListTile(title: Text('IrrigaSmart MVP'), subtitle: Text('Protótipo 1.0 · Dados locais de demonstração'))),
  ]));
}
