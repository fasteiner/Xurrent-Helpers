# Changelog for XurrentHelpers

The format is based on and uses the types of changes according to [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed

- `ConvertTo-XurrentKnowledgeArticle` / `Export-XurrentKnowledgeArticle -Folder`: An article linked to several service instances kept only the first one, so importing the CSV into Xurrent removed the others. All instances are now read and written to the `Service Instances` column separated by line breaks, as in the Xurrent export. Markdown files written by earlier versions (one instance per line) are read as well. Closes #20.

### Changed

- `ConvertFrom-XurrentKnowledgeArticle` / `Import-XurrentKnowledgeArticle`: Several service instances are written as a Markdown list below `**Service Instances:**`. A single one stays on the line.
- `ConvertTo-XurrentKnowledgeArticle` / `Export-XurrentKnowledgeArticle`: `-ServiceInstances` accepts several names, and so does the `.env` file: `SERVICE_INSTANCES='name A','name B'`. A value that cannot be read gives a warning instead of being ignored silently.

## [0.9.0] - 2026-12-26

### Added

- `ConvertTo-XurrentPseudonymized`: Replaces the values of selected columns in Xurrent CSV exports with consistent placeholders, so the data can be analysed and shared without real names, e-mail addresses or IP addresses. `-ColumnType` chooses the format per column (`Name` = `Person-001`, `Email` = `user001@example.invalid`, `IP` = `198.18.0.1` from the benchmarking range 198.18.0.0/15, `Text` = `Text-001`, the default for columns named only in `-Column`). The same value gets the same placeholder in every column, in every file of a call (`-Path`, also from the pipeline) and across calls that share a mapping file. The pseudonymized CSV goes to a new file (default `<name>.pseudonymized.csv`, the original stays untouched) with column order, other values and multi-line fields unchanged. The mapping (`Placeholder`, `Type`, `EncryptedValue`) goes to a separate CSV (default `pseudonymization.mapping.csv` next to the output); an existing mapping is extended, never overwritten, and is saved before the first output file. The real values in it are encrypted (DPAPI), so only the Windows account that wrote the mapping can read it, on the same computer. Linux and macOS cannot encrypt it: there nothing is written unless `-AllowUnprotectedMapping` is set. A mapping in clear text can be read and is written back encrypted on Windows. A file with none of the named columns is skipped and nothing is written for it; when only some are missing, the status is `PartlyPseudonymized` and `MissingColumns` names them. `-Delimiter` reads files separated by semicolons. Files that are not UTF-8 and files named `*.pseudonymized.csv` are skipped with the reason. Two inputs that would be written to the same output file are refused before anything is written. Supports `-WhatIf` / `-Confirm`; all files are UTF-8 without BOM. Closes #18.
- `ConvertFrom-XurrentPseudonymized`: Replaces the placeholders from a mapping file with the real values again, in files (`-Path`, default `<name>.restored.<ext>`) or strings (`-Text`, also from the pipeline, e.g. `Get-Content`). CSV files are restored field by field, so values with commas, quotes or line breaks give back the original export; other files are restored as text with their line endings unchanged. Placeholders only match as a whole (`Person-001` not inside `Person-0010`), and a restored value is never replaced again. A mapping of another account or computer is rejected with a clear error, and nothing is restored. A file without any placeholder of the mapping gives a warning.
- `.gitignore`: `*.mapping.csv` and `*.mapping.csv.tmp`, because pseudonymization mappings contain the real values.

## [0.8.0] - 2026-10-23

### Added

- `ConvertTo-XurrentCrossEnvironmentImport`: Prepares Xurrent CSV exports from one environment (e.g. QA) for import into another (e.g. Production). For every row with an `ID`, the value is moved to `Source ID` and `ID` is emptied, so the import creates new records instead of updating the records with that ID, and the original ID stays traceable. Rows without an `ID` stay untouched, so a second run keeps the `Source ID`; a different existing `Source ID` is overwritten with a warning. Files are selected by name (`-Path`, also from the pipeline) or by download time (`-LastHours` in `-Folder`, by default the last hour in the Downloads folder) and overwritten in place as UTF-8 without BOM, with column order and multi-line values unchanged. Supports `-WhatIf` / `-Confirm` and returns one object per file with `File`, `Moved` and `Status`. Closes #16.

## [0.7.1] - 2026-09-13

### Fixed

- `Export-XurrentKnowledgeArticle`: The "No Service Instances specified" warning was emitted whenever the `-ServiceInstances` parameter / `SERVICE_INSTANCES` `.env` fallback was empty, even when the Markdown files supplied their own `**Service Instances:**` metadata. The warning is now emitted per article, only when an article's effective Service Instances value is still empty after considering the Markdown metadata and the fallbacks, and it now includes the article's Subject to make correction easier. The `-InputObject` passthrough path still never warns. Closes #14.

### Changed

- `New-XurrentKnowledgeArticleTemplate`: The generated template now includes the `**ID:**`, `**Service:**`, and `**Service Instances:**` metadata lines understood by `ConvertTo-XurrentKnowledgeArticle`, matching the layout produced by `ConvertFrom-XurrentKnowledgeArticle`. The lines are emitted empty on purpose so that `-Service` / `-ServiceInstances` / `.env` fallbacks continue to apply (and the missing-instance warning still fires) until real values are filled in. The help examples now use the correct cmdlet name.
- Devcontainer: The GitHub CLI (`gh`) is now installed via the `github-cli` devcontainer feature.

## [0.7.0] - 2026-07-17

### Changed

- `Export-XurrentKnowledgeArticle`: `-ServiceInstances` is now fully optional. When omitted and not present in the `.env` file, the parameter defaults to an empty string without prompting interactively. The Xurrent API does not require a service instance value.
- `ConvertTo-XurrentKnowledgeArticle`: `-ServiceInstances` is now optional (defaults to an empty string). The Xurrent API does not require a service instance value.
- `Export-XurrentKnowledgeArticle`: Now writes a warning when one or more exported article rows have an empty `Service Instances` value (after considering per-file metadata and fallbacks), explaining that those article(s) will be visible to every specialist covered for the service rather than scoped to one specific instance.

## [0.6.0] - 2026-07-17

### Fixed

- `ConvertTo-XurrentKnowledgeArticle`: An empty `**ID:**` line (present but without a value) was incorrectly captured by the extraction regex, causing subsequent metadata lines (`**Service:**`, `**Service Instances:**`) to be pulled into the ID field and corrupting the exported CSV payload. The same cross-line greediness bug affected the `**Service:**`, `**Service Instances:**`, and `**Keywords:**` patterns. All four regexes now use `[ \t]*` (horizontal whitespace only) instead of `\s*`, preventing them from crossing line boundaries when a metadata value is empty. Closes #11.

## [0.4.3] - 2026-06-24

### Added

- `ConvertFrom-XurrentKnowledgeArticle`: Writes `Service` and `Service Instances` values from CSV rows as `**Service:**` and `**Service Instances:**` metadata lines in generated Markdown files.
- `ConvertTo-XurrentKnowledgeArticle`: Parses `**Service:**` and `**Service Instances:**` metadata lines and prefers them over `-Service` / `-ServiceInstances` parameter values when creating CSV export objects.

## [0.4.2] - 2026-06-19

### Fixed

- `Export-XurrentKnowledgeArticle` and `New-XurrentKnowledgeArticleCsvExample`: The CSV is now written as UTF-8 **without** a byte-order mark (BOM) on every supported PowerShell version. Previously the file was written with a BOM (`utf8BOM` on PowerShell 7+, and the BOM-emitting `UTF8` encoding on Windows PowerShell 5.1), which caused Xurrent to reject the import with "Illegal quoting in line 1".

## [0.4.1] - 2026-06-18

### Fixed

- `Export-XurrentKnowledgeArticle`: When `-OutputPath` is a directory (or ends with a directory separator), the default file name `import-knowledge_articles.csv` is now appended automatically instead of failing to write a file.

## [0.4.0] - 2026-06-17

### Added

- `ConvertFrom-XurrentKnowledgeArticle`: Writes the article `ID` from the CSV row as an `**ID:**` line in the generated Markdown file, enabling round-trip editing of existing articles.
- `ConvertTo-XurrentKnowledgeArticle`: Parses the `**ID:**` line from Markdown files and populates the `ID` column in the exported CSV, so existing articles can be updated by ID.

## [0.3.0] - 2026-06-01

### Added

- `ConvertFrom-XurrentKnowledgeArticle`: Converts a PSCustomObject in the Xurrent / 4me bulk-import CSV schema (e.g. a row from `Import-Csv`) into a `*KnowledgeArticle.md` file. Accepts pipeline input for batch processing. Invalid filename characters in Subject are replaced with hyphens.
- `Import-XurrentKnowledgeArticle`: Reads a Xurrent knowledge article CSV export and writes one `*KnowledgeArticle.md` file per row to a specified output folder. Supports `-WhatIf` via propagation to `ConvertFrom-XurrentKnowledgeArticle`.

## [0.2.0] - 2026-06-01

### Added

- `ConvertTo-XurrentKnowledgeArticle`: Converts a `*XurrentKnowledgeArticle.md` file into a `PSCustomObject` matching the Xurrent / 4me bulk-import CSV schema. Extracts Subject (first H1 heading), Description and Instructions (named `##` sections), and Keywords (`**Keywords:**` line). Accepts pipeline input.
- `Export-XurrentKnowledgeArticle`: Scans a folder recursively for `*XurrentKnowledgeArticle.md` files and writes a Xurrent-compatible import CSV. Supports `.env` file for `SERVICE` and `SERVICE_INSTANCES` defaults and falls back to interactive prompts when values are not provided.
- `New-XurrentKnowledgeArticleTemplate`: Creates a `*XurrentKnowledgeArticle.md` template file with the correct H1, Keywords, Description, and Instructions sections ready to fill in.
- `New-XurrentKnowledgeArticleCsvExample`: Creates an example CSV pre-filled with one illustrative row in the Xurrent / 4me knowledge article bulk-import column format.
- Added unit tests for the private `Get-Section` helper function.

### Fixed

- Replaced `ForEach-Object` with `foreach` in `Export-XurrentKnowledgeArticle` to resolve a false-positive PSScriptAnalyzer warning about unused variable assignments.
