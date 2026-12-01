import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? readDate(Object? v) =>
    v is Timestamp ? v.toDate() : (v is DateTime ? v : null);
Timestamp? writeDate(DateTime? d) => d == null ? null : Timestamp.fromDate(d);
List<String> readStrings(Object? v) =>
    (v as List?)?.map((e) => e.toString()).toList() ?? <String>[];
double readDouble(Object? v, [double d = 0]) => (v as num?)?.toDouble() ?? d;
int readInt(Object? v, [int d = 0]) => (v as num?)?.toInt() ?? d;
