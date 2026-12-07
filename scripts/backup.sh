
#!/bin/bash

set -e

# Configuration
DATE=$(date +%Y%m%d_%H%M%S)
TEMP_DIR="/tmp/sae502-backup"
BACKUP_FILE="app_${DATE}.db"
DB_CONTAINER="CT-app"
BACKUP_CONTAINER="CT-backup"
SSH_KEY="/root/.ssh/id_ed25519"
BACKUP_USER="backup"
BACKUP_IP="172.28.52.30"

echo "=== Début de la sauvegarde SAE 5.02 ==="

# Création du répertoire temporaire
mkdir -p "$TEMP_DIR"

# Sauvegarde cohérente avec SQLite
docker exec "$DB_CONTAINER" python -c "
import sqlite3
source = sqlite3.connect('/data/app.db')
destination = sqlite3.connect('/tmp/app_backup.db')
source.backup(destination)
destination.close()
source.close()
"

# Récupération du fichier depuis CT-app
docker cp "$DB_CONTAINER:/tmp/app_backup.db" "$TEMP_DIR/$BACKUP_FILE"

# Suppression du fichier temporaire dans CT-app
docker exec "$DB_CONTAINER" rm -f /tmp/app_backup.db

# Transfert vers CT-backup
rsync -av -e "ssh -i $SSH_KEY" \
    "$TEMP_DIR/$BACKUP_FILE" \
    "$BACKUP_USER@$BACKUP_IP:/backups/"

echo "=== Sauvegarde terminée : $BACKUP_FILE ==="
