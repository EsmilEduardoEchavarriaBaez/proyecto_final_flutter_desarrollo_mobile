import 'package:flutter_test/flutter_test.dart';
import 'package:graphql/client.dart';
import 'package:proyecto_final_flutter_desarrollo_mobile/core/network/graphql_api_health_checker.dart';

void main() {
  test('con la caída simulada responde false sin hacer peticiones', () async {
    final client = GraphQLClient(
      link: HttpLink('http://localhost:0'),
      cache: GraphQLCache(),
    );
    final checker = GraphQlApiHealthChecker(
      client,
      isOutageSimulated: () => true,
    );

    expect(await checker.isApiReachable(), isFalse);
  });
}
