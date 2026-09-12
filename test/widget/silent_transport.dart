/// A transport that answers nothing, for tests that draw images from an
/// override and must still not reach the network.
///
/// Not a convenience: a widget that quietly opens its own client would
/// pass every one of these tests against the real internet, and this is
/// what makes that failure visible instead.
library;

import 'dart:typed_data';

import 'package:dio/dio.dart';

class SilentAdapter implements HttpClientAdapter {
  final List<Uri> seen = <Uri>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    seen.add(options.uri);
    return ResponseBody.fromBytes(<int>[], 404);
  }

  @override
  void close({bool force = false}) {}
}
