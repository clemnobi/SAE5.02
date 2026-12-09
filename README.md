# SAÉ 5.02 — Plateforme automatisée de sauvegarde et de restauration

## 1. Présentation du projet

Ce projet consiste à concevoir et déployer une plateforme automatisée de sauvegarde et de restauration d'une application conteneurisée.

L'objectif est de mettre en place une infrastructure capable de :
- Héberger une application Web utilisant une base de données SQLite.
- Automatiser les sauvegardes de la base de données.
- Stocker les sauvegardes dans un conteneur indépendant.
- Restaurer une sauvegarde en cas de perte ou de suppression de données.
- Contrôler le fonctionnement de l'infrastructure grâce à Ansible.

Le projet utilise Docker pour isoler les différents services et Ansible pour automatiser leur gestion.

## 2. Architecture générale

L'infrastructure repose sur trois conteneurs Docker connectés à un réseau privé.

| Conteneur | Adresse IP | Fonction |
|---|---|---|
| CT-manager | 172.28.52.10 | Gestion de l'infrastructure et exécution d'Ansible |
| CT-app | 172.28.52.20 | Hébergement de l'application Flask et de la base SQLite |
| CT-backup | 172.28.52.30 | Réception et stockage des sauvegardes |

Réseau Docker : `infra_sae502`

Sous-réseau : `172.28.52.0/24`

### CT-manager — Gestion et orchestration

Ce conteneur permet de piloter l'infrastructure.

Il contient notamment :
- Ansible pour l'automatisation.
- Docker CLI pour contrôler les conteneurs.
- SSH pour communiquer avec CT-backup.
- Rsync pour transférer les fichiers de sauvegarde.

Il exécute les playbooks Ansible et le script de sauvegarde.

### CT-app — Application

Ce conteneur héberge une application Web développée avec Flask et Python.

L'application utilise une base de données SQLite située dans :

`/data/app.db`

Elle propose notamment :
- Une page d'accueil.
- Un endpoint `/health` pour vérifier l'état de l'application et de la base de données.
- Un endpoint `/items` pour consulter les données.
- Une méthode POST sur `/items` pour ajouter une donnée.

### CT-backup — Stockage des sauvegardes

Ce conteneur héberge un serveur SSH permettant de recevoir les fichiers de sauvegarde.

Les sauvegardes sont stockées dans :

`/backups`

Le transfert est réalisé depuis CT-manager avec Rsync et SSH.

## 3. Technologies utilisées

| Technologie | Utilisation |
|---|---|
| Docker | Création et exécution des conteneurs |
| Docker Compose | Déploiement de l'infrastructure |
| Debian | Système d'exploitation de l'environnement |
| Python | Développement de l'application et sauvegarde SQLite |
| Flask | Framework Web |
| SQLite | Gestion de la base de données |
| Ansible | Automatisation des opérations |
| SSH | Communication sécurisée entre les conteneurs |
| Rsync | Transfert des sauvegardes |

## 4. Fonctionnement d'Ansible

Ansible permet d'automatiser les opérations de gestion de l'infrastructure.

Il utilise des fichiers YAML appelés playbooks, qui exécutent des tâches regroupées dans des rôles.

### Différence entre playbook et rôle

- **Playbook :** décrit le scénario global et indique quelles opérations doivent être exécutées.
- **Rôle :** regroupe des tâches réutilisables correspondant à une fonction précise.

### Organisation des playbooks

| Playbook | Fonction |
|---|---|
| `check-infrastructure.yml` | Vérifie le fonctionnement des conteneurs et de l'application |
| `backup.yml` | Lance une sauvegarde de la base de données |
| `restore.yml` | Restaure une sauvegarde sélectionnée |

### Organisation des rôles

| Rôle | Fonction |
|---|---|
| `common` | Vérifie la connexion au moteur Docker et sa version |
| `app` | Vérifie le fonctionnement de CT-app et de Flask |
| `backup` | Vérifie CT-backup, lance les sauvegardes et effectue les restaurations |

Les tâches sont organisées dans le dossier `ansible/roles/`.

## 5. Fonctionnement de la sauvegarde

La sauvegarde est déclenchée par le playbook `backup.yml`.

Les différentes étapes sont les suivantes :

1. Ansible lance le rôle de sauvegarde depuis CT-manager.
2. Le script `scripts/backup.sh` est exécuté.
3. Une connexion Python SQLite est ouverte sur la base de données de CT-app.
4. La méthode `source.backup(destination)` crée une copie cohérente de la base SQLite.
5. Le fichier temporaire est récupéré depuis CT-app vers CT-manager avec Docker CP.
6. Rsync transfère le fichier vers CT-backup via SSH.
7. Le fichier est conservé dans `/backups`.

