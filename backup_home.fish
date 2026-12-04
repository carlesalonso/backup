#!/usr/bin/env fish
#
# backup_home.fish
# Crea una copia de seguridad de /home en formato tar.gz y la envía
# por scp a un servidor remoto.

# --- Configuración ---
set ORIGEN /home
set DESTINO_REMOTO_IP 10.0.2.2
set DESTINO_REMOTO_CARPETA /var/backups
set CARPETA_TEMPORAL /tmp
set DIAS_RETENCION 7  # backups remotos más antiguos que esto se borran

# Fecha en formato aaaammdd
set FECHA (date +%Y%m%d)
set NOMBRE_ARCHIVO "backup$FECHA.tar.gz"
set RUTA_LOCAL "$CARPETA_TEMPORAL/$NOMBRE_ARCHIVO"

echo "Creando copia de seguridad de $ORIGEN..."
tar -czf $RUTA_LOCAL $ORIGEN

if test $status -ne 0
    echo "Error: fallo al crear el archivo tar.gz" >&2
    exit 1
end

echo "Copia creada en $RUTA_LOCAL"

echo "Enviando copia a $DESTINO_REMOTO_IP:$DESTINO_REMOTO_CARPETA..."
scp $RUTA_LOCAL root@$DESTINO_REMOTO_IP:$DESTINO_REMOTO_CARPETA/

if test $status -ne 0
    echo "Error: fallo al enviar el archivo por scp" >&2
    exit 1
end

echo "Copia enviada correctamente."

# Limpieza del archivo temporal local
rm $RUTA_LOCAL

# Rotación: borra en el servidor remoto los backups más antiguos que DIAS_RETENCION
echo "Eliminando backups remotos de más de $DIAS_RETENCION días..."
ssh root@$DESTINO_REMOTO_IP "find $DESTINO_REMOTO_CARPETA -name 'backup*.tar.gz' -mtime +$DIAS_RETENCION -delete"

if test $status -ne 0
    echo "Aviso: no se pudo completar la rotación de backups antiguos" >&2
end

echo "Proceso de backup finalizado con éxito."
