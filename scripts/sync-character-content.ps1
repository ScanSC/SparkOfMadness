$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$vaultRoot = Split-Path -Parent $repoRoot
$characterOptionsRoot = Join-Path $vaultRoot '07-Character-Creation'
$docsRoot = Join-Path $repoRoot 'docs'
$utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList $false
$sourceDirectories = @('Armes', 'Races', 'Sous-classes')
$sourceFiles = foreach ($directory in $sourceDirectories) {
    $sourceDirectory = Join-Path $characterOptionsRoot $directory
    if (-not (Test-Path -LiteralPath $sourceDirectory -PathType Container)) {
        throw "Character option folder not found: $sourceDirectory"
    }

    Get-ChildItem -LiteralPath $sourceDirectory -Filter '*.md' -File
}
$sourceFiles = $sourceFiles | Sort-Object Name
$managedFiles = @()
$managedFileLookup = @{}
$legacyDirectories = @{
    'Sous-classes' = 'Content\SubClasses'
    'Races' = 'Content\Races'
    'Armes' = 'Content\Equipment'
}

$classNames = @{
    'Guerrier' = 'Fighter'
    'Druide' = 'Druid'
    'Barbare' = 'Barbarian'
    'Barde' = 'Bard'
    'Paladin' = 'Paladin'
    'Rogue' = 'Rogue'
    'Ranger' = 'Ranger'
    'Sorcerer' = 'Sorcerer'
    'Druid' = 'Druid'
    'Fighter' = 'Fighter'
    'Barbarian' = 'Barbarian'
    'Bard' = 'Bard'
}

foreach ($sourceFile in $sourceFiles) {
    $sourcePath = $sourceFile.FullName
    $sourceContent = [System.IO.File]::ReadAllText($sourcePath)
    $categoryMatch = [regex]::Match($sourceContent, '(?m)^category:\s*(.+?)\s*$')

    if (-not $categoryMatch.Success) {
        throw "Missing category metadata: $sourcePath"
    }

    $category = $categoryMatch.Groups[1].Value.Trim()
    switch -Regex ($category) {
        '^Sous-classe(?:\s|$)' {
            $destinationDirectory = 'Sous-classes'
            $publishedCategory = 'Subclass'
            break
        }
        '^Race$' {
            $destinationDirectory = 'Races'
            $publishedCategory = 'Race'
            break
        }
        'Weapon$' {
            $destinationDirectory = 'Armes'
            $publishedCategory = 'Weapon'
            break
        }
        default {
            throw "Unsupported character option category '$category' in $sourcePath"
        }
    }

    $destinationRelativePath = Join-Path $destinationDirectory $sourceFile.Name
    $destinationPath = Join-Path $docsRoot $destinationRelativePath
    $destinationParent = Split-Path -Parent $destinationPath
    New-Item -ItemType Directory -Force -Path $destinationParent | Out-Null

    $publishedContent = [regex]::Replace(
        $sourceContent,
        '(?m)^category:\s*.+$',
        "category: $publishedCategory"
    )

    foreach ($className in $classNames.Keys) {
        $publishedContent = [regex]::Replace(
            $publishedContent,
            "(?m)^# $([regex]::Escape($className))\s*:\s*",
            "# $($classNames[$className]): "
        )
    }

    $publishedContent = [regex]::Replace($publishedContent, '(?m)^# Weapon\s*:\s*', '# Weapon: ')
    $publishedContent = $publishedContent.Replace('../../08-Monster/', '../08-Monster/')
    $publishedContent = $publishedContent.Replace('../../09-Other/', '../09-Other/')

    if ($sourceFile.Name -eq 'Arcane archer revisited.md') {
        $publishedContent = [regex]::Replace(
            $publishedContent,
            '(?m)^# [^\r\n]+$',
            '# Fighter: Revised Arcane Archer'
        )
    }

    [System.IO.File]::WriteAllText($destinationPath, $publishedContent, $utf8NoBom)
    $managedFiles += $destinationRelativePath
    $managedFileLookup[$destinationRelativePath] = $true

    $legacyPath = Join-Path $docsRoot (Join-Path $legacyDirectories[$destinationDirectory] $sourceFile.Name)
    if (Test-Path -LiteralPath $legacyPath -PathType Leaf) {
        Remove-Item -LiteralPath $legacyPath
    }
}

