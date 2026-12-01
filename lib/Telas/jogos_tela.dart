import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:projetogaejoju/api/cat_api.dart';
import 'package:projetogaejoju/api/jogos_api.dart';
import 'package:projetogaejoju/domain/jogo.dart';
import 'package:projetogaejoju/domain/cat.dart';
import 'package:projetogaejoju/widget/jogo_add.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class JogosTela extends StatefulWidget {
  const JogosTela({super.key});

  @override
  State<JogosTela> createState() => _JogosTelaState();
}

class _JogosTelaState extends State<JogosTela> {
  late Future<List<Jogo>> futureLista;

  Cat? gato;

  //parte do mapa

  LatLng? _posicaoUsuario;
  LatLng? _posicaoArena;
  double? _distanciaKm;
  String _statusMapa = 'Carregando mapa...';
  final Set<Marker> _marcadores = {};
  final String _enderecoArena = 'Rua Antônio Salu, 173 - João Paulo II, Arapiraca - AL';

  @override
  void initState() {
    super.initState();
    futureLista = JogosApi().listarPropriedades();

    _inicializarMapa();
  }

  //Parte do Mapa

  Future<void> _inicializarMapa() async {
    try {
      Position pos = await _obterPosicaoAtual();
      _posicaoUsuario = LatLng(pos.latitude, pos.longitude);

      List<Location> locais = await locationFromAddress(_enderecoArena);
      _posicaoArena = locais.isNotEmpty
          ? LatLng(locais.first.latitude, locais.first.longitude)
          : const LatLng(-23.561414, -46.655881);

      double metros = Geolocator.distanceBetween(
        _posicaoUsuario!.latitude,
        _posicaoUsuario!.longitude,
        _posicaoArena!.latitude,
        _posicaoArena!.longitude,
      );
      _distanciaKm = metros / 1000;

      final distanciaTexto = '${_distanciaKm!.toStringAsFixed(2)} km';
      _marcadores.clear();
      _marcadores.addAll([
        Marker(
          markerId: const MarkerId('usuario'),
          position: _posicaoUsuario!,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(
            title: 'Você está aqui',
            snippet: 'Distância até a Arena: $distanciaTexto',
          ),
        ),
        Marker(
          markerId: const MarkerId('arena'),
          position: _posicaoArena!,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
          infoWindow: InfoWindow(
            title: 'Arena de Jogos',
            snippet: 'Distância: $distanciaTexto',
          ),
        ),
      ]);

      setState(() {});
    } catch (e) {
      setState(() => _statusMapa = 'Erro no mapa: $e');
    }
  }

  Future<Position> _obterPosicaoAtual() async {
    bool servicoAtivo = await Geolocator.isLocationServiceEnabled();
    if (!servicoAtivo) return Future.error('Ative o GPS do aparelho.');

    LocationPermission permissao = await Geolocator.checkPermission();
    if (permissao == LocationPermission.denied) {
      permissao = await Geolocator.requestPermission();
      if (permissao == LocationPermission.denied) {
        return Future.error('Permissão de localização negada.');
      }
    }
    if (permissao == LocationPermission.deniedForever) {
      return Future.error('Permissão negada permanentemente.');
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }


  Future<void> mostrarGato() async {
    final resultado = await CatApi().showCats();

    setState(() {
      gato = resultado;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF4F2B82),
        iconTheme: const IconThemeData(color: Colors.white),
        flexibleSpace: Container(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 60,
              width: 362,
              margin: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 13,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFA770F4),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Center(
                child: Text(
                  'Jogos',
                  style: GoogleFonts.comicNeue(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      backgroundColor: const Color(0xFF4F2B82),
      body: Column(
        children: [

          //Parte do Mapa

          Container(
            height: 220,
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: const Color(0xFFA770F4), width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: _posicaoUsuario == null
                ? Center(
              child: Text(
                _statusMapa,
                textAlign: TextAlign.center,
                style: GoogleFonts.comicNeue(color: Colors.white, fontSize: 16),
              ),
            )
                : Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _posicaoUsuario!,
                    zoom: 13,
                  ),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                  markers: _marcadores,
                ),
                if (_distanciaKm != null)
                  Positioned(
                    bottom: 8,
                    left: 8,
                    right: 60,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4F2B82).withOpacity(0.9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Distância até a Arena: ${_distanciaKm!.toStringAsFixed(2)} km',
                        style: GoogleFonts.comicNeue(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Lista de jogos (API Fake)
          Expanded(
            child: FutureBuilder<List<Jogo>>(
              future: futureLista,
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  List<Jogo> listaJogos = snapshot.requireData;

                  return ListView.builder(
                    itemCount: listaJogos.length,
                    itemBuilder: (context, i) {
                      return JogoAdd(
                        jogo: listaJogos[i],
                      );
                    },
                  );
                }

                return const Center(
                  child: CircularProgressIndicator(),
                );
              },
            ),
          ),

          // Gatinho exibido após clicar no botão
          if (gato != null)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Image.network(
                'https://cataas.com/cat/${gato!.id}',
                height: 150,
                width: 150,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Text(
                    'Erro ao carregar imagem',
                    style: TextStyle(color: Colors.white),
                  );
                },
              ),
            ),

          // Botão para carregar o gatinho
          TextButton.icon(
            onPressed: mostrarGato,
            icon: const Icon(
              Icons.search,
              size: 18,
              color: Colors.white70,
            ),
            label: const Text(
              'gatinho',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}