import 'api_service.dart';
import 'token_service.dart';

/// Camada auxiliar de autenticação que delega para [ApiService]
/// mantendo sincronizado o [TokenService].
class AuthService {
  AuthService({
    required this.tokenService,
    ApiService? apiService,
  }) : _api = apiService ?? ApiService();

  final TokenService tokenService;
  final ApiService _api;

  Future<Map<String, dynamic>> login({
    required String email,
    required String senha,
  }) async {
    final data = await _api.login(email, senha);
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      throw ApiException('Token não retornado pelo servidor.', 200);
    }
    tokenService.saveToken(token);
    return data;
  }

  Future<String> register({
    required String nome,
    required String email,
    required String senha,
  }) async {
    return _api.cadastrar(
      nome: nome,
      email: email,
      senha: senha,
    );
  }

  Future<void> logout() async {
    await _api.logout();
    tokenService.clearToken();
  }
}
