# ==============================
# PARAMÈTRES À ADAPTER
# ==============================

# Dossier source contenant les pays et années
$SourceDir = "D:\Chemin\Vers\Repertoire"

# Racine du partage NFS monté sur le serveur de production
$DestRoot  = "Z:\Archive"


# ==============================
# VÉRIFICATION DU POINT NFS
# ==============================

# Vérifie que le partage NFS est accessible
# Si le lecteur Z: n'est pas monté, le script s'arrête
if (!(Test-Path $DestRoot)) {
    Write-Host "Le point de montage NFS n'est pas accessible." -ForegroundColor Red
    exit 1
}


# ==============================
# RECHERCHE DES DOSSIERS À DÉPLACER
# ==============================

# On recherche récursivement tous les dossiers
# dont le nom est exactement 2017, 2018 ou 2019
$FoldersToMove = Get-ChildItem -Path $SourceDir -Directory -Recurse |
                 Where-Object { $_.Name -in @("2017","2018","2019") }

# On compte combien de dossiers ont été trouvés
$total = $FoldersToMove.Count

# Si aucun dossier trouvé → on quitte proprement
if ($total -eq 0) {
    Write-Host "Aucun dossier (2017/2018/2019) trouvé à déplacer."
    exit 0
}


# ==============================
# DÉPLACEMENT AVEC BARRE DE PROGRESSION
# ==============================

$i = 0   # compteur pour la progression

foreach ($folder in $FoldersToMove) {

    # Incrémentation du compteur
    $i++

    # Calcul du pourcentage d’avancement
    $percent = [math]::Round(($i / $total) * 100, 0)

    # On récupère le dossier parent direct
    # Exemple : si le chemin est D:\Data\France\2017
    # $Country vaudra "France"
    $Country = $folder.Parent.Name

    # Construction du chemin destination :
    # Z:\Archive\France\2017
    $DestPath = Join-Path (Join-Path $DestRoot $Country) $folder.Name

    # Affichage de la barre de progression
    Write-Progress -Activity "Déplacement des dossiers vers le NFS" `
                   -Status "[$i/$total] $($folder.FullName) -> $DestPath" `
                   -PercentComplete $percent


    # ==============================
    # CRÉATION DU DOSSIER PAYS SI NÉCESSAIRE
    # ==============================

    # Vérifie si Z:\Archive\France existe
    if (!(Test-Path (Join-Path $DestRoot $Country))) {

        # Si non → création du dossier pays
        New-Item -ItemType Directory -Path (Join-Path $DestRoot $Country) | Out-Null
    }


    # ==============================
    # GESTION DES DOUBLONS
    # ==============================

    # Si le dossier destination existe déjà
    if (Test-Path $DestPath) {

        # On ajoute un suffixe horodaté pour éviter d’écraser
        $Suffix = Get-Date -Format "yyyyMMdd_HHmmss"
        $DestPath = "${DestPath}_DUP_$Suffix"

        Write-Host "Attention : destination existante, renommée en $DestPath" -ForegroundColor Yellow
    }


    # ==============================
    # DÉPLACEMENT EFFECTIF
    # ==============================

    # Déplace le dossier vers le partage NFS
    Move-Item -Path $folder.FullName -Destination $DestPath -Force

    Write-Host "Déplacé : $($folder.FullName) -> $DestPath"
}

# Fin de la barre de progression
Write-Progress -Activity "Déplacement des dossiers vers le NFS" -Completed

Write-Host "Transfert terminé avec succès."
