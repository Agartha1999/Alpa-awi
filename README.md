# AlpaNawi

Aplicacion movil desarrollada con Flutter para apoyar el control de calidad de
la fibra de alpaca mediante vision artificial. AlpaNawi ejecuta modelos de
TensorFlow Lite en el dispositivo para detectar impurezas y evaluar la
homogeneidad de una muestra a partir de fotografias tomadas con la camara o
seleccionadas desde la galeria.

## Funcionalidades

- Deteccion de pajillas y particulas con cajas de evidencia.
- Clasificacion de las muestras como aptas, observadas o no aptas.
- Evaluacion de homogeneidad mediante segmentacion y analisis de textura.
- Captura de imagen con la camara o seleccion desde la galeria.
- Historial local de resultados almacenado con SQLite.
- Registro de opiniones y recomendaciones de especialistas.
- Exportacion de informes CSV e imagenes anotadas.
- Temas claro y oscuro.

## Tecnologias

- Flutter y Dart
- TensorFlow Lite
- Modelos YOLO
- Provider
- SQLite
- Procesamiento de imagenes

## Requisitos

- Flutter compatible con Dart 3.10 o superior.
- Un dispositivo o emulador compatible con Flutter.
- Camara disponible para utilizar la captura en vivo.

## Ejecucion

```bash
flutter pub get
flutter run
```

Los modelos utilizados por la aplicacion se encuentran en
`assets/modelos/` y se cargan localmente durante el analisis.

## Estructura principal

```text
lib/
|- constantes/   Colores y umbrales de evaluacion
|- modelos/      Entidades y resultados de los analisis
|- pantallas/    Interfaz y flujo de la aplicacion
|- servicios/    Inferencia, almacenamiento y exportacion
`- widgets/      Componentes visuales reutilizables
```

## Nota

AlpaNawi es una herramienta de apoyo para la evaluacion de muestras. Sus
resultados deben ser revisados por personal especializado cuando se requiera
una decision tecnica o comercial definitiva.
