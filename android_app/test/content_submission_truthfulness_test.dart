import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/features/content/data/content_repository.dart';

class _QueuedResponse {
  const _QueuedResponse(this.statusCode, this.data, {this.networkError = false});

  final int statusCode;
  final Object? data;
  final bool networkError;
}

class _QueueAdapter implements HttpClientAdapter {
  final List<_QueuedResponse> _queue = <_QueuedResponse>[];

  void enqueue(int statusCode, Object? data) =>
      _queue.add(_QueuedResponse(statusCode, data));

  void enqueueNetworkError() =>
      _queue.add(const _QueuedResponse(0, null, networkError: true));

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final queued = _queue.removeAt(0);
    if (queued.networkError) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'offline',
      );
    }
    return ResponseBody.fromString(
      jsonEncode(queued.data),
      queued.statusCode,
      headers: <String, List<String>>{
        'content-type': <String>['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ContentRepository _repositoryWith(_QueueAdapter adapter) {
  final apiClient = ApiClient();
  apiClient.dio.httpClientAdapter = adapter;
  return ContentRepository(apiClient);
}

void main() {
  test('HTTP 200 with success:false is not an accepted caretaker inquiry', () async {
    final adapter = _QueueAdapter()..enqueue(200, <String, dynamic>{'success': false});
    final repo = _repositoryWith(adapter);

    final accepted = await repo.submitCaretakerInquiry(
      name: 'Test User',
      phone: '9876543210',
      message: 'Need care',
    );

    expect(accepted, isFalse);
  });

  test('HTTP 201 with success:true is an accepted career application', () async {
    final adapter = _QueueAdapter()..enqueue(201, <String, dynamic>{'success': true});
    final repo = _repositoryWith(adapter);

    final accepted = await repo.submitCareerApplication(<String, dynamic>{
      'name': 'Applicant',
    });

    expect(accepted, isTrue);
  });

  test('network failure reaching newsletter submission throws', () async {
    final adapter = _QueueAdapter()..enqueueNetworkError();
    final repo = _repositoryWith(adapter);

    expect(
      repo.subscribeNewsletter('user@example.com'),
      throwsA(isA<DioException>()),
    );
  });
}
