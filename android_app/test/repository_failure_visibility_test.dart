import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';
import 'package:physio_prime_app/features/content/data/content_repository.dart';
import 'package:physio_prime_app/features/doctors/data/doctors_repository.dart';
import 'package:physio_prime_app/features/home/data/home_repository.dart';

class _OfflineAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
      error: 'offline',
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiClient _offlineApiClient() {
  final apiClient = ApiClient();
  apiClient.dio.httpClientAdapter = _OfflineAdapter();
  return apiClient;
}

ContentRepository _offlineContentRepository() =>
    ContentRepository(_offlineApiClient());

DoctorsRepository _offlineDoctorsRepository() =>
    DoctorsRepository(_offlineApiClient());

HomeRepository _offlineHomeRepository() => HomeRepository(_offlineApiClient());

void main() {
  test('blog post fetch failure throws', () async {
    await expectLater(
      _offlineContentRepository().getBlogPosts(),
      throwsA(isA<DioException>()),
    );
  });

  test('blog category fetch failure throws', () async {
    await expectLater(
      _offlineContentRepository().getBlogCategories(),
      throwsA(isA<DioException>()),
    );
  });

  test('blog tag fetch failure throws', () async {
    await expectLater(
      _offlineContentRepository().getBlogTags(),
      throwsA(isA<DioException>()),
    );
  });

  test('blog post detail fetch failure throws', () async {
    await expectLater(
      _offlineContentRepository().getBlogPostBySlug('uncached'),
      throwsA(isA<DioException>()),
    );
  });

  test('CMS page fetch failure throws', () async {
    await expectLater(
      _offlineContentRepository().getCmsPage('about'),
      throwsA(isA<DioException>()),
    );
  });

  test('uncached doctor detail failure throws', () async {
    await expectLater(
      _offlineDoctorsRepository().getDoctorDetail('uncached'),
      throwsA(isA<DioException>()),
    );
  });

  test('doctor review failure throws', () async {
    await expectLater(
      _offlineDoctorsRepository().getDoctorReviews('uncached'),
      throwsA(isA<DioException>()),
    );
  });

  test('location master fetch failure throws', () async {
    await expectLater(
      _offlineHomeRepository().getLocations(),
      throwsA(isA<DioException>()),
    );
  });

  test('category fetch failure throws', () async {
    await expectLater(
      _offlineHomeRepository().getCategories(),
      throwsA(isA<DioException>()),
    );
  });

  test('symptom fetch failure throws', () async {
    await expectLater(
      _offlineHomeRepository().getSymptoms(),
      throwsA(isA<DioException>()),
    );
  });
}
