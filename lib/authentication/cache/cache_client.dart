/// Almacén temporal en memoria para guardar información
/// del usuario autenticado.
class CacheClient {
  CacheClient() : _cache = <String, Object>{};

  final Map<String, Object> _cache;

  /// Guarda un valor utilizando una clave.
  void write<T extends Object>({required String key, required T value}) {
    _cache[key] = value;
  }

  /// Recupera un valor utilizando su clave.
  /// Devuelve null si no existe.
  T? read<T extends Object>({required String key}) {
    final value = _cache[key];

    if (value is T) return value;

    return null;
  }
}
