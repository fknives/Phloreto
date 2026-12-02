import 'dart:io';

const _routerFile = 'lib/app/router.dart';
const _routesFile = 'lib/app/navigation_routes.dart';
const _outputFile = 'docs/navigation-graph.md';
const _previousNode = '(previous)';
const _previousLabel = '(previous route)';

/// Generates the navigation graph from the two source files:
///
/// - `lib/app/router.dart` — route nodes, `initialLocation` and shell branches.
/// - `lib/app/navigation_routes.dart` — `Graph:` doc lines on each action.
///
/// The action metadata lives next to the method that performs the navigation, so this tool only renders and validates it.
void main(List<String> args) {
  final check = args.contains('--check');
  const command = 'dart run tool/navigation_graph.dart';
  final graph = _buildGraph();
  final markdown = _render(graph);

  if (check) {
    final output = File(_outputFile);
    if (!output.existsSync()) {
      stderr.writeln('$_outputFile does not exist. Run: $command');
      exitCode = 1;
      return;
    }
    if (output.readAsStringSync() != markdown) {
      stderr.writeln('$_outputFile is stale. Run: $command');
      exitCode = 1;
      return;
    }
    if (graph.warnings.isNotEmpty) {
      for (final warning in graph.warnings) {
        stderr.writeln('warning: $warning');
      }
      exitCode = 1;
      return;
    }
    stdout.writeln('Navigation graph is up to date.');
    return;
  }

  File(_outputFile).writeAsStringSync(markdown);
  for (final warning in graph.warnings) {
    stderr.writeln('warning: $warning');
  }
  stdout.writeln('Wrote $_outputFile (${graph.nodes.length} routes, ${graph.edges.length} actions).');
  if (graph.warnings.isNotEmpty) exitCode = 1;
}

_Graph _buildGraph() {
  final graph = _Graph();
  final router = _addRoutes(graph);
  graph.shellRoutes.addAll(router.shellRoutes);
  _addActions(graph);
  _addShell(graph, router);
  _validate(graph);
  return graph;
}

_RouterInfo _addRoutes(_Graph graph) {
  final source = File(_routerFile).readAsStringSync();
  final matches = RegExp(r"GoRoute\(\s*path:\s*'([^']+)'").allMatches(source);
  for (final match in matches) {
    final path = match.group(1)!;
    final after = source.substring(match.end);
    final screen = RegExp(r'\b(\w+Page)\(').firstMatch(after)?.group(1) ?? '?';
    graph.addNode(path, screen);
  }

  final initialLocation = RegExp(r"initialLocation:\s*'([^']+)'").firstMatch(source)?.group(1);
  final shellRoutes = RegExp(
    r"StatefulShellBranch\(\s*routes:\s*\[GoRoute\(\s*path:\s*'([^']+)'",
  ).allMatches(source).map((match) => match.group(1)!).toList();
  return _RouterInfo(initialLocation: initialLocation, shellRoutes: shellRoutes);
}

void _addShell(_Graph graph, _RouterInfo router) {
  final initialLocation = router.initialLocation;
  if (initialLocation != null) {
    graph.addNode('(app start)', 'initial location');
    graph.addEdge('appStart', '(app start)', initialLocation, 'initial');
  }
  if (router.shellRoutes.isNotEmpty) {
    graph.addNode('(navigation rail)', 'AppShell rail');
    for (final route in router.shellRoutes) {
      graph.addEdge('navigationRail', '(navigation rail)', route, 'goBranch');
    }
  }
}

void _addActions(_Graph graph) {
  final source = File(_routesFile).readAsStringSync();
  final declarations = RegExp(
    r'^\s*static (?:void|Future<void>)\s+(\w+)\s*\(',
    multiLine: true,
  ).allMatches(source).toList();

  for (final declaration in declarations) {
    final name = declaration.group(1)!;
    if (name.startsWith('_')) continue;

    final docs = _docLinesBefore(source, declaration.start);
    final graphLines = docs.where((line) => line.startsWith('Graph:')).toList();
    if (graphLines.isEmpty) {
      graph.warnings.add('No Graph metadata for $name');
      continue;
    }

    var none = false;
    final edges = <_Edge>[];
    for (final line in graphLines) {
      final value = line.substring('Graph:'.length).trim();
      if (value == 'none') {
        none = true;
        continue;
      }
      final match = RegExp(r'^(\S+)\s*->\s*(\S+)\s*\((\w+)\)$').firstMatch(value);
      if (match == null) {
        graph.warnings.add('Bad Graph line in $name: $line');
        continue;
      }
      edges.add(_Edge(action: name, from: match.group(1)!, to: match.group(2)!, operation: match.group(3)!));
    }

    if (none && edges.isNotEmpty) {
      graph.warnings.add('$name mixes Graph: none with graph edges');
    }
    for (final edge in edges) {
      graph.addEdge(edge.action, edge.from, edge.to, edge.operation);
    }
  }
}

/// Returns the doc comment lines immediately above [index], without `///`.
List<String> _docLinesBefore(String source, int index) {
  final before = source.substring(0, index);
  final match = RegExp(r'((?:^[ \t]*///[^\n]*\n)+)$', multiLine: true).firstMatch(before);
  if (match == null) return const [];
  return [
    for (final line in match.group(1)!.split('\n'))
      if (line.trimLeft().startsWith('///')) line.trimLeft().substring(3).trimLeft(),
  ];
}

void _validate(_Graph graph) {
  for (final edge in graph.edges) {
    if (!graph.nodes.containsKey(edge.from)) {
      graph.warnings.add('${edge.action} has unknown source ${edge.from}');
      graph.addNode(edge.from, '?');
    }
    if (!graph.nodes.containsKey(edge.to)) {
      graph.warnings.add('${edge.action} has unknown target ${edge.to}');
      graph.addNode(edge.to, '?');
    }
  }
}

