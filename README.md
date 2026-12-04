# Copia de seguridad de `/home`

Este directorio contiene una tarea de copia de seguridad para Linux basada en
systemd:

- `backup_home.fish`: crea un archivo `tar.gz` de `/home`, lo envía por `scp`
  a un servidor remoto y elimina del servidor los archivos de más de siete
  días.
- `backup_home.service`: servicio `oneshot` que ejecuta el script.
- `backup_home.timer`: programa el servicio a diario a las 02:00. Con
  `Persistent=true`, systemd intenta recuperar una ejecución que se haya
  omitido mientras el equipo estaba apagado.

## Requisitos

- Un sistema Linux con systemd.
- Fish, `tar`, `ssh` y `scp` instalados.
- Acceso SSH desde el equipo de origen al servidor de destino, sin interacción
  (por ejemplo, mediante una clave SSH).
- En el destino, el usuario configurado debe poder escribir en la carpeta de
  backups y ejecutar `find` para aplicar la retención.

## Configuración

Edita las variables de configuración al principio de `backup_home.fish`:

```fish
set ORIGEN /home
set DESTINO_REMOTO_IP 10.0.2.2
set DESTINO_REMOTO_CARPETA /var/backups
set CARPETA_TEMPORAL /tmp
set DIAS_RETENCION 7
```

El usuario remoto está fijado como `root` en los comandos `scp` y `ssh` del
script. Si no se debe usar `root`, cambia `root@` por el usuario remoto
adecuado y asegúrate de que tenga los permisos necesarios. Configura y prueba
la autenticación SSH para ese usuario desde la cuenta que ejecutará el
servicio. Como el servicio no especifica `User=`, systemd lo ejecuta como
`root`.

El nombre del archivo incluye la fecha (`backupAAAAMMDD.tar.gz`). La carpeta
temporal local se limpia después de una transferencia correcta; si la creación
o el envío falla, el script termina con error y el archivo temporal puede
quedar en el origen.

## Instalación

Desde la raíz de este proyecto, instala el script y las unidades:

```sh
sudo install -D -m 0755 backup_home.fish /usr/local/bin/backup_home.fish
sudo install -D -m 0644 backup_home.service /etc/systemd/system/backup_home.service
sudo install -D -m 0644 backup_home.timer /etc/systemd/system/backup_home.timer
sudo systemctl daemon-reload
sudo systemctl enable --now backup_home.timer
```

Comprueba que el temporizador quedó activo y cuándo será la próxima ejecución:

```sh
systemctl status backup_home.timer
systemctl list-timers backup_home.timer
```

## Pruebas y ejecución manual

No hay una suite de pruebas automatizada en este proyecto. Se pueden realizar
estas comprobaciones en el equipo Linux:

1. Verifica la sintaxis de Fish:

   ```sh
   fish --no-execute /usr/local/bin/backup_home.fish
   ```

2. Prueba la conexión SSH con el mismo usuario y servidor configurados en el
   script. Por ejemplo, si se mantiene el usuario `root`:

   ```sh
   sudo ssh root@10.0.2.2 true
   ```

   Sustituye la dirección si cambiaste `DESTINO_REMOTO_IP`. La conexión debe
   completarse sin pedir contraseña ni confirmación interactiva para que el
   servicio pueda ejecutarse automáticamente.

3. Ejecuta el servicio manualmente para probar el flujo completo:

   ```sh
   sudo systemctl start backup_home.service
   sudo systemctl status backup_home.service
   sudo journalctl -u backup_home.service -n 50 --no-pager
   ```

4. Comprueba en el servidor que se creó `backupAAAAMMDD.tar.gz` en la carpeta
   configurada y que contiene los datos esperados. La ejecución manual también
   realiza la rotación y elimina los backups que superen `DIAS_RETENCION`; no
   la ejecutes contra un destino con datos que deban conservarse sin revisar
   previamente esa configuración.

Para validar en un entorno de prueba, configura temporalmente un origen y una
carpeta remota de prueba en el script. Restaura los valores de producción
después de la prueba y vuelve a instalar el script si ya se había copiado a
`/usr/local/bin`.
