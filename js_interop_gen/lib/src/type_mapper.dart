// Copyright (c) 2026, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:js_interop';
import 'js/webidl_api.dart' as idl;
import 'type_aliases.dart';

String getTypeNameRaw(idl.IDLType idlType) {
  if (idlType.union) {
    final types = (idlType.idlType as JSArray<idl.IDLType>).toDart;
    return types.map(getTypeNameRaw).join(' | ');
  }
  if (idlType.generic.isNotEmpty) {
    final types = (idlType.idlType as JSArray<idl.IDLType>).toDart;
    final genericName =
        idlOrBuiltinToJsTypeAliases[idlType.generic] ?? idlType.generic;
    if (types.length == 1) {
      return '$genericName<${getTypeNameRaw(types[0])}>';
    }
    if (types.length > 1) {
      if (genericName == 'JSObject') {
        return genericName;
      }
      return '$genericName<${types.map(getTypeNameRaw).join(', ')}>';
    }
    return genericName;
  }
  final name = (idlType.idlType as JSString).toDart;

  final mapped = mapIdlPrimitiveToDart(name);
  if (mapped != null) {
    return mapped;
  }

  final alias = idlOrBuiltinToJsTypeAliases[name];
  if (alias == 'JSObject' && name != 'object') {
    return name;
  }

  return alias ?? name;
}

String? mapIdlPrimitiveToDart(String idlType) {
  return switch (idlType) {
    'DOMString' || 'USVString' || 'ByteString' => 'JSString',
    'boolean' => 'JSBoolean',
    'byte' ||
    'octet' ||
    'short' ||
    'long' ||
    'long long' ||
    'unsigned short' ||
    'unsigned long' ||
    'unsigned long long' ||
    'double' ||
    'float' ||
    'unrestricted double' ||
    'unrestricted float' => 'JSNumber',
    'object' => 'JSObject',
    'Function' => 'JSFunction',
    'WindowProxy' => 'Window',
    'Int8Array' => 'JSInt8Array',
    'Int16Array' => 'JSInt16Array',
    'Int32Array' => 'JSInt32Array',
    'Uint8Array' => 'JSUint8Array',
    'Uint16Array' => 'JSUint16Array',
    'Uint32Array' => 'JSUint32Array',
    'Uint8ClampedArray' => 'JSUint8ClampedArray',
    'Float32Array' => 'JSFloat32Array',
    'Float64Array' => 'JSFloat64Array',
    'ArrayBuffer' => 'JSArrayBuffer',
    'DataView' => 'JSDataView',
    _ => null,
  };
}