String _render(_Graph graph) {
  final ids = <String, String>{};
  var index = 0;
  for (final path in graph.nodes.keys) {
    ids[path] = 'n${index++}';
  }

  const command = 'dart run tool/navigation_graph.dart';
  final visualEdges = _collapseReciprocal(graph.edges.where(_isVisualEdge).toList());
  final visualNodes = <String>{};
  for (final edge in visualEdges) {
    visualNodes
      ..add(edge.from)
      ..add(edge.to);
  }

  final buffer = StringBuffer()
    ..writeln('<!-- Generated by `$command`. Do not edit. -->')
    ..writeln()
    ..writeln('# Navigation graph')
    ..writeln()
    ..writeln('Routes come from `lib/app/router.dart`; actions come from `lib/app/navigation_routes.dart`.')
    ..writeln()
    ..writeln('```mermaid')
    ..writeln('flowchart TB');

  final shellRoutes = graph.shellRoutes.where(visualNodes.contains).toList();
  if (shellRoutes.isNotEmpty) {
    buffer
      ..writeln('  subgraph shell["Main sections"]')
      ..writeln('    direction LR');
    for (final path in shellRoutes) {
      buffer.writeln('    ${ids[path]}["${_escape(_nodeLabel(path))}"]');
    }
    buffer.writeln('  end');
  }

  for (final entry in graph.nodes.entries) {
    if (graph.shellRoutes.contains(entry.key) || !visualNodes.contains(entry.key)) continue;
    buffer.writeln('  ${ids[entry.key]}["${_escape(_nodeLabel(entry.key))}"]');
  }
  for (final edge in visualEdges) {
    final arrow = edge.bidirectional ? '<-->' : '-->';
    buffer.writeln('  ${ids[edge.from]} $arrow|${_escape(edge.label)}| ${ids[edge.to]}');
  }

  buffer
    ..writeln('```')
    ..writeln()
    ..writeln('## Routes')
    ..writeln()
    ..writeln('| Route | Screen |')
    ..writeln('| --- | --- |');
  for (final entry in graph.nodes.entries) {
    buffer.writeln('| `${_escape(_nodeLabel(entry.key))}` | ${entry.value} |');
  }

  buffer
    ..writeln()
    ..writeln('## Actions')
    ..writeln()
    ..writeln('| Action | From | To | Operation |')
    ..writeln('| --- | --- | --- | --- |');
  for (final edge in graph.edges) {
    buffer.writeln(
      '| `${edge.action}` | `${_escape(_nodeLabel(edge.from))}` | `${_escape(_nodeLabel(edge.to))}` | ${edge.operation} |',
    );
  }

  buffer
    ..writeln()
    ..writeln('> The diagram shows forward navigation (`push`, `pushReplacement`, `go`).')
    ..writeln('> Reciprocal actions are drawn as one bidirectional edge and remain listed in Actions.')
    ..writeln('> Back, pop and replace transitions are listed in Actions only.')
    ..writeln('> Actions marked `Graph: none` are not drawn.')
    ..writeln(
      '> `navigationRail` edges are inferred from `StatefulShellBranch`; `appStart` comes from `GoRouter.initialLocation`.',
    );

  return buffer.toString();
}

bool _isVisualEdge(_Edge edge) {
  if (edge.operation == 'pop' || edge.operation == 'replace') return false;
  return !edge.action.startsWith('back');
}

List<_VisualEdge> _collapseReciprocal(List<_Edge> edges) {
  final used = <int>{};
  final result = <_VisualEdge>[];
  for (var i = 0; i < edges.length; i++) {
    if (used.contains(i)) continue;
    final edge = edges[i];
    int? reciprocal;
    for (var j = i + 1; j < edges.length; j++) {
      if (used.contains(j)) continue;
      final other = edges[j];
      if (other.from == edge.to && other.to == edge.from) {
        reciprocal = j;
        break;
      }
    }
    if (reciprocal != null) {
      used.add(reciprocal);
      result.add(_VisualEdge(from: edge.from, to: edge.to, labels: [edge, edges[reciprocal]], bidirectional: true));
    } else {
      result.add(_VisualEdge(from: edge.from, to: edge.to, labels: [edge], bidirectional: false));
    }
    used.add(i);
  }
  return result;
}

String _nodeLabel(String path) => path == _previousNode ? _previousLabel : path;

String _escape(String value) => value.replaceAll('|', r'\|').replaceAll('"', r'\"');

class _RouterInfo {
  const _RouterInfo({required this.initialLocation, required this.shellRoutes});

  final String? initialLocation;
  final List<String> shellRoutes;
}

class _Graph {
  final Map<String, String> nodes = {};
  final List<_Edge> edges = [];
  final List<String> warnings = [];
  final List<String> shellRoutes = [];

  void addNode(String path, String screen) {
    final current = nodes[path];
    if (current == null || current == '?') nodes[path] = screen;
  }

  void addEdge(String action, String from, String to, String operation) {
    addNode(from, '?');
    addNode(to, to == _previousNode ? 'previous route' : '?');
    edges.add(_Edge(action: action, from: from, to: to, operation: operation));
  }
}

class _Edge {
  const _Edge({required this.action, required this.from, required this.to, required this.operation});

  final String action;
  final String from;
  final String to;
  final String operation;
}

class _VisualEdge {
  const _VisualEdge({required this.from, required this.to, required this.labels, required this.bidirectional});

  final String from;
  final String to;
  final List<_Edge> labels;
  final bool bidirectional;

  String get label => labels.map((edge) => '${edge.action} · ${edge.operation}').join('<br/>');
}
