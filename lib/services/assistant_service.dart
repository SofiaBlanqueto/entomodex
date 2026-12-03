import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/knowledge_base.dart';
import '../models/sighting.dart';

/// Cambia a `true` cuando hayas desplegado la Edge Function `ask-entomologist`
/// (nivel 2). Si falla o no responde, se usa automáticamente el nivel 1.
const bool kUseLlmAssistant = true;

final assistantServiceProvider = Provider<AssistantService>(
  (ref) => AssistantService(Supabase.instance.client),
);

class AssistantService {
  final SupabaseClient _client;
  AssistantService(this._client);

  // ───────────── Punto de entrada ─────────────

  /// Nivel 2 (LLM) si está activado; si falla, nivel 1 (reglas). Nunca lanza.
  Future<String> ask(
    String question, {
    Sighting? context,
    List<Sighting> catalog = const [],
  }) async {
    if (kUseLlmAssistant) {
      try {
        final res = await _client.functions
            .invoke(
              'ask-entomologist',
              body: {
                'question': question,
                'context': context == null
                    ? null
                    : {
                        'common_name': context.commonName,
                        'scientific_name': context.scientificName,
                        'order_type': context.orderType,
                        'habitat': context.habitat,
                        'notes': context.notes,
                      },
              },
            )
            .timeout(const Duration(seconds: 12));

        final data = res.data;
        final reply = data is Map ? data['answer'] as String? : null;
        if (reply != null && reply.trim().isNotEmpty) return reply.trim();
      } catch (e) {
        debugPrint('LLM no disponible, uso reglas: $e');
      }
    }
    return answer(question, context: context, catalog: catalog);
  }

  // ───────────── Nivel 1: reglas ─────────────

  static const _topicKeywords = <String, List<String>>{
    'alimentacion': [
      'aliment',
      'come',
      'comen',
      'comer',
      'comida',
      'dieta',
      'nutre',
      'nutren',
      'bebe',
      'beben',
    ],
    'peligro': [
      'peligr',
      'pica',
      'pican',
      'picar',
      'picad',
      'muerde',
      'muerden',
      'morder',
      'mordid',
      'veneno',
      'venenos',
      'toxic',
      'dano',
      'danos',
      'ataca',
      'alergia',
      'riesgo',
      'agresiv',
    ],
    'habitat': [
      'habitat',
      'donde',
      'vive',
      'viven',
      'vivir',
      'encuentra',
      'encuentran',
      'hogar',
      'nido',
      'nidos',
      'refugio',
      'zona',
    ],
    'ciclo': [
      'ciclo',
      'metamorfosis',
      'reproduc',
      'huevo',
      'larva',
      'oruga',
      'crece',
      'nace',
      'nacen',
      'pupa',
      'crisalida',
    ],
    'importancia': [
      'import',
      'ecolog',
      'polin',
      'beneficio',
      'util',
      'sirve',
      'sirven',
      'papel',
    ],
    'curiosidad': ['curiosidad', 'dato', 'interesante', 'sabias'],
  };

  static const _descriptionKeywords = [
    'que es',
    'quien es',
    'descripcion',
    'describe',
    'como es',
    'cuentame',
    'habla',
  ];

  /// Responde con la base de conocimiento por orden y, si hay un
  /// espécimen de contexto, con los datos de su registro.
  String answer(
    String question, {
    Sighting? context,
    List<Sighting> catalog = const [],
  }) {
    final text = _normalize(question);
    if (text.isEmpty) return _helpText(context);

    final tokens = text.split(' ');
    final topics = _detectTopics(text, tokens);

    // Saludos, agradecimientos y ayuda (solo si no preguntan nada concreto).
    if (topics.isEmpty) {
      if (_has(text, tokens, ['hola', 'buenas', 'buenos', 'hey', 'saludos'])) {
        return '¡Hola! Soy tu asistente entomológico. ${_helpText(context)}';
      }
      if (_has(text, tokens, ['gracias'])) {
        return '¡De nada! Si quieres saber algo más sobre los insectos, pregúntame.';
      }
      if (_has(text, tokens, ['ayuda', 'puedes', 'opciones'])) {
        return _helpText(context);
      }
    }

    // Datos propios del registro (solo con contexto).
    if (context != null) {
      if (_has(text, tokens, ['cientifico', 'llama', 'nombre'])) {
        final sci = context.scientificName.isEmpty
            ? 'no tiene nombre científico registrado'
            : 'su nombre científico es ${context.scientificName}';
        return 'Se llama ${context.commonName} y $sci. Pertenece al orden ${context.orderType}.';
      }
      if (_has(text, tokens, ['cuando', 'fecha', 'registre', 'avistamiento'])) {
        final date = DateFormat(
          "d 'de' MMMM 'de' y",
          'es',
        ).format(context.createdAt);
        return 'Este avistamiento se registró el $date.';
      }
    }

    // ¿De qué insecto hablamos?
    final subject = context ?? _findInCatalog(text, tokens, catalog);
    final order = subject?.orderType ?? _orderFromAliases(tokens);

    if (order == null || !kKnowledgeBase.containsKey(order)) {
      return topics.isEmpty
          ? _fallback()
          : 'Dime de qué insecto o grupo quieres saber. Por ejemplo: mariposas, escarabajos, abejas, moscas o chinches. También puedes abrirme desde la ficha de un avistamiento.';
    }

    final info = kKnowledgeBase[order]!;
    final selected = topics.isEmpty ? ['descripcion'] : topics;

    final header = subject != null
        ? 'Sobre ${subject.commonName} (orden ${subject.orderType}), en general:'
        : 'Sobre ${kOrderLabels[order]}:';

    final parts = <String>[];
    for (final topic in selected) {
      var body = info[topic] ?? '';
      if (subject != null) {
        if (topic == 'habitat' && subject.habitat.isNotEmpty) {
          body = 'Según tu registro, vive en: ${subject.habitat}\n$body';
        }
        if (topic == 'peligro') {
          body = 'Peligrosidad registrada: ${subject.danger.label}.\n$body';
        }
      }
      if (body.isNotEmpty) parts.add(body);
    }

    final buffer = StringBuffer(header)
      ..write('\n\n')
      ..write(parts.join('\n\n'));

    if (subject != null && subject.notes.isNotEmpty) {
      buffer.write('\n\nNotas del registro: ${subject.notes}');
    }
    return buffer.toString();
  }

