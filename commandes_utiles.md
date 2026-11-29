# Commandes utiles

Logs du boot précédent après un gel :

```bash
journalctl --list-boots | tail -3
sudo journalctl -b -1 -n 30 --no-pager
sudo journalctl -b -1 -p warning --no-pager | tail -40
sudo journalctl -b -1 -k --no-pager | grep -i -E 'mce|amdgpu|nvme|pcie|aer|xid'
sudo journalctl -b -1 -k -g 'Kernel command line' --no-pager | tail -1
journalctl -b -1 -k | grep BOOT_IMAGE
```

Vérifier l'essai en cours :

```bash
uptime -s
cat /proc/cmdline
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_driver
grep -H . /sys/class/nvme/nvme*/power/pm_qos_latency_tolerance_us
cat /sys/bus/pci/devices/0000:01:00.0/power/control
sensors
```

Historique (lecture seule) :

```bash
last -F | head -60
last -F -f /var/log/wtmp.1 > ~/stab/last-wtmp1.txt
grep crash ~/stab/last-wtmp1.txt | tail -30
dpkg -l 'linux-image-6.8*' | grep ^ii
```

Windows (PowerShell) :

```powershell
Get-WinEvent -FilterHashtable @{LogName='System'; Id=41,6008} | Select TimeCreated, Id, @{n='Bugcheck';e={$_.Properties[0].Value}}
Get-WinEvent -FilterHashtable @{LogName='System'; Id=41} | Select TimeCreated, @{n='Bugcheck';e={$_.Properties[0].Value}}, @{n='Sleep';e={$_.Properties[5].Value}}, @{n='PowerBtn';e={$_.Properties[6].Value}}
Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-WHEA-Logger'} | Select TimeCreated, Id, LevelDisplayName, Message | Format-List
powercfg /batteryreport /output "$env:USERPROFILE\batt.html"
```

Sur les lignes 6008, la colonne « Bugcheck » est en fait l'heure du dernier arrêt connu. Indices de propriétés de l'Id 41 : 0 (BugcheckCode) et 6 (PowerButtonTimestamp) cohérents avec la sortie du 27 nov ; l'indice 5 (SleepInProgress) n'est pas confirmé (valeur 0 partout). Pour WHEA, ne pas ajouter `-ErrorAction SilentlyContinue` (une erreur de fournisseur absent resterait visible).

Windows, état de `IDLEDISABLE` et champs de l'Id 41 par nom (lecture seule) :

```powershell
powercfg /getactivescheme
powercfg /qh SCHEME_CURRENT SUB_PROCESSOR 5d76a2ca-e8c0-402f-a133-2158492d58ad
Get-WinEvent -FilterHashtable @{LogName='System'; Id=41} | ForEach-Object { $d=@{}; ([xml]$_.ToXml()).Event.EventData.Data | ForEach-Object { $d[$_.Name]=$_.'#text' }; [pscustomobject]@{Heure=$_.TimeCreated; Bugcheck=$d.BugcheckCode; Sleep=$d.SleepInProgress; Cs=$d.CsEntryScenarioInstanceId; Btn=$d.PowerButtonTimestamp} }
```

Windows, préserver les minidumps (PowerShell administrateur) :

```powershell
New-Item -ItemType Directory "$env:USERPROFILE\Documents\dumps" -Force
Copy-Item C:\Windows\Minidump\*.dmp "$env:USERPROFILE\Documents\dumps"
Get-ChildItem C:\Windows\LiveKernelReports -Recurse | Select FullName, Length, LastWriteTime
```

Linux, microcode, horloge, règles NVIDIA, USB (lecture seule) :

```bash
grep -m1 microcode /proc/cpuinfo
sudo dmesg | grep -i microcode
apt policy amd64-microcode
timedatectl
dpkg -S /lib/udev/rules.d/71-nvidia.rules
lsusb -t
```

État SMART des NVMe (Linux, lecture seule ; paquet `smartmontools`) :

```bash
sudo smartctl -a /dev/nvme0n1 | grep -E 'Model|Critical Warning|Percentage Used|Media and Data|Error Information|Unsafe Shutdowns|Power On Hours|Power Cycles'
sudo smartctl -a /dev/nvme1n1 | grep -E 'Model|Critical Warning|Percentage Used|Media and Data|Error Information|Unsafe Shutdowns|Power On Hours|Power Cycles'
```
