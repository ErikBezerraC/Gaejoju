import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/localizacao_service.dart';                         // ★ NOVO
import 'package:google_maps_flutter/google_maps_flutter.dart';         // ★ NOVO
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import '../widget/ofensiva.dart';
import '../domain/estado.dart';
import '../api/estado_service.dart';
import '../api/perfil_fakeapi.dart';
import 'package:projetogaejoju/domain/perfis.dart';

class Profile extends StatefulWidget {
  const Profile({super.key});
  @override
  State<Profile> createState() => _ProfileState();
}


class _ProfileState extends State<Profile> {
  late Future<List<Estado>> _futureEstados;
  late Future<List<Perfil>> _futurePerfis;
  Estado? _estadoSelecionado;

  final LocalizacaoService _localizacaoService = LocalizacaoService();
  GoogleMapController? _mapController;
  LatLng? _minhaPosicao;
  double? _distanciaKm;
  bool _carregandoLocalizacao = false;

  static const LatLng _destino = LatLng(-9.7525, -36.6611);

  @override
  void initState() {
    super.initState();
    _futureEstados = EstadoService().buscarEstados();
    _futurePerfis = FakeApi().buscarPerfis();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  // Método chamado pelo botão
  Future<void> _mostrarMinhaLocalizacao() async {
    setState(() => _carregandoLocalizacao = true);

    try {
      final posicao = await _localizacaoService.obterPosicaoAtual();

      final distanciaMetros = _localizacaoService.calcularDistancia(
        posicao.latitude,
        posicao.longitude,
        _destino.latitude,
        _destino.longitude,
      );

      setState(() {
        _minhaPosicao = LatLng(posicao.latitude, posicao.longitude);
        _distanciaKm = distanciaMetros / 1000;
      });

      await _ajustarCamera();

      // espera os marcadores serem desenhados e abre o balão com a distância
      await Future.delayed(const Duration(milliseconds: 400));
      await _mapController?.showMarkerInfoWindow(const MarkerId('destino'));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _carregandoLocalizacao = false);
    }
  }

