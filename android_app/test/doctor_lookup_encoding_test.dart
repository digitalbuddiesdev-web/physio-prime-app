import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/features/doctors/data/doctors_repository.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final List<String> paths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    paths.add(options.path);
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
      error: 'stop here',
    );
  }

  @override
  void close({bool force = false}) {}
}

DoctorsRepository _repositoryWith(_RecordingAdapter adapter) {
  final apiClient = ApiClient();
  apiClient.dio.httpClientAdapter = adapter;
  return DoctorsRepository(apiClient);
}

void main() {
  test('doctor detail path encodes the slug', () async {
    final adapter = _RecordingAdapter();
    await expectLater(
      _repositoryWith(adapter).getDoctorDetail('dr smith?x=1'),
      throwsA(isA<DioException>()),
    );

    expect(adapter.paths, <String>['/doctors/dr%20smith%3Fx%3D1']);
  });

  test('doctor reviews path encodes the slug', () async {
    final adapter = _RecordingAdapter();
    await expectLater(
      _repositoryWith(adapter).getDoctorReviews('dr smith?x=1'),
      throwsA(isA<DioException>()),
    );

    expect(adapter.paths, <String>['/doctors/dr%20smith%3Fx%3D1/reviews']);
  });
}
