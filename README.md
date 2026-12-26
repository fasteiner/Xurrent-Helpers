# XurrentHelpers - A PowerShell module to automate your Xurrent environment

[![PowerShell Gallery Version](https://img.shields.io/powershellgallery/v/XurrentHelpers?label=PSGallery%20Version)](https://www.powershellgallery.com/packages/XurrentHelpers)
[![PowerShell Gallery Downloads](https://img.shields.io/powershellgallery/dt/XurrentHelpers?label=Downloads)](https://www.powershellgallery.com/packages/XurrentHelpers)
![Platform](https://img.shields.io/badge/Platform-Windows|Linux|MacOS-blue)
[![GitHub Issues](https://img.shields.io/github/issues/fasteiner/Xurrent-Helpers?label=Issues)](https://github.com/fasteiner/Xurrent-Helpers/issues)

[Xurrent](https://www.xurrent.com) (formerly 4me) is an enterprise IT Service Management platform designed for high-velocity service delivery across organizations and their service providers.

This PowerShell module provides cmdlets to automate Xurrent administration tasks, built and maintained by [techwork data GmbH](https://www.techwork.at).

For detailed API reference, see the [Xurrent API documentation](https://developer.xurrent.com).

## Functions

| Knowledge Articles                     | CSV Exports                             |
| -------------------------------------- | --------------------------------------- |
| ConvertTo-XurrentKnowledgeArticle      | ConvertTo-XurrentCrossEnvironmentImport |
| ConvertFrom-XurrentKnowledgeArticle    | ConvertTo-XurrentPseudonymized          |
| Export-XurrentKnowledgeArticle         | ConvertFrom-XurrentPseudonymized        |
| Import-XurrentKnowledgeArticle         |                                         |
| New-XurrentKnowledgeArticleCsvExample  |                                         |
| New-XurrentKnowledgeArticleTemplate    |                                         |

## Getting Started

```powershell
# PowerShellGet 2.x
Install-Module -Name XurrentHelpers -Repository PSGallery

# PowerShellGet 3.x
Install-PSResource -Name XurrentHelpers

Import-Module XurrentHelpers

# List all available cmdlets provided by the module
Get-Command -Module XurrentHelpers
```

## Knowledge Articles

The knowledge article cmdlets work in both directions: author articles in Markdown and bulk-import them into Xurrent, or export from Xurrent and convert back to Markdown files. The article `ID` is preserved through both conversions (as an `**ID:**` line in the Markdown and an `ID` column in the CSV), so a round-tripped article updates the existing Xurrent record instead of creating a duplicate.

### Create a new article template

```powershell
New-XurrentKnowledgeArticleTemplate -Name 'HowToResetPassword'
# Creates HowToResetPasswordKnowledgeArticle.md in the current directory
```

### Convert a single Markdown file to an import object

```powershell
Get-Item .\HowToResetPasswordKnowledgeArticle.md |
    ConvertTo-XurrentKnowledgeArticle -Service 'My Service' -ServiceInstances 'My Service Instance'
```

### Export a folder of articles to a Xurrent import CSV

```powershell
Export-XurrentKnowledgeArticle -Folder .\Articles -Service 'My Service' -ServiceInstances 'My Service Instance'
# Writes import-knowledge_articles.csv in the current directory
```

You can also store `SERVICE` and `SERVICE_INSTANCES` in a `.env` file in the working directory so you don't have to pass them each time:

```ini
SERVICE=techwork automator
SERVICE_INSTANCES=techwork automator for techwork
```

Several service instances go in single quotes, separated by commas, in the `.env` file as well as in the parameter:

```ini
SERVICE_INSTANCES='My Service for Customer A','My Service for Customer B'
```

```powershell
Export-XurrentKnowledgeArticle -Folder .\Articles
# Reads SERVICE / SERVICE_INSTANCES from .env automatically
```

You can also pipe pre-built article objects (from `ConvertTo-XurrentKnowledgeArticle`) straight into the export, which is handy when you want to filter or adjust them first:

```powershell
Get-ChildItem -Recurse -Filter '*KnowledgeArticle.md' |
    ConvertTo-XurrentKnowledgeArticle -Service 'My Service' -ServiceInstances 'My Service Instance' |
    Export-XurrentKnowledgeArticle -OutputPath .\out.csv
```

### Import a Xurrent CSV export back to Markdown files

```powershell
Import-XurrentKnowledgeArticle -CsvPath .\export-knowledge_articles.csv -OutputFolder .\Articles
# Writes one *KnowledgeArticle.md file per row into .\Articles
```

An article linked to several service instances lists them below the metadata line, and the export writes all of them back:

```markdown
**Service Instances:**
- My Service for Customer A
- My Service for Customer B
```

### Convert a single CSV row to a Markdown file

```powershell
Import-Csv .\export-knowledge_articles.csv |
    ConvertFrom-XurrentKnowledgeArticle -Path .\Articles
```

### Update existing articles (round-trip by ID)

Because the article `ID` survives the round-trip, you can pull existing articles out of Xurrent, edit them as Markdown, and push them back as updates rather than new records:

```powershell
# 1. Export from Xurrent, then convert the CSV to editable Markdown (the **ID:** line is filled in)
Import-XurrentKnowledgeArticle -CsvPath .\export-knowledge_articles.csv -OutputFolder .\Articles

# 2. Edit the *KnowledgeArticle.md files — leave the **ID:** line intact

# 3. Convert back to an import CSV; the ID is carried through so Xurrent updates the existing articles
Export-XurrentKnowledgeArticle -Folder .\Articles
```

> New articles authored from `New-XurrentKnowledgeArticleTemplate` have an empty `**ID:**` line and are imported as new records.

### Generate an example CSV

```powershell
New-XurrentKnowledgeArticleCsvExample
# Creates example-knowledge_articles.csv in the current directory

New-XurrentKnowledgeArticleCsvExample -OutputPath C:\Temp\example.csv
```

## CSV Exports

### Import records from one environment into another

A Xurrent import row that carries an `ID` updates the record with that ID in the target environment. To copy records from one environment into another (for example from QA to Production), move the ID into `Source ID` first: the import then creates new records, and the original ID stays traceable.

```powershell
# Convert every CSV downloaded to the Downloads folder within the last hour
ConvertTo-XurrentCrossEnvironmentImport

# Preview the last three hours without changing any file
ConvertTo-XurrentCrossEnvironmentImport -LastHours 3 -WhatIf

# Convert specific files, by name in -Folder or piped from Get-ChildItem
ConvertTo-XurrentCrossEnvironmentImport -Path slas-1.csv, teams-1.csv -Folder .\Exports
Get-ChildItem .\Exports -Filter '*.csv' | ConvertTo-XurrentCrossEnvironmentImport
```

Rows without an `ID` stay untouched, so running the cmdlet twice is safe. The files are overwritten in place as UTF-8 without BOM; column order and multi-line values (such as the HTML of UI extensions) stay unchanged.

### Pseudonymize exports for analysis

Analysis scripts often only need the shape of the data, not real names, e-mail addresses or IPs. `ConvertTo-XurrentPseudonymized` replaces the values of the columns you name with consistent placeholders and keeps the real values in a local mapping file; `ConvertFrom-XurrentPseudonymized` translates the results back.

```powershell
# Writes requests.pseudonymized.csv and pseudonymization.mapping.csv next to requests.csv
ConvertTo-XurrentPseudonymized -Path .\requests.csv -ColumnType @{
    'Requested by'       = 'Name'    # Person-001
    'Requested for'      = 'Name'
    'Requested by email' = 'Email'   # user001@example.invalid
    'IP address'         = 'IP'      # 198.18.0.1
} -Column 'Organization'             # Text-001

# Several exports share one mapping, so the same person gets the same placeholder everywhere
Get-ChildItem .\Exports -Filter '*.csv' |
    ConvertTo-XurrentPseudonymized -ColumnType @{ 'Requested by' = 'Name' } -MappingPath ..\Local\exports.mapping.csv

# Translate an analysis result back: files are written as <name>.restored.<ext>, text is returned
ConvertFrom-XurrentPseudonymized -Path .\analysis.md -MappingPath .\pseudonymization.mapping.csv
Get-Content .\summary.txt | ConvertFrom-XurrentPseudonymized -MappingPath .\pseudonymization.mapping.csv
```

- The same value always gets the same placeholder, across columns, files and runs with the same mapping file. An existing mapping is extended, never overwritten.
- The original export is never changed. Column order, the other columns and multi-line values stay as they are; free text in other columns is **not** scanned for personal data.
- Check `Status` in the output. `Skipped`: nothing was written, `Reason` says why, for example because none of the columns was found. `PartlyPseudonymized`: the columns in `MissingColumns` were not found, so the file may still contain real values.
- Files saved by Excel with German regional settings are separated by semicolons: pass `-Delimiter ';'` to both cmdlets. Save them as `CSV UTF-8`: a file in another encoding is skipped, because umlauts would be lost.
- A second run over the same folder skips the `*.pseudonymized.csv` files of the first one.
- The real values in the mapping file are encrypted: only the Windows account that wrote it can read it, on the same computer. Restore results there, and keep the original exports: on a new computer, or after the account is recreated, the mapping can no longer be read.
- Linux and macOS cannot encrypt the mapping, so the cmdlet stops there without writing anything. `-AllowUnprotectedMapping` writes it in clear text instead.
- A mapping in clear text from an earlier version can still be read; on Windows, the next pseudonymization writes it back encrypted.
- Keep the mapping local and out of every repository; its default name ends in `.mapping.csv`, which this repository's `.gitignore` excludes.
