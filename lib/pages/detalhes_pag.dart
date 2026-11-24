import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:projetogaejoju/domain/propriedades.dart';
import 'package:projetogaejoju/services/localizacao_service.dart'; // ★ NOVO

class detalhes extends StatefulWidget {
  final Propriedade propriedade;
  final LatLng location;

  const detalhes({super.key, required this.propriedade, required this.location}); // ★ NOVO (const)

  @override
  State<detalhes> createState() => _Detalhes();
}

class _Detalhes extends State<detalhes> {
  // Metodo Get
  Propriedade get propriedade => widget.propriedade;


  final LocalizacaoService _localizacaoService = LocalizacaoService();
  GoogleMapController? _mapController;
  LatLng? _minhaPosicao;
  double? _distanciaKm;
  bool _carregando = false;


  // método chamado pelo botão
  Future<void> _mostrarMinhaLocalizacao() async {
    setState(() => _carregando = true);

    try {
      final posicao = await _localizacaoService.obterPosicaoAtual();

      final distanciaMetros = _localizacaoService.calcularDistancia(
        posicao.latitude,
        posicao.longitude,
        widget.location.latitude,
        widget.location.longitude,
      );

      setState(() {
        _minhaPosicao = LatLng(posicao.latitude, posicao.longitude);
        _distanciaKm = distanciaMetros / 1000;
      });

      await _ajustarCamera();

      // abre o balão do destino mostrando a distância
      await _mapController?.showMarkerInfoWindow(const MarkerId('destino'));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  // Enquadra os dois marcadores na tela
  Future<void> _ajustarCamera() async {
    if (_minhaPosicao == null || _mapController == null) return;

    final a = _minhaPosicao!;
    final b = widget.location;

    final bounds = LatLngBounds(
      southwest: LatLng(
        a.latitude < b.latitude ? a.latitude : b.latitude,
        a.longitude < b.longitude ? a.longitude : b.longitude,
      ),
      northeast: LatLng(
        a.latitude > b.latitude ? a.latitude : b.latitude,
        a.longitude > b.longitude ? a.longitude : b.longitude,
      ),
    );

    await _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 80));
  }

  // Monta os marcadores (destino sempre; usuário só depois do clique)
  Set<Marker> _criarMarcadores() {
    final marcadores = <Marker>{
      Marker(
        markerId: const MarkerId('destino'),
        position: widget.location,
        infoWindow: InfoWindow(
          title: propriedade.local,
          snippet: _distanciaKm == null
              ? 'Toque no botão para ver a distância'
              : 'Distância: ${_distanciaKm!.toStringAsFixed(2)} km',
        ),
      ),
    };

    if (_minhaPosicao != null) {
      marcadores.add(
        Marker(
          markerId: const MarkerId('usuario'),
          position: _minhaPosicao!,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(
            title: 'Você está aqui',
            snippet: 'Distância até o destino: ${_distanciaKm!.toStringAsFixed(2)} km',
          ),
        ),
      );
    }

    return marcadores;
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(),

      // botão para ver minha localização
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _carregando ? null : _mostrarMinhaLocalizacao,
        icon: _carregando
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
            : const Icon(Icons.my_location),
        label: const Text('Minha localização'),
      ),
      //

      body: ListView(
        children: [
          Stack(
            children: [
              // (propriedade.urlImagem),
              Container(
                height: 400,
                child: GoogleMap(
                  mapType: MapType.normal,
                  initialCameraPosition:
                  CameraPosition(target: widget.location, zoom: 14),
                  markers: _criarMarcadores(), //
                  onMapCreated: (controller) => _mapController = controller, // ★ NOVO
                ),
              ),
              Positioned(
                left: 16,
                top: 16,
                child: IconButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: Icon(Icons.arrow_back_ios, color: Colors.white, size: 32),
                ),
              ),
            ],
          ),
          SizedBox(height: 24),

          // texto com a distância abaixo do mapa
          if (_distanciaKm != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Você está a ${_distanciaKm!.toStringAsFixed(2)} km de ${propriedade.local}',
                style: GoogleFonts.comicNeue(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          //
        ],
      ),
    );
  }
}