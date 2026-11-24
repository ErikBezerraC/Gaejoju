import 'package:geolocator/geolocator.dart';

class LocalizacaoService {
  Future<Position> obterPosicaoAtual() async {
    // Ve se o serviço de localização tá ativo
    bool servicoAtivo = await Geolocator.isLocationServiceEnabled();
    if (!servicoAtivo) {
      return Future.error('O serviço de localização está desativado.');
    }

    //  solicita a permissão
    LocationPermission permissao = await Geolocator.checkPermission();
    if (permissao == LocationPermission.denied) {
      permissao = await Geolocator.requestPermission();
      if (permissao == LocationPermission.denied) {
        return Future.error('Permissão de localização negada.');
      }
    }

    if (permissao == LocationPermission.deniedForever) {
      return Future.error(
          'Permissão negada permanentemente. Ative nas configurações do aparelho.');
    }

    //  volta a posição atual
    return await Geolocator.getCurrentPosition();
  }

  // Distância em metros entre dois pontos
  double calcularDistancia(
      double latOrigem, double lngOrigem, double latDestino, double lngDestino) {
    return Geolocator.distanceBetween(latOrigem, lngOrigem, latDestino, lngDestino);
  }
}