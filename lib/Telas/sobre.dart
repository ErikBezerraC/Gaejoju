import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

class Sobre extends StatefulWidget {
  const Sobre({super.key});

  @override
  State<Sobre> createState() => _SobreState();
}

class _SobreState extends State<Sobre> {
  static const LatLng _destino = LatLng(-9.75, -36.64);

  GoogleMapController? _mapController;
  Position? _posicaoAtual;
  double? _distanciaMetros;
  bool _carregando = true;
  String? _erro;

  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _inicializarLocalizacao();
  }

  Future<void> _inicializarLocalizacao() async {
    setState(() {
      _carregando = true;
      _erro = null;
    });

    try {
      final servicoAtivo = await Geolocator.isLocationServiceEnabled();
      if (!servicoAtivo) {
        setState(() {
          _carregando = false;
          _erro = 'Ative o serviço de localização do dispositivo.';
        });
        return;
      }

      LocationPermission permissao = await Geolocator.checkPermission();
      if (permissao == LocationPermission.denied) {
        permissao = await Geolocator.requestPermission();
      }
      if (permissao == LocationPermission.denied) {
        setState(() {
          _carregando = false;
          _erro = 'Permissão de localização negada.';
        });
        return;
      }
      if (permissao == LocationPermission.deniedForever) {
        setState(() {
          _carregando = false;
          _erro = 'Permissão negada permanentemente. Abra as configurações.';
        });
        return;
      }

      final posicao = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final distancia = Geolocator.distanceBetween(
        posicao.latitude,
        posicao.longitude,
        _destino.latitude,
        _destino.longitude,
      );

      setState(() {
        _posicaoAtual = posicao;
        _distanciaMetros = distancia;
        _carregando = false;
        _montarMarkers();
      });

      _ajustarCamera();
    } catch (e) {
      setState(() {
        _carregando = false;
        _erro = 'Não foi possível obter a localização.';
      });
    }
  }

  String get _distanciaFormatada {
    final d = _distanciaMetros;
    if (d == null) return '--';
    if (d >= 1000) return '${(d / 1000).toStringAsFixed(2)} km';
    return '${d.toStringAsFixed(0)} m';
  }

  void _montarMarkers() {
    _markers.clear();

    _markers.add(
      Marker(
        markerId: const MarkerId('ifal'),
        position: _destino,
        infoWindow: InfoWindow(
          title: 'IFAL Campus Arapiraca',
          snippet: _posicaoAtual != null
              ? 'Distância: $_distanciaFormatada'
              : 'Destino',
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueViolet,
        ),
      ),
    );

    if (_posicaoAtual != null) {
      _markers.add(
        Marker(
          markerId: const MarkerId('usuario'),
          position: LatLng(
            _posicaoAtual!.latitude,
            _posicaoAtual!.longitude,
          ),
          infoWindow: InfoWindow(
            title: 'Você está aqui',
            snippet: 'Distância até o IFAL: $_distanciaFormatada',
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueRose,
          ),
        ),
      );
    }
  }

  Future<void> _ajustarCamera() async {
    final controller = _mapController;
    if (controller == null) return;

    if (_posicaoAtual != null) {
      final bounds = LatLngBounds(
        southwest: LatLng(
          _posicaoAtual!.latitude < _destino.latitude
              ? _posicaoAtual!.latitude
              : _destino.latitude,
          _posicaoAtual!.longitude < _destino.longitude
              ? _posicaoAtual!.longitude
              : _destino.longitude,
        ),
        northeast: LatLng(
          _posicaoAtual!.latitude > _destino.latitude
              ? _posicaoAtual!.latitude
              : _destino.latitude,
          _posicaoAtual!.longitude > _destino.longitude
              ? _posicaoAtual!.longitude
              : _destino.longitude,
        ),
      );

      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 60),
      );
    } else {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(_destino, 13),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF4F2B82),
      appBar: AppBar(
        backgroundColor: const Color(0xFF3B1F63),
        elevation: 0,
        titleSpacing: 20,
        title: Text(
          'ONDE COMEÇOU',
          style: GoogleFonts.comicNeue(
            color: const Color(0xFFECA8D1),
            fontWeight: FontWeight.bold,
            fontSize: 26,
            letterSpacing: 1.2,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Atualizar localização',
            onPressed: _carregando ? null : _inicializarLocalizacao,
            icon: const Icon(
              Icons.refresh,
              color: Color(0xFFECA8D1),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFECA8D1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on,
                      color: Color(0xFF4F2B82),
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'IFAL Campus Arapiraca',
                        style: GoogleFonts.comicNeue(
                          color: const Color(0xFF4F2B82),
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Cartão de distância
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B1F63),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFECA8D1),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.straighten,
                      color: Color(0xFFECA8D1),
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _carregando
                            ? 'Obtendo localização...'
                            : (_erro ?? 'Distância: $_distanciaFormatada'),
                        style: GoogleFonts.comicNeue(
                          color: const Color(0xFFECA8D1),
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (_carregando)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFECA8D1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Mapa
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    children: [
                      GoogleMap(
                        onMapCreated: (controller) {
                          _mapController = controller;
                          _ajustarCamera();
                        },
                        initialCameraPosition: const CameraPosition(
                          target: _destino,
                          zoom: 13,
                        ),
                        mapType: MapType.normal,
                        zoomControlsEnabled: false,
                        myLocationButtonEnabled: false,
                        markers: _markers,
                      ),
                      if (_carregando)
                        const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFECA8D1),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B1F63),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _erro != null
                      ? 'Não foi possível calcular a distância. Verifique '
                      'o GPS e as permissões do aplicativo.'
                      : 'Toque nos marcadores do mapa para ver a distância '
                      'entre você e o IFAL Campus Arapiraca.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.comicNeue(
                    color: const Color(0xFFECA8D1),
                    fontSize: 16,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

