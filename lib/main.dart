import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dictado de Voz',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const DictadoVozScreen(),
    );
  }
}

class DictadoVozScreen extends StatefulWidget {
  const DictadoVozScreen({super.key});

  @override
  State<DictadoVozScreen> createState() => _DictadoVozScreenState();
}

class _DictadoVozScreenState extends State<DictadoVozScreen> {
  stt.SpeechToText _speech = stt.SpeechToText();
  String _textoDictado = '';
  bool _escuchando = false;
  String _estado = 'Presiona el micrófono para comenzar';
  
  // Controlador para el TextField
  final TextEditingController _textController = TextEditingController();
  
  // Para manejar el scroll automático
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _textController.addListener(_autoScroll);
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _speech.cancel();
    super.dispose();
  }

  void _autoScroll() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _initSpeech() async {
    // Solicitar permisos
    await Permission.microphone.request();
    
    bool disponible = await _speech.initialize(
      onStatus: (status) {
        setState(() {
          _estado = _getStatusMessage(status);
        });
      },
      onError: (error) {
        setState(() {
          _estado = 'Error: ${error.errorMsg}';
          _escuchando = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${error.errorMsg}')),
        );
      },
    );
    
    if (!disponible) {
      setState(() {
        _estado = 'El reconocimiento de voz no está disponible';
      });
    }
  }

  String _getStatusMessage(String status) {
    switch (status) {
      case 'notListening':
        return 'No escuchando';
      case 'listening':
        return 'Escuchando... Habla ahora';
      case 'done':
        return 'Procesando...';
      default:
        return status;
    }
  }

  void _startListening() async {
    if (!_escuchando) {
      bool disponible = await _speech.initialize(
        onStatus: (status) {
          setState(() {
            _estado = _getStatusMessage(status);
          });
        },
        onError: (error) {
          setState(() {
            _estado = 'Error: ${error.errorMsg}';
            _escuchando = false;
          });
        },
      );
      
      if (disponible) {
        setState(() {
          _escuchando = true;
        });
        
        _speech.listen(
          onResult: (result) {
            setState(() {
              // Actualizar el texto en tiempo real
              _textoDictado = result.recognizedWords;
              _textController.text = _textoDictado;
              
              // Opcional: también puedes mostrar palabras finales vs parciales
              if (result.finalResult) {
                // Palabra finalizada
                debugPrint('Final: ${result.recognizedWords}');
              } else {
                // Texto parcial en tiempo real
                debugPrint('Parcial: ${result.recognizedWords}');
              }
            });
          },
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 5),
          partialResults: true, // IMPORTANTE: para resultados en tiempo real
          localeId: 'es_ES', // Español de España, puedes cambiarlo
          onSoundLevelChange: (level) {
            // Puedes usar esto para mostrar un indicador de nivel de sonido
            debugPrint('Nivel de sonido: $level');
          },
        );
      }
    }
  }

  void _stopListening() {
    if (_escuchando) {
      _speech.stop();
      setState(() {
        _escuchando = false;
      });
    }
  }

  void _toggleListening() {
    if (_escuchando) {
      _stopListening();
    } else {
      _startListening();
    }
  }

  void _limpiarTexto() {
    setState(() {
      _textoDictado = '';
      _textController.clear();
    });
    if (_escuchando) {
      _stopListening();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dictado de Voz en Tiempo Real'),
        centerTitle: true,
        elevation: 2,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: _limpiarTexto,
            tooltip: 'Limpiar texto',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Estado actual
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _escuchando ? Colors.green.shade100 : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _escuchando ? Icons.mic : Icons.mic_none,
                    color: _escuchando ? Colors.green : Colors.grey,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _estado,
                    style: TextStyle(
                      color: _escuchando ? Colors.green.shade900 : Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Área de texto con scroll automático
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: _textController,
                  maxLines: null,
                  expands: true,
                  decoration: const InputDecoration(
                    hintText: 'Tu dictado aparecerá aquí...',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                  ),
                  style: const TextStyle(fontSize: 16),
                  textAlignVertical: TextAlignVertical.top,
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Botón de micrófono
            GestureDetector(
              onTap: _toggleListening,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _escuchando ? Colors.red : Colors.blue,
                  boxShadow: [
                    BoxShadow(
                      color: (_escuchando ? Colors.red : Colors.blue).withValues(alpha: 0.3),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Icon(
                  _escuchando ? Icons.stop : Icons.mic,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Texto informativo
            Text(
              _escuchando 
                ? '🔴 Grabando... Toca para detener' 
                : '🎤 Toca el micrófono para comenzar a dictar',
              style: TextStyle(
                color: _escuchando ? Colors.red : Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
            
            const SizedBox(height: 8),
            
            // Botón de copiar
            if (_textoDictado.isNotEmpty)
              ElevatedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _textoDictado));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Texto copiado al portapapeles')),
                  );
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copiar texto'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }
}