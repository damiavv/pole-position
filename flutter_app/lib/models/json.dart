// Small helpers for reading JSON from the backend safely.
typedef Json = Map<String, dynamic>;

int? asInt(Object? v) => v == null ? null : (v as num).toInt();
double? asDouble(Object? v) => v == null ? null : (v as num).toDouble();
double asDouble0(Object? v) => v == null ? 0 : (v as num).toDouble();
List<Json> asList(Object? v) => (v as List? ?? const []).cast<Json>();