  // ───────────── Utilidades ─────────────

  List<String> _detectTopics(String text, List<String> tokens) {
    final found = <String>[];
    _topicKeywords.forEach((topic, keys) {
      if (_has(text, tokens, keys)) found.add(topic);
    });
    if (found.isEmpty && _has(text, tokens, _descriptionKeywords)) {
      found.add('descripcion');
    }
    // Máximo dos temas por respuesta para que no sea muy larga.
    return found.take(2).toList();
  }

  /// Busca coincidencia por palabras completas o por prefijo (≥ 5 letras)
  /// para tolerar plurales, y por frases cuando la clave tiene espacios.
  bool _has(String text, List<String> tokens, List<String> keys) {
    for (final k in keys) {
      if (k.contains(' ')) {
        if (text.contains(k)) return true;
      } else if (tokens.any(
        (t) => t == k || (k.length >= 5 && t.startsWith(k)),
      )) {
        return true;
      }
    }
    return false;
  }

  String? _orderFromAliases(List<String> tokens) {
    for (final entry in kOrderAliases.entries) {
      for (final alias in entry.value) {
        if (tokens.any(
          (t) => t == alias || (alias.length >= 5 && t.startsWith(alias)),
        )) {
          return entry.key;
        }
      }
    }
    return null;
  }

  static const _ignoredNameWords = {'flores', 'comun'};

  /// Busca un avistamiento del catálogo mencionado en la pregunta.
  Sighting? _findInCatalog(
    String text,
    List<String> tokens,
    List<Sighting> catalog,
  ) {
    // 1) Nombre común o científico completo.
    for (final s in catalog) {
      final common = _normalize(s.commonName);
      final scientific = _normalize(s.scientificName);
      if (common.isNotEmpty && text.contains(common)) return s;
      if (scientific.isNotEmpty && text.contains(scientific)) return s;
    }
    // 2) Una palabra distintiva del nombre (≥ 6 letras), solo si es única.
    final candidates = <Sighting>[];
    for (final s in catalog) {
      final words = _normalize(s.commonName)
          .split(' ')
          .where((w) => w.length >= 6 && !_ignoredNameWords.contains(w));
      if (words.any((w) => tokens.contains(w))) candidates.add(s);
    }
    return candidates.length == 1 ? candidates.first : null;
  }

  String _helpText(Sighting? context) {
    if (context != null) {
      return 'Pregúntame sobre ${context.commonName}: qué come, si es peligroso, dónde vive, cómo se reproduce o por qué es importante.';
    }
    return 'Puedes preguntarme qué come un insecto, si es peligroso, dónde vive, cómo se reproduce o por qué es importante. Menciona un grupo (mariposas, escarabajos, abejas, moscas, chinches) o abre una ficha de tus avistamientos.';
  }

  String _fallback() =>
      'No estoy seguro de cómo responder eso. ${_helpText(null)}';

  /// Minúsculas, sin acentos ni signos.
  String _normalize(String input) {
    const from = 'áàäâéèëêíìïîóòöôúùüûñ';
    const to = 'aaaaeeeeiiiioooouuuun';
    var out = input.toLowerCase();
    for (var i = 0; i < from.length; i++) {
      out = out.replaceAll(from[i], to[i]);
    }
    out = out.replaceAll(RegExp(r'[^a-z0-9 ]'), ' ');
    return out.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
