# Volver - Meditacion Timer · Plan de relanzamiento Android

Se conserva el identificador com.rodrigorodriguez.meditationtimer, la firma de actualización y las claves de datos existentes. El objetivo es que practicar sea simple y que el cierre sea confiable.

1. **Estabilidad.** Unificar la finalización, calcular el tiempo por vencimiento, propagar errores de cancelación y guardado, respetar el volumen y pedir permisos en contexto. Probar señal tardía, pausa, reanudación, cancelación y duplicados. Fijar el JDK de Android en CI.
2. **Interfaz.** Mantener los temas y el hilo de atención. Facilitar el inicio en pantallas chicas, ajustar la tipografía y los controles, simplificar Ajustes y Mi recorrido. Verificar español e inglés, claro y oscuro, texto normal y ampliado.
3. **Distribución.** Generar y verificar el AAB firmado, preparar textos de tienda, comprobar la versión en Play Console y probar la actualización sobre la versión instalada. Validar en Android real audio, volumen, vibración, permisos denegados, bloqueo, segundo plano, arranque en frío y TalkBack antes de enviar a producción.

La compilación de iOS es una comprobación de compatibilidad. Su canal nativo de alarmas sigue fuera de este lanzamiento.

## Producción propuesta 1.4.1 (5)

La versión 1.4.0 (4) se distribuyó en la prueba interna. La 1.4.1 agrega un aviso previo cuando el volumen de la app y el canal de alarmas de Android están ambos al 80 % o más. Si Android no responde en medio segundo, el inicio sigue sin aviso. El usuario informó que la alarma funcionó en su teléfono. No se confirmó la versión instalada durante esa prueba ni se verificó el aviso en un equipo físico.

Los [recursos de Google Play](play/1.4.1) incluyen el ícono, el gráfico destacado y cuatro vistas de la interfaz por idioma y formato de pantalla. El orden es inicio, sesión, ajustes y cierre.

## Candidata interna 1.4.0 (4)

El 13 de diciembre de 2026 Play Console mostraba la versión de producción 1.3.0 (3). La candidata usa [API 36](https://support.google.com/googleplay/android-developer/answer/11926878). Los textos en ambos idiomas están en [la ficha de tienda](../play_store_aso.md).

### Reproducción local

```sh
flutter pub get
flutter analyze
flutter test --concurrency=1
mkdir -p build/capturas
flutter test --dart-define=CAPTURE_DIR="$PWD/build/capturas" test/practice_flow_test.dart
flutter build appbundle --release
bundletool validate --bundle=build/app/outputs/bundle/release/app-release.aab
jarsigner -verify build/app/outputs/bundle/release/app-release.aab
```

La firma requiere la configuración local de subida. Mantener el almacén de claves, las contraseñas y los binarios fuera de Git. Las capturas provienen de los widgets Flutter con audio y comunicación nativa simulados. El historial usado para las pruebas es ficticio.

### Validación pendiente en Android real

Registrar modelo, versión de Android, versión de la app y resultado de cada fila. Usar una cuenta de prueba y conservar los datos de la instalación anterior. Si la firma de distribución de Play difiere de la de subida, probar la actualización desde un canal interno de Play.

| Caso | Resultado esperado | Estado |
| --- | --- | --- |
| Actualizar 1.3.0 con historial y preferencias | Mantiene datos, idioma, sonido, volumen y duración | Pendiente |
| Primera apertura y permisos denegados | No abre Ajustes al iniciar. Explica cómo habilitar los permisos al practicar | Pendiente |
| Un minuto, pantalla encendida | Se oye el sonido elegido. Silenciar detiene el audio y aparece una sola sesión | Pendiente |
| Pausar a los 20 s y esperar un minuto | No suena durante la pausa y termina unos 40 s después de reanudar | Pendiente |
| Cancelar y esperar el vencimiento | Sin sonido, aviso residual ni sesión registrada | Pendiente |
| Pantalla bloqueada y otra app en primer plano | Verificar cada caso con y sin vibración, volumen bajo y botón de silencio | Pendiente |
| Cerrar desde recientes y bloquear | La alarma abre el cierre, se silencia y guarda una sola sesión | Pendiente |
| Recordatorios | Comprobar activar, cambiar la hora, desactivar y volver a abrir | Pendiente |
| TalkBack y texto ampliado | Acciones identificables, foco ordenado, controles visibles | Pendiente |

El 13 de diciembre el responsable pidió publicar la app y la ficha con las pruebas físicas restantes pendientes. Verificar en la consola que el código de versión siga libre y revisar cualquier cambio pendiente antes del envío.

## Evidencia de la candidata interna 1.4.0

El análisis estático pasó sin incidencias y las 27 pruebas automatizadas pasaron. Los siete recorridos de interfaz usan el reloj de pruebas y simulan el audio y la respuesta de Android. Las capturas para revisar antes de cambiar la ficha están en [español](play/es) e [inglés](play/en).
