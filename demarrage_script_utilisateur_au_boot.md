## Démarrage d'un script utilisateur au boot

### Création du script

```bash
touch <chemin du script>
chmod +x <chemin du script>
```

Vérification du fonctionnement du script bash

```bash
test -x <chemin du script> && echo "OK"
bash -n <chemin du script> && echo "OK"
```

### Création du service sur la session de l'utilisateur

```bash
mkdir -p ~/.config/systemd/user/
touch /home/<utilisateur>/.config/systemd/user/<nom du service>.service
```

Contenu du fichier `.service`

```ini
[Unit]
Description=<description de l'action du script>
After=default.target

[Service]
Type=oneshot|simple
WorkingDirectory=<chemin du répertoire contenant le script>
ExecStart=<chemin du script>
Restart=always|on-failure
RestartSec=5

[Install]
WantedBy=default.target
```

Vérification du service

```bash
systemd-analyze --user verify /home/<utilisateur>/.config/systemd/user/<nom du service>.service && echo "OK"
```

Chargement et activation du service

```bash
systemctl --user daemon-reload
systemctl --user enable --now <nom du service>.service
```

Autoriser le démarrage de la session utilisateur au boot

```bash
sudo loginctl enable-linger <utilisateur>
```

Après modification du script

```bash
systemctl --user restart <nom du service>.service
```

Après modification du service

```bash
systemctl --user daemon-reload
systemctl --user restart <nom du service>.service
```

### Supervision et gestion des services

Lister les services actifs (en cours d'exécution)

```bash
systemctl --user list-units --type=service
```

Lister tous les services (actifs et inactifs)

```bash
systemctl --user list-units --type=service --all
```

Lister tous les fichiers de services installés (activés au démarrage ou non)

```bash
systemctl --user list-unit-files --type=service
```

Consulter les logs du service utilisateur

```bash
journalctl --user -u <nom du service>.service -n 10
```

### Suppression du service sur la session de l'utilisateur

```bash
systemctl --user disable --now <nom du service>.service
rm -f ~/.config/systemd/user/<nom du service>.service
systemctl --user daemon-reload
```