Les fichiers de sauvegarde utilisent le format suivant :

`app_AAAAMMJJ_HHMMSS.db`

Cette méthode permet de créer une sauvegarde cohérente sans effectuer une simple copie brute de la base de données en cours d'utilisation.

## 6. Fonctionnement de la restauration

La restauration est déclenchée par le playbook `restore.yml`.

Avant de lancer la restauration, Ansible effectue plusieurs contrôles :

1. Vérification que le nom du fichier est renseigné.
2. Vérification du format du nom de fichier.
3. Vérification de l'existence du fichier dans CT-backup.

Si un contrôle échoue, la restauration est interrompue avant l'arrêt de CT-app.

Si les vérifications réussissent :

1. CT-app est arrêté.
2. La sauvegarde est récupérée depuis CT-backup vers CT-manager.
3. Le fichier est copié dans `/data/app.db` sur CT-app.
4. CT-app est redémarré.
5. L'état de Flask est vérifié avec `/health`.

## 7. Installation et démarrage

### Prérequis

- Debian ou un système Linux compatible.
- Docker.
- Docker Compose.
- Git.

### Récupération du projet

```bash
git clone https://github.com/clemnobi/SAE5.02.git
cd SAE5.02
```

### Construction et démarrage

```bash
docker-compose build
docker-compose up -d
```

### Vérification des conteneurs

```bash
docker-compose ps
```

Les trois conteneurs attendus sont :
- CT-manager
- CT-app
- CT-backup

### Vérification de l'application

```bash
curl http://172.28.52.20:5000/
```

Vérification de la santé de l'application :

```bash
curl http://172.28.52.20:5000/health
```

Résultat attendu :

```json
{
  "database": "connected",
  "status": "healthy"
}
```

## 8. Commandes Ansible

Toutes les commandes Ansible sont exécutées depuis CT-manager.

### Vérifier l'infrastructure

```bash
docker exec CT-manager env ANSIBLE_CONFIG=/workspace/ansible/ansible.cfg ansible-playbook /workspace/ansible/playbooks/check-infrastructure.yml
```

### Lancer une sauvegarde

```bash
docker exec CT-manager env ANSIBLE_CONFIG=/workspace/ansible/ansible.cfg ansible-playbook /workspace/ansible/playbooks/backup.yml
```

### Afficher les sauvegardes disponibles

```bash
docker exec CT-backup ls -lh /backups
```

### Restaurer une sauvegarde

Remplacer le nom du fichier par celui de la sauvegarde souhaitée :

```bash
docker exec CT-manager env ANSIBLE_CONFIG=/workspace/ansible/ansible.cfg ansible-playbook /workspace/ansible/playbooks/restore.yml -e "backup_file=app_AAAAMMJJ_HHMMSS.db"
```

## 9. Tests et validation

Plusieurs tests ont été réalisés afin de vérifier le fonctionnement de la plateforme.

### Test de sauvegarde et restauration

Le scénario de test est le suivant :

1. Création de trois enregistrements dans la base SQLite.
2. Exécution du playbook de sauvegarde.
3. Vérification de la présence du fichier dans CT-backup.
4. Suppression volontaire d'un enregistrement.
5. Exécution du playbook de restauration.
6. Vérification de la récupération de l'enregistrement supprimé.

Résultats obtenus :

- Les trois enregistrements ont été récupérés.
- L'intégrité SQLite a été vérifiée avec `PRAGMA integrity_check`.
- Le résultat obtenu était `ok`.
- Le nombre d'enregistrements après restauration était de 3.
- L'application Flask répondait de nouveau avec le statut `healthy`.

### Test de sécurisation de la restauration

Deux tests supplémentaires ont été effectués :

| Test | Résultat |
|---|---|
| Nom de fichier invalide | Restauration bloquée |
| Fichier inexistant | Restauration bloquée |
| Fichier valide | Restauration réussie |

Ces contrôles empêchent de lancer une restauration avec un nom incorrect ou un fichier absent.

## 10. Conclusion

Ce projet a permis de mettre en place une plateforme automatisée de sauvegarde et de restauration reposant sur Docker et Ansible.

La séparation des services dans différents conteneurs facilite la gestion de l'infrastructure.

L'automatisation avec Ansible permet de vérifier l'état des services, de lancer les sauvegardes et d'effectuer les restaurations.

Les tests réalisés démontrent que les données peuvent être récupérées après une suppression accidentelle et que les contrôles de restauration fonctionnent correctement.

La plateforme répond ainsi à l'objectif principal du projet : assurer la sauvegarde et la récupération des données d'une application conteneurisée.