$legacyCauldronPath = Join-Path $docsRoot 'Content\SubClasses\Alchemist.md'
if (Test-Path -LiteralPath $legacyCauldronPath -PathType Leaf) {
    Remove-Item -LiteralPath $legacyCauldronPath
}

$legacyFeatsPath = Join-Path $docsRoot 'Content\Feats\Feats.md'
$featsPath = Join-Path $docsRoot 'Feats\Feats.md'
if ((Test-Path -LiteralPath $legacyFeatsPath -PathType Leaf) -and
    -not (Test-Path -LiteralPath $featsPath -PathType Leaf)) {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $featsPath) | Out-Null
    Move-Item -LiteralPath $legacyFeatsPath -Destination $featsPath
}

$manifestPath = Join-Path $PSScriptRoot 'character-content-manifest.txt'
if (Test-Path -LiteralPath $manifestPath -PathType Leaf) {
    $docsRootPrefix = [System.IO.Path]::GetFullPath($docsRoot) + [System.IO.Path]::DirectorySeparatorChar
    foreach ($previousRelativePath in Get-Content -LiteralPath $manifestPath -Encoding UTF8) {
        if ([string]::IsNullOrWhiteSpace($previousRelativePath) -or $managedFileLookup.ContainsKey($previousRelativePath)) {
            continue
        }

        $previousPath = [System.IO.Path]::GetFullPath((Join-Path $docsRoot $previousRelativePath))
        if (-not $previousPath.StartsWith($docsRootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Invalid path in character content manifest: $previousRelativePath"
        }

        if (Test-Path -LiteralPath $previousPath -PathType Leaf) {
            Remove-Item -LiteralPath $previousPath
        }
    }
}

[System.IO.File]::WriteAllLines($manifestPath, [string[]]$managedFiles, $utf8NoBom)

$linkedFiles = @(
    @{
        Source = Join-Path $vaultRoot '08-Monster\Fiches\Displacer Cub.md'
        Destination = Join-Path $docsRoot '08-Monster\Fiches\Displacer Cub.md'
    },
    @{
        Source = Join-Path $vaultRoot '08-Monster\Fiches\Young Displacer Beast.md'
        Destination = Join-Path $docsRoot '08-Monster\Fiches\Young Displacer Beast.md'
    },
    @{
        Source = Join-Path $vaultRoot '08-Monster\Fiches\Displacer Beast.md'
        Destination = Join-Path $docsRoot '08-Monster\Fiches\Displacer Beast.md'
    },
    @{
        Source = Join-Path $vaultRoot '08-Monster\Fiches\Ancient Displacer Beast.md'
        Destination = Join-Path $docsRoot '08-Monster\Fiches\Ancient Displacer Beast.md'
    },
    @{
        Source = Join-Path $vaultRoot '08-Monster\Fiches\Mythic Displacer Beast.md'
        Destination = Join-Path $docsRoot '08-Monster\Fiches\Mythic Displacer Beast.md'
    },
    @{
        Source = Join-Path $vaultRoot '09-Other\Sandstorm.md'
        Destination = Join-Path $docsRoot '09-Other\Sandstorm.md'
    }
)

foreach ($file in $linkedFiles) {
    if (-not (Test-Path -LiteralPath $file.Source -PathType Leaf)) {
        throw "Source file not found: $($file.Source)"
    }

    $destinationParent = Split-Path -Parent $file.Destination
    New-Item -ItemType Directory -Force -Path $destinationParent | Out-Null
    Copy-Item -LiteralPath $file.Source -Destination $file.Destination -Force
}

$assets = @('rose.svg', 'anvil.svg', 'claw.svg', 'phoenix.svg')
foreach ($asset in $assets) {
    $sourcePath = Join-Path $vaultRoot ('Assets\' + $asset)
    $destinationPath = Join-Path $docsRoot ('Assets\' + $asset)

    if (-not (Test-Path -LiteralPath $sourcePath -PathType Leaf)) {
        throw "Source file not found: $sourcePath"
    }

    Copy-Item -LiteralPath $sourcePath -Destination $destinationPath -Force
}
