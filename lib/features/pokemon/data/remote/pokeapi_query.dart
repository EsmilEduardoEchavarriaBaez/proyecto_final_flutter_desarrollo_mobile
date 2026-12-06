import 'dart:async';

import 'package:graphql/client.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/logging/network_log.dart';

/// Ejecuta una consulta contra PokeAPI y devuelve el campo `data` de la
/// respuesta.
///
/// Todas las consultas de la funcionalidad pasan por aquí, así el manejo de
/// errores es el mismo para el catálogo y para el detalle (RNF-RES-05):
///
/// | Situación                              | Failure                          |
/// |----------------------------------------|----------------------------------|
/// | La petición no llegó al servidor       | `NetworkFailure`                 |
/// | Se agotó el tiempo de espera           | `TimeoutFailure`                 |
/// | HTTP 429                               | `RateLimitFailure`               |
/// | Otro error HTTP                        | `ServerFailure`                  |
/// | Errores de GraphQL sin datos           | `GraphQLFailure()`               |
/// | Errores de GraphQL con datos (parcial) | `GraphQLFailure(partial: true)`  |
///
/// [label] identifica la consulta en el registro de la consola.
Future<Map<String, dynamic>> runPokeApiQuery(
  GraphQLClient client, {
  required String document,
  required String label,
  Map<String, dynamic> variables = const {},
  bool Function()? isOutageSimulated,
}) async {
  // API caída simulada (PA-08): no se hace ninguna petición.
  if (isOutageSimulated?.call() ?? false) {
    logNetwork('$label → API caída simulada, sin petición');
    throw const ServerFailure();
  }

  logNetwork('$label $variables → consultando GraphQL');
  final result = await client.query(
    QueryOptions(
      document: gql(document),
      variables: variables,
      // Sin caché de la librería: lo descargado se guarda en la base local.
      fetchPolicy: FetchPolicy.noCache,
      // Con la política por defecto la librería descarta los datos si hay
      // errores. Con `all` llegan ambos y se puede reconocer una respuesta
      // parcial; igual se rechaza más abajo.
      errorPolicy: ErrorPolicy.all,
    ),
  );

  final exception = result.exception;
  if (exception != null) {
    final failure = failureFromException(
      exception,
      hasData: result.data != null,
    );
    logNetwork('$label → ${failure.runtimeType}');
    throw failure;
  }

  final data = result.data;
  if (data == null) {
    logNetwork('$label → respuesta sin datos');
    throw const GraphQLFailure();
  }
  logNetwork('$label → respuesta recibida');
  return data;
}

/// Traduce el error técnico de la librería GraphQL a un [Failure].
Failure failureFromException(
  OperationException exception, {
  required bool hasData,
}) {
  final linkException = exception.linkException;

  // Se agotó el tiempo de espera configurado en el cliente.
  if (linkException?.originalException is TimeoutException) {
    return const TimeoutFailure();
  }

  // El servidor respondió, pero con un código HTTP de error.
  if (linkException is HttpLinkServerException) {
    return linkException.statusCode == 429
        ? const RateLimitFailure()
        : const ServerFailure();
  }

  // La petición nunca llegó al servidor: no hay conexión.
  if (linkException is ServerException) {
    return const NetworkFailure();
  }

  // Respuesta ilegible u otro fallo del transporte.
  if (linkException != null) {
    return const ServerFailure();
  }

  // El servidor respondió con errores de GraphQL. Si además envió datos, la
  // respuesta es parcial: se descarta igual, porque podría estar incompleta.
  return GraphQLFailure(partial: hasData);
}

/// Versión asíncrona de [parseResponse] para parseos ejecutados en un isolate
/// en segundo plano (`RNF-REN-03`).
Future<T> parseResponseAsync<T>(
  String label,
  Future<T> Function() parse,
) async {
  try {
    return await parse();
  } on TypeError catch (error) {
    logNetwork('$label → respuesta con forma inesperada: $error');
    throw const GraphQLFailure();
  } on FormatException catch (error) {
    logNetwork('$label → respuesta con forma inesperada: $error');
    throw const GraphQLFailure();
  } on NoSuchMethodError catch (error) {
    logNetwork('$label → respuesta con forma inesperada: $error');
    throw const GraphQLFailure();
  }
}

/// Convierte la respuesta con [parse] y traduce los errores de forma (un campo
/// que falta o con otro tipo) a [GraphQLFailure].
///
/// Así una respuesta inválida nunca llega a la base local (OF-04).
T parseResponse<T>(String label, T Function() parse) {
  try {
    return parse();
  } on TypeError catch (error) {
    logNetwork('$label → respuesta con forma inesperada: $error');
    throw const GraphQLFailure();
  } on FormatException catch (error) {
    logNetwork('$label → respuesta con forma inesperada: $error');
    throw const GraphQLFailure();
  } on NoSuchMethodError catch (error) {
    // Acceso a un campo de un objeto que llegó como null.
    logNetwork('$label → respuesta con forma inesperada: $error');
    throw const GraphQLFailure();
  }
}
