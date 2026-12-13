# Volver - Meditacion Timer · Plan de relanzamiento Android

Se conserva el identificador com.rodrigorodriguez.meditationtimer, la firma de actualización y las claves de datos existentes. El objetivo es que practicar sea simple y que el cierre sea confiable.

1. **Estabilidad.** Unificar la finalización, calcular el tiempo por vencimiento, propagar errores de cancelación y guardado, respetar el volumen y pedir permisos en contexto. Probar señal tardía, pausa, reanudación, cancelación y duplicados. Fijar el JDK de Android en CI.
2. **Interfaz.** Mantener los temas y el hilo de atención. Facilitar el inicio en pantallas chicas, ajustar la tipografía y los controles, simplificar Ajustes y Mi recorrido. Verificar español e inglés, claro y oscuro, texto normal y ampliado.
3. **Distribución.** Generar y verificar el AAB firmado, preparar textos de tienda, comprobar la versión en Play Console y probar la actualización sobre la versión instalada. Validar en Android real audio, volumen, vibración, permisos denegados, bloqueo, segundo plano, arranque en frío y TalkBack antes de enviar a producción.

La compilación de iOS es una comprobación de compatibilidad. Su canal nativo de alarmas sigue fuera de este lanzamiento.
