# zum repartidor · iOS

Maqueta navegable de la app del **repartidor** de zum, el delivery de Grupo Vimo en Mar del Plata (SwiftUI, iOS 17+, sólo iPhone y vertical, siempre en modo noche). No tiene backend: corre en memoria con los datos de las pantallas `propuestas/delivery/pantallas/r01…r08` y la marca `propuestas/delivery/marca`. Va a TestFlight sólo al grupo interno «Equipo».

La historia: Matías se conecta deslizando (turno de la red de 20 a 24, zonas calientes en el mapa), le entra el pedido 4821 de Horno Varese para Ana en Chauvín ($ 2.400 de envío + $ 1.000 de propina, 30 segundos para aceptar), navega al local, muestra el QR y tilda lo que lleva, navega hasta Alberti 2450 (chat y llamada por zum), pide el código de 4 números (4857; otro tiembla y avisa) y cierra el viaje con lo ganado. Ganancias por día, semana y mes; perfil con papeles (DNI, licencia, seguro, registro municipal) y la moto. «Perfil › Probar estados» fuerza sin conexión y sin pedidos.

## Generar y compilar

```sh
brew install xcodegen          # una vez
xcodegen generate              # crea ZumRepartidor.xcodeproj (no se versiona)
```

Compila y corre los tests el workflow de GitHub (`testflight.yml`). Para revisar sin simulador: `swiftc -typecheck` contra el SDK. Para cuidar el Xcode 26.3 de GitHub, compilá con `OTHER_SWIFT_FLAGS='-Xfrontend -warn-long-expression-type-checking=1000'` y partí todo lo que pase de un segundo.

Capturas: `./capturar.sh` (lee `pantallas.txt`, deja todo en `capturas/`). Antes, el candado del simulador: `until mkdir ~/Trabajo/vimo/.sim-lock 2>/dev/null; do sleep 10; done` y al final `rmdir ~/Trabajo/vimo/.sim-lock`. Sólo el simulador «Prueba Corredor». Para abrir una pantalla directo: argumento `-pantalla <nombre>` (ver `Arranque` en `App/ZumRepartidorApp.swift`).

## Estructura

- `ZumRepartidor/App`: entrada, pestañas (Turno, Ganancias, Perfil; se esconden durante un viaje), hojas y arranque.
- `ZumRepartidor/Tema`: tokens del modo noche (`--n-*` de app.css) y Nunito / Nunito Sans instanciadas en pesos fijos.
- `ZumRepartidor/Componentes`: íconos del diseño (app.js), mapa de Mar del Plata dibujado en Canvas con ruta y pines, deslizador, botones, QR real.
- `ZumRepartidor/Nucleo`: modelos, el protocolo `Datos`, `DatosDeMuestra` (actor en memoria que simula red, código equivocado, sin pedidos y sin conexión) y `Estado` (`@Observable`, la máquina del viaje en `Fase`).
- `ZumRepartidor/Pantallas`: Turno (r01, r02), Viaje (r03…r06, cierre, chat, llamada, ayudas), Ganancias (r07), Perfil (r08, papeles, moto).
- `marca/`: el ícono propio (Z mostaza con líneas crema sobre chocolate, distinto del de la app del cliente) y `rasterizar.swift` para pasarlo a PNG.

## Conectar datos reales

Escribí otra implementación de `Datos` (`Nucleo/Datos.swift`), por ejemplo `DatosApi`, y pasala en `Estado(datos:)`. Las pantallas no cambian. La plata va siempre en centavos (`Int`). Regla: nunca `async let` (cierra la app en Release); las llamadas van una detrás de otra.

## TestFlight

`.github/workflows/testflight.yml` (a mano: `gh workflow run testflight -R grupovimo/zum-repartidor-ios`) corre los tests, firma con el perfil `ar.com.zum.repartidor App Store` (equipo M6935MSNQB, certificado 6G78MCHSKK) y sube con número de build AAMMDDhhmm. Secretos: `ASC_KEY_P8`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `DIST_P12`, `DIST_P12_CLAVE`, `PERFIL_APP`. Sólo grupo interno «Equipo»: nunca Socios ni externos.
