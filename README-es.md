# gauOrdu

[Euskara](README.md) · [English](README-en.md) · [Castellano](README-es.md)

<p align="center"><img src="AOD/Assets.xcassets/AppIcon.appiconset/gauOrduIcon.png" alt="Logotipo de gauOrdu" width="160"></p>

Reloj nocturno para iPhone, hecho con SwiftUI. Muestra la hora y la fecha en rojo tenue sobre negro, junto con la temperatura local y dos periodos configurables:

En horizontal, coloca el reloj analógico, digital o ambos a la izquierda; a la derecha muestra la temperatura actual y, si el servicio proporciona los datos, las previsiones de hoy a las 08:00 y a las 16:00.

- 02:30–04:00
- 05:30–07:00

gauOrdu abre Ajustes al iniciarse; **Eginda** los cierra. Fuera de los horarios, la vista del reloj queda negra; al tocarla se pueden abrir Ajustes, y **Probar** muestra el reloj fuera del horario. La app evita el bloqueo automático mientras está activa en primer plano; iOS no permite apagar la pantalla y volver a encenderla desde una app en un iPhone sin Always-On Display. Si se activa la opción, el reloj usa el brillo mínimo y los ajustes suben temporalmente al 10 %; al enviar la app a segundo plano se restaura el brillo previo. El rojo del reloj tiene un control de intensidad independiente.

## Abrir en Xcode

1. Genera el proyecto: `xcodegen generate`
2. Abre `AOD.xcodeproj`.
3. Selecciona tu iPhone y un equipo de firma en **Signing & Capabilities**.
4. Ejecuta la app. En **Ajustes > Tiempo y ubicación**, elige usar tu ubicación (solicita permiso al pulsar **Permitir ubicación**) o busca una ciudad manualmente. Si el permiso de ubicación ya se denegó, usa **Abrir Ajustes de iOS**.

El proyecto apunta a iOS 17 o posterior. La interfaz está disponible en español, euskera e inglés; puedes elegir uno de esos idiomas o seguir el idioma del sistema desde los ajustes de la app. La temperatura se obtiene de Open-Meteo con coordenadas aproximadas (redondeadas a dos decimales); requiere conexión y permiso de ubicación o una ciudad elegida manualmente. El simulador utiliza la red y el proxy configurados en macOS.

El código de gauOrdu está bajo la licencia [MIT](./LICENSE). Los datos meteorológicos de Open-Meteo están sujetos a [CC BY 4.0](https://open-meteo.com/en/licence); la app incluye atribución y enlace en sus ajustes.

## Opcional: abrir al conectar el cargador

gauOrdu no detecta la conexión del cargador ni se abre automáticamente por sí sola. Si quieres, configura en el iPhone una automatización personal en **Atajos > Automatización > Cargador > Se conecta** y añade la acción **Abrir app > gauOrdu**. Selecciona **Ejecutar inmediatamente** si aparece esa opción. iOS puede aplazar la apertura hasta que desbloquees el dispositivo; la automatización no desbloquea el iPhone.

Cuando la app esté abierta, toca la pantalla negra para cambiar los horarios. En Ajustes puedes elegir reloj digital, analógico o ambos, bloquear la pantalla en horizontal o activar el giro automático, y usar **Probar** para ver el diseño fuera del horario. El botón de ajustes también aparece durante los tramos activos.

## Automatizaciones de Concentración

gauOrdu abre Ajustes al iniciarse; al pulsar **Eginda**, vuelve a la pantalla del reloj. **Eginda** no cambia el modo Concentración. iOS no permite que la app cambie Focus directamente: para activar Sleep, crea en **Atajos > Automatización** una automatización personal de tipo App que ejecute **Set Focus: Sleep** al abrir gauOrdu; puedes crear otra para ejecutar **Set Focus: Etxea/Home** al cerrar la app. Elige **Ejecutar inmediatamente**. Debes configurar las automatizaciones en cada dispositivo; la app no puede crearlas.

Para llenar los selectores de atajos en un dispositivo, ejecuta allí un atajo auxiliar: **Get Shortcuts → Combine Text (New Lines) → gauOrdu: Actualizar lista de atajos de gauOrdu**, pasando el texto con los nombres. La lista se guarda solo en ese dispositivo. Probar un atajo manualmente abre Atajos; no crea una automatización y puede enviar gauOrdu a segundo plano.

## Pruebas

`xcodebuild test -project AOD.xcodeproj -scheme AOD -destination 'platform=iOS Simulator,name=iPhone 17e'`

Si ese simulador no está instalado, elige uno disponible en Xcode o usa `xcodebuild -showdestinations`.