  // Enquadra os dois marcadores na tela
  Future<void> _ajustarCamera() async {
    if (_minhaPosicao == null || _mapController == null) return;

    final a = _minhaPosicao!;
    final b = _destino;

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

    await _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 60));
  }

  // Monta os marcadores (destino sempre; usuário só depois do clique)
  Set<Marker> _criarMarcadores() {
    final marcadores = <Marker>{
      Marker(
        markerId: const MarkerId('destino'),
        position: _destino,
        infoWindow: InfoWindow(
          title: 'Destino',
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
      appBar: AppBar(
        backgroundColor: Color(0xFF4F2B82),
        title: Row(
          children: [
            Text('Perfil',
                style: GoogleFonts.comicNeue(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 25,
                )),
            SizedBox(width: 275),
            Icon(Icons.settings, color: Colors.white, size: 25),
          ],
        ),
      ),
      backgroundColor: Color(0xFF4F2B82),
      body: ListView(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                buildContainer(
                  url: 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcRVJdld9FG1S3HXfELeAofZ3MWauAcBxBtwWQ&s',
                  nome: 'Marina Sena',
                  gmail: 'marinasena@gmail.com',
                ),
                SizedBox(height: 20),
                containerEstado(),
                SizedBox(height: 15),
                containerPerfis(),
                SizedBox(height: 15),
                containerDias(),
                SizedBox(height: 15),
                containerConquistas(),
                SizedBox(height: 15),
                containerPorcent(),
                SizedBox(height: 15),
                containerLocalizacao(),
                SizedBox(height: 30),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget containerLocalizacao() {
    return Container(
      width: 350,
      padding: EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Color(0xFFA770F4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Minha Localização',
            style: GoogleFonts.comicNeue(
              fontSize: 22,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),

          // Mapa
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 250,
              child: GoogleMap(
                mapType: MapType.normal,
                initialCameraPosition: CameraPosition(target: _destino, zoom: 13),
                markers: _criarMarcadores(),
                onMapCreated: (controller) => _mapController = controller,
                // permite mexer no mapa sem rolar a tela junto
                gestureRecognizers: {
                  Factory<OneSequenceGestureRecognizer>(
                          () => EagerGestureRecognizer()),
                },
              ),
            ),
          ),
          SizedBox(height: 10),

          // botao do ngc
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _carregandoLocalizacao ? null : _mostrarMinhaLocalizacao,
              icon: _carregandoLocalizacao
                  ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : Icon(Icons.my_location),
              label: Text(
                'Ver minha localização',
                style: GoogleFonts.comicNeue(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          // Texto com a distância
          if (_distanciaKm != null) ...[
            SizedBox(height: 10),
            Text(
              'Você está a ${_distanciaKm!.toStringAsFixed(2)} km do destino',
              style: GoogleFonts.comicNeue(
                fontSize: 19,
                color: Colors.amber,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget containerEstado() {
    return Container(
      width: 350,
      padding: EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Color(0xFFA770F4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Seu Estado',
            style: GoogleFonts.comicNeue(
              fontSize: 22,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          FutureBuilder<List<Estado>>(
            future: _futureEstados,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Text(
                  'Erro ao carregar estados',
                  style: GoogleFonts.comicNeue(color: Colors.white),
                );
              }


              final estados = snapshot.data ?? [];


              return DropdownButton<Estado>(
                dropdownColor: Color(0xFF4F2B82),
                isExpanded: true,
                value: _estadoSelecionado,
                hint: Text('Selecione seu estado',
                    style: GoogleFonts.comicNeue(
                      color: Colors.white70,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    )),


                items: estados.map((estado) {
                  return DropdownMenuItem<Estado>(
                    value: estado,
                    child: Text(
                      '${estado.nome} (${estado.sigla})',
                      style: GoogleFonts.comicNeue(color: Colors.white),
                    ),
                  );
                }).toList(),
                onChanged: (Estado? novoEstado) {
                  setState(() {
                    _estadoSelecionado = novoEstado;
                  });
                },
              );
            },
          ),
          if (_estadoSelecionado != null) ...[
            SizedBox(height: 8),
            Text(
              'Estado selecionado: ${_estadoSelecionado!.nome}',
              style: GoogleFonts.comicNeue(
                fontSize: 19,
                color: Colors.amber,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }


  Widget containerPerfis() {
    return Container(
      width: 350,
      padding: EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Color(0xFFA770F4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Grupo',
            style: GoogleFonts.comicNeue(
              fontSize: 22,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 10),
          FutureBuilder<List<Perfil>>(
            future: _futurePerfis,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Text(
                  'Erro ao carregar perfis',
                  style: GoogleFonts.comicNeue(color: Colors.white),
                );
              }


              final perfis = snapshot.data ?? [];


              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: perfis.map((perfil) {
                  return Padding(
                    padding: EdgeInsets.only(bottom: 6),
                    child: Text(
                      '${perfil.nome} - ${perfil.curso}',
                      style: GoogleFonts.comicNeue(color: Colors.white),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}


//esse container foi usado para colocar as informações do usuário como variáveis
buildContainer({required String url, required String nome, required String gmail}) {
  return Container(
      width: 350,
      height: 270,
      decoration: BoxDecoration(
        color: Color(0xFFA770F4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Column(
            children: [
              SizedBox(height: 35),
              Container(
                padding: EdgeInsets.all(5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.deepPurple,
                ),
                child: CircleAvatar(
                  radius: 70,
                  backgroundImage: NetworkImage(url),
                ),
              ),
              SizedBox(height: 10),
              Text(
                nome,
                style: GoogleFonts.comicNeue(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 5),
              Text(
                gmail,
                style: GoogleFonts.comicNeue(
                  fontSize: 18,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ]
        ),
      )
  );
}


containerDias() {
  return Container(
    width: 350,
    height: 105,
    alignment: Alignment.topLeft,
    decoration: BoxDecoration(
      color: Color(0xFFA770F4),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 10, left: 15),
          child: Text(
            'Dias Consecutivos',
            style: GoogleFonts.comicNeue(
              fontSize: 25,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Row(
          children: [
            Padding(
              padding: EdgeInsets.only(left: 12),
              child: Ofensiva(tamanho1: 50, tamanho2: 48, tamanho3: 47),
            ),
            Padding(
                padding: EdgeInsets.only(left: 5),
                child: Text(
                  'Selo de',
                  style: GoogleFonts.comicNeue(
                    fontSize: 25,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                )),
            Padding(
                padding: EdgeInsets.only(left: 5),
                child: Text(
                  '30!',
                  style: GoogleFonts.comicNeue(
                    fontSize: 25,
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                  ),
                )),
          ],
        ),
      ],
    ),
  );
}


containerConquistas() {
  return Container(
    width: 350,
    height: 105,
    alignment: Alignment.topLeft,
    decoration: BoxDecoration(
      color: Color(0xFFA770F4),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 10, left: 15),
          child: Text(
            'Suas Conquistas ',
            style: GoogleFonts.comicNeue(
              fontSize: 25,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Row(
          children: [
            Padding(
                padding: EdgeInsets.only(left: 12),
                child: Icon(Icons.emoji_events, color: Colors.amber, size: 47)),
            Padding(
                padding: EdgeInsets.only(left: 5),
                child: Text(
                  'Você Tem',
                  style: GoogleFonts.comicNeue(
                    fontSize: 25,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                )),
            Padding(
                padding: EdgeInsets.only(left: 5),
                child: Text(
                  '55!',
                  style: GoogleFonts.comicNeue(
                    fontSize: 25,
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                  ),
                )),
          ],
        ),
      ],
    ),
  );
}


containerPorcent() {
  return Container(
    width: 350,
    height: 105,
    alignment: Alignment.topLeft,
    decoration: BoxDecoration(
      color: Color(0xFFA770F4),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 10, left: 15),
          child: Text(
            'Porcentagem do Curso',
            style: GoogleFonts.comicNeue(
              fontSize: 25,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Row(
          children: [
            Padding(
              padding: EdgeInsets.only(left: 10),
              child: Stack(
                children: [
                  Container(
                    height: 50,
                    width: 250,
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.black54,
                        width: 6,
                      ),
                    ),
                  ),
                  Container(),
                  Padding(
                    padding: EdgeInsets.only(left: 5, top: 5),
                    child: Stack(
                      children: [
                        Container(
                          height: 41,
                          width: 200,
                          decoration: BoxDecoration(
                            color: Colors.yellow,
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 10),
            Text(
              '80%',
              style: GoogleFonts.comicNeue(
                fontSize: 25,
                color: Colors.amber,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
