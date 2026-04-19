// Copyright (c) 2026, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:js_interop';
import 'js/webidl_api.dart' as idl;
import 'js_type_supertypes.dart';
import 'translation_context.dart';
import 'type_mapper.dart' as type_mapper;

class DocGenerator {
  final TranslationContext _context;

  DocGenerator(this._context);

  List<String> generateUnionDocs(
    idl.IDLType idlType,
    String currentlyTranslatingUrl,
  ) {
    if (!idlType.union) return [];
    final types = (idlType.idlType as JSArray<idl.IDLType>).toDart;

    for (final t in types) {
      collectDocImports(t, currentlyTranslatingUrl);
    }

    final typeNames = types.map(type_mapper.getTypeNameRaw).toList();
    final collapsedNames = _collapseTypes(typeNames);

    final formattedNames = collapsedNames.map((name) {
      final decl = _context.getDeclaration(name);
      if (decl != null && _context.isTypeUsed(decl)) {
        return '[$name]';
      }
      // If it's a generic type (contains <), wrap in ticks to avoid HTML.
      if (name.contains('<')) {
        return '`$name`';
      }
      // Link if it's a mapped primitive or a valid JS interop type from
      // supertypes map.
      if (type_mapper.mapIdlPrimitiveToDart(name) != null ||
          jsTypeSupertypes.containsKey(name)) {
        return '[$name]';
      }
      return '`$name`';
    }).toList();

    // Sort: alphabetical, but ticked ones last!
    formattedNames.sort((a, b) {
      final aIsTicked = a.startsWith('`');
      final bIsTicked = b.startsWith('`');
      if (aIsTicked && !bIsTicked) return 1;
      if (!aIsTicked && bIsTicked) return -1;
      return a.compareTo(b);
    });

    if (formattedNames.length >= 4) {
      return [
        '/// Union of ${formattedNames.length} types',
        '///',
        for (final name in formattedNames) '/// - $name',
      ];
    }

    return ['/// Union of: ${formattedNames.join(', ')}'];
  }

  void collectDocImports(idl.IDLType idlType, String currentlyTranslatingUrl) {
    if (idlType.union || idlType.generic.isNotEmpty) {
      final types = (idlType.idlType as JSArray<idl.IDLType>).toDart;
      for (final t in types) {
        collectDocImports(t, currentlyTranslatingUrl);
      }
      return;
    }
    final name = (idlType.idlType as JSString).toDart;
    final library = _context.getLibraryForType(name);
    if (library != null && library.url != currentlyTranslatingUrl) {
      _context.addDocImport(library.url);
    }
  }

  List<String> _collapseTypes(List<String> types) {
    final superToSubtypes = <String, Set<String>>{};
    jsTypeSupertypes.forEach((subtype, supertype) {
      if (supertype != null) {
        superToSubtypes.putIfAbsent(supertype, () => {}).add(subtype);
      }
    });

    final currentTypes = types.toSet();
    var changed = true;
    while (changed) {
      changed = false;
      for (final entry in superToSubtypes.entries) {
        final supertype = entry.key;
        final subtypes = entry.value;

        if (subtypes.isNotEmpty && subtypes.every(currentTypes.contains)) {
          currentTypes.removeAll(subtypes);
          currentTypes.add(supertype);
          changed = true;
        }
      }
    }
    return currentTypes.toList();
  }
}
