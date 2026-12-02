import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';

bool _isAcceptedSubmission(Response response) {
  if (response.statusCode != 200 && response.statusCode != 201) return false;
  if (response.data is Map && response.data['success'] == false) return false;
  return true;
}

final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return ContentRepository(apiClient);
});

class ContentRepository {
  final ApiClient _apiClient;

  ContentRepository(this._apiClient);

  /// Submit Caretaker Booking Inquiry (`POST /caretaker`)
  Future<bool> submitCaretakerInquiry({
    required String name,
    required String phone,
    required String message,
    String serviceType = 'Caretaker',
  }) async {
    final normalizedPhone = phone.replaceAll(RegExp(r'[\s\-().]'), '').replaceFirst(RegExp(r'^\+?91'), '').replaceFirst(RegExp(r'^0'), '');
    final response = await _apiClient.post('/caretaker', data: {
      'name': name.trim(),
      'phone': normalizedPhone,
      'serviceType': serviceType,
      if (message.trim().isNotEmpty) 'message': message.trim(),
    });
    return _isAcceptedSubmission(response);
  }

  /// Submit Career / Doctor Onboarding Application
  Future<bool> submitCareerApplication(Map<String, dynamic> applicationData) async {
    final response = await _apiClient.post('/careers', data: applicationData);
    return _isAcceptedSubmission(response);
  }

  /// Submit Newsletter Subscription
  Future<bool> subscribeNewsletter(String email) async {
    final response = await _apiClient.post('/newsletter', data: {
      'email': email.trim(),
    });
    return _isAcceptedSubmission(response);
  }

  /// Fetch Blog Posts with live search, category, tag, and sort filters
  Future<List<dynamic>> getBlogPosts({
    int page = 1,
    String? tag,
    String? category,
    String? search,
    String sort = 'newest',
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'sort': sort,
    };
    if (tag != null && tag.isNotEmpty) queryParams['tag'] = tag;
    if (category != null && category.isNotEmpty) queryParams['category'] = category;
    if (search != null && search.trim().isNotEmpty) queryParams['search'] = search.trim();
    final response = await _apiClient.get('/blog/posts', queryParameters: queryParams);
    return response.data['posts'] as List<dynamic>? ?? [];
  }

  /// Fetch Blog Categories (`GET /blog/categories`)
  Future<List<Map<String, dynamic>>> getBlogCategories() async {
    final response = await _apiClient.get('/blog/categories');
    final list = response.data['categories'] as List<dynamic>? ?? [];
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// Fetch Blog Tags (`GET /blog/tags`)
  Future<List<Map<String, dynamic>>> getBlogTags() async {
    final response = await _apiClient.get('/blog/tags');
    final list = response.data['tags'] as List<dynamic>? ?? [];
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// Fetch Single Blog Post by Slug
  Future<Map<String, dynamic>?> getBlogPostBySlug(String slug) async {
    final response = await _apiClient.get('/blog/posts/${Uri.encodeComponent(slug)}');
    if (response.data is Map && response.data['post'] != null) {
      return response.data['post'] as Map<String, dynamic>;
    }
    return response.data as Map<String, dynamic>?;
  }

  /// Fetch Dynamic CMS Page Content
  Future<Map<String, dynamic>?> getCmsPage(String page) async {
    final response = await _apiClient.get('/cms/${Uri.encodeComponent(page)}');
    return response.data as Map<String, dynamic>?;
  }
}
