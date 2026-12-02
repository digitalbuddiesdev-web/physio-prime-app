import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:physio_prime_app/core/network/api_client.dart';

void main() {
  group('trusted auth hosts', () {
    test('accepts exact API and Supabase hosts only', () {
      expect(isTrustedAuthHost('www.physio-prime.in'), isTrue);
      expect(isTrustedAuthHost('usrgvhubmbnyvxocjpga.supabase.co'), isTrue);
      expect(isTrustedAuthHost('physio-prime.in.evil.com'), isFalse);
      expect(isTrustedAuthHost('usrgvhubmbnyvxocjpga.supabase.co.evil.com'), isFalse);
      expect(isTrustedAuthHost('evil.com'), isFalse);
      expect(isTrustedAuthHost(''), isTrue);
    });

    test('strips bearer token on an untrusted redirect but keeps it on a trusted one', () {
      RequestOptions optionsFor(String location) {
        return RequestOptions(
          path: 'https://www.physio-prime.in/api/v1/x',
          headers: <String, dynamic>{'Authorization': 'Bearer t'},
        );
      }

      final untrusted = optionsFor('https://evil.com/x');
      stripAuthOnUntrustedRedirect(untrusted, 'https://evil.com/x');
      expect(untrusted.headers.containsKey('Authorization'), isFalse);

      final trusted = optionsFor('https://www.physio-prime.in/next');
      stripAuthOnUntrustedRedirect(trusted, 'https://www.physio-prime.in/next');
      expect(trusted.headers['Authorization'], 'Bearer t');
    });
  });
}
