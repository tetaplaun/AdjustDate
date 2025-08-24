# SetMediaFileDate PowerShell Script

A PowerShell script that automatically sets file creation and modification dates based on metadata extracted from media files using MediaInfo. Perfect for organizing photos and videos from smartphones that have embedded recording timestamps.

## Features

- Extracts recording date from media file metadata
- Supports video formats: MP4, AVI, MKV, MOV, WMV, FLV, WebM, M4V, MPG, MPEG, 3GP, MTS, M2TS
- Supports image formats: HEIC, JPG, JPEG
- Updates both creation time and last modified time
- Handles timezone-aware dates (e.g., from iPhone recordings)
- Interactive folder selection dialog (Windows)
- Dry-run mode for preview
- Recursive directory processing
- Detailed progress reporting

## Prerequisites

- **MediaInfo CLI** must be installed and accessible
  - Download from: https://mediaarea.net/en/MediaInfo/Download
  - Ensure `mediainfo.exe` is in your system PATH or specify path via parameter

## Installation

1. Clone or download the script to your local machine
2. Ensure MediaInfo CLI is installed
3. Run PowerShell with appropriate execution policy

## Usage

### Basic Usage

Run without parameters for interactive mode with folder selection dialog:
```powershell
.\SetMediaFileDate.ps1
```

### Command Line Parameters

```powershell
.\SetMediaFileDate.ps1 [-Path <string>] [-MediaInfoPath <string>] [-WhatIf] [-Recursive] [-NoGui] [-ShowDetails]
```

#### Parameters

- **`-Path`** (string): Path to the directory containing media files
  - Default: Current directory or folder browser dialog
  - Example: `-Path "D:\Media\2025-08-23"`

- **`-MediaInfoPath`** (string): Path to MediaInfo executable
  - Default: `"mediainfo.exe"` (assumes it's in PATH)
  - Example: `-MediaInfoPath "C:\Program Files\MediaInfo\mediainfo.exe"`

- **`-WhatIf`** (switch): Perform a dry run without making changes
  - Shows what changes would be made
  - Example: `-WhatIf`

- **`-Recursive`** (switch): Process subdirectories recursively
  - Example: `-Recursive`

- **`-NoGui`** (switch): Disable folder selection dialog
  - Uses current directory if no path specified
  - Example: `-NoGui`

- **`-ShowDetails`** (switch): Show detailed metadata parsing information
  - Useful for debugging
  - Example: `-ShowDetails`

### Examples

#### Process a specific folder with dry run
```powershell
.\SetMediaFileDate.ps1 -Path "D:\Photos\Vacation" -WhatIf
```

#### Process all media files recursively
```powershell
.\SetMediaFileDate.ps1 -Path "D:\Media" -Recursive
```

#### Process with detailed output for debugging
```powershell
.\SetMediaFileDate.ps1 -Path "D:\Media\Problem_Files" -ShowDetails -WhatIf
```

#### Process current directory without GUI prompts
```powershell
.\SetMediaFileDate.ps1 -NoGui
```

#### Use specific MediaInfo installation
```powershell
.\SetMediaFileDate.ps1 -Path "D:\Videos" -MediaInfoPath "C:\Tools\mediainfo.exe"
```

## Supported Date Fields

The script checks for dates in the following metadata fields (in order of priority):
1. Recorded_Date (primary field for most devices)
2. Encoded_Date
3. Tagged_Date
4. Mastered_Date
5. File_Created_Date
6. File_Created_Date_Local
7. com.apple.quicktime.creationdate (Apple devices)
8. creation_time

## Supported Date Formats

The script can parse various date formats including:
- `2025-08-23 21:13:03.850+02:00` (HEIC with milliseconds and timezone)
- `2025-08-23 12:55:46+02:00` (Standard with timezone)
- `2025-08-23 19:12:07 UTC` (UTC format)
- ISO 8601 formats
- Various regional formats (MM/dd/yyyy, dd/MM/yyyy, etc.)

## How It Works

1. Scans the specified directory for supported media files
2. Uses MediaInfo to extract metadata from each file
3. Parses the recording date from available metadata fields
4. Updates the Windows file system timestamps:
   - Creation Time
   - Last Write Time (Modified Date)
5. Reports success, skip, or error for each file

## Output

The script provides colored console output:
- 🟢 **[OK]** - Successfully processed
- 🟡 **[SKIP]** - No date found in metadata
- 🔴 **[ERROR]** - Failed to set date
- 🟣 **[WhatIf]** - Dry run mode (no changes made)

## Troubleshooting

### "MediaInfo not found" error
- Ensure MediaInfo CLI is installed
- Add MediaInfo to system PATH or use `-MediaInfoPath` parameter

### "No recorded date found in metadata"
- Run with `-ShowDetails` flag to see all metadata fields
- Use `mediainfo "filepath"` directly to inspect metadata
- Some files may not contain date metadata

### Permission errors
- Run PowerShell as Administrator if needed
- Ensure files are not read-only or in use

## Notes

- The script preserves the original file content - only timestamps are modified
- Timezone information is properly handled for international files
- Works particularly well with iPhone/Android photos and videos
- Original file access time is not modified

## License

This script is provided as-is for personal and commercial use.

## Author

PowerShell script for automated media file date correction based on embedded metadata.