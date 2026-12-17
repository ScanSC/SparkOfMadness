# Spark of Madness — Character Options

MkDocs site for the additional character creation options in the **Spark of Madness** campaign.

## Updating the content

Published character options are in `docs/Sous-classes/`, `docs/Races/`, and `docs/Armes/`. The sync script reads Markdown files from the matching `07-Character-Creation/Sous-classes/`, `Races/`, and `Armes/` folders in the vault. To copy them into the site, run this script in PowerShell:

```powershell
.\scripts\sync-character-content.ps1
```

Review the changes, then commit and push them to `main`. The `Publish documentation` GitHub Action will rebuild the site and publish the new version to the `gh-pages` branch.

For the first publication, configure GitHub Pages in the repository settings to publish from the `gh-pages` branch, using the `/ (root)` folder.

To add a character option, add a Markdown file to its matching folder under `07-Character-Creation/` and give it a supported `category` value: `Sous-classe / ...`, `Race`, or a weapon category ending in `Weapon`. The sync script copies it into the matching site folder and the site navigation is generated automatically.
