# Changement des parametres noyau

## Editer /etc/default/grub
```bash
sudo nano /etc/default/grub
```
Les parametres de denarrage du kernel sont sur la ligne
`GRUB_CMDLINE_LINUX_DEFAULT` ou `GRUB_CMDLINE_LINUX`
 GRUB_CMDLINE_LINUX_DEFAULT (ou GRUB_CMDLINE_LINUX)
Par exemple  `idle=poll` , `tsc=nowatchdog`...

## Régénère le fichier de configuration GRUB
```bash
sudo update-grub
```
Régénère le fichier de configuration final de GRUB (sous /boot/grub/grub.cfg) à partir de /etc/default/grub. Tant que cette commande n'est pas lancée, la modification n'est pas prise en compte par le chargeur de démarrage.

## Redémarrer la machine
```bash
reboot
```
Les paramètres de la ligne de commande du noyau ne sont lus qu'au démarrage ; un redémarrage est donc nécessaire pour charger un noyau sans idle=poll.

## Verification
```bash
cat /proc/cmdline
```
Affiche la ligne de commande exacte avec laquelle le noyau actuellement en cours d'exécution a démarré.