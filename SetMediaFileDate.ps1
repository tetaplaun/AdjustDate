# PowerShell Script to Set Media File Creation Date from MediaInfo Recorded Date
# Requires MediaInfo CLI to be installed and in PATH

param(
    [Parameter(Mandatory=$false)]
    [string]$Path = "",
    
    [Parameter(Mandatory=$false)]
    [string]$MediaInfoPath = "mediainfo.exe",
    
    [Parameter(Mandatory=$false)]
    [switch]$WhatIf = $false,
    
    [Parameter(Mandatory=$false)]
    [switch]$Recursive = $false,
    
    [Parameter(Mandatory=$false)]
    [switch]$NoGui = $false,
    
    [Parameter(Mandatory=$false)]
    [switch]$ShowDetails = $false
)

# Function to show folder browser dialog
function Show-FolderBrowser {
    Add-Type -AssemblyName System.Windows.Forms
    
    $folderBrowser = New-Object System.Windows.Forms.FolderBrowserDialog
    $folderBrowser.Description = "Select the folder containing media files"
    $folderBrowser.ShowNewFolderButton = $false
    $folderBrowser.RootFolder = [System.Environment+SpecialFolder]::MyComputer
    
    # Set initial directory if possible
    if (Test-Path $pwd) {
        $folderBrowser.SelectedPath = $pwd
    }
    
    $result = $folderBrowser.ShowDialog()
    
    if ($result -eq [System.Windows.Forms.DialogResult]::OK) {
        return $folderBrowser.SelectedPath
    } else {
        return $null
    }
}

# If no path specified and not using NoGui flag, show folder browser
if (-not $Path -and -not $NoGui) {
    Write-Host "Opening folder selection dialog..." -ForegroundColor Cyan
    $Path = Show-FolderBrowser
    
    if (-not $Path) {
        Write-Host "No folder selected. Exiting." -ForegroundColor Yellow
        exit 0
    }
    
    Write-Host "Selected folder: $Path" -ForegroundColor Green
    Write-Host ""
    
    # Ask about recursive processing
    $recursiveChoice = Read-Host "Process subdirectories too? (Y/N) [Default: N]"
    if ($recursiveChoice -eq 'Y' -or $recursiveChoice -eq 'y') {
        $Recursive = $true
    }
    
    # Ask about dry run
    $dryRunChoice = Read-Host "Perform a dry run first? (Y/N) [Default: Y]"
    if ($dryRunChoice -ne 'N' -and $dryRunChoice -ne 'n') {
        $WhatIf = $true
    }
    
    Write-Host ""
} elseif (-not $Path) {
    # If NoGui is specified but no path given, use current directory
    $Path = "."
}

# Media file extensions to process
$mediaExtensions = @("*.mp4", "*.avi", "*.mkv", "*.mov", "*.wmv", "*.flv", "*.webm", "*.m4v", "*.mpg", "*.mpeg", "*.3gp", "*.mts", "*.m2ts", "*.heic", "*.jpg", "*.jpeg")

# Function to get recorded date from MediaInfo
function Get-MediaInfoDate {
    param(
        [string]$FilePath,
        [switch]$ShowDetails
    )
    
    try {
        # First, let's see ALL available date information if in debug mode
        if ($ShowDetails) {
            Write-Host "`n  Checking all metadata:" -ForegroundColor Cyan
            $allInfo = & $MediaInfoPath $FilePath 2>$null
            Write-Host "  Full MediaInfo output (date/time lines):" -ForegroundColor Gray
            $allInfo | Where-Object { $_ -match "date|time" -and $_ -ne "" } | ForEach-Object {
                Write-Host "    $_" -ForegroundColor DarkGray
            }
            
            # Also try the full general stream output
            Write-Host "`n  Trying full General stream:" -ForegroundColor Cyan
            $generalInfo = & $MediaInfoPath "--Inform=General" $FilePath 2>$null
            $generalInfo | Where-Object { $_ -ne "" } | ForEach-Object {
                Write-Host "    $_" -ForegroundColor DarkGray
            }
        }
        
        # Try different MediaInfo fields that might contain the recorded date
        # Added more fields for Apple devices
        $dateFields = @(
            "Recorded_Date",
            "Encoded_Date",
            "Tagged_Date", 
            "Mastered_Date",
            "File_Created_Date",
            "File_Created_Date_Local",
            "com.apple.quicktime.creationdate",
            "creation_time"
        )
        
        foreach ($field in $dateFields) {
            # Try with underscores (API format)
            $output = & $MediaInfoPath "--Inform=General;%$field%" $FilePath 2>$null
            
            if ($ShowDetails) {
                Write-Host "  Field '$field': '$output'" -ForegroundColor DarkYellow
            }
            
            if ($output -and $output.Trim() -ne "") {
                # Process the date string
                $dateString = $output.Trim()
                
                # Remove "UTC" prefix if present
                $dateString = $dateString -replace "^UTC\s*", ""
                
                # Try to parse the date
                $parsedDate = $null
                
                # Try different date formats (added more Apple-specific formats)
                $formats = @(
                    "yyyy-MM-dd HH:mm:ss.fffzzz",          # 2025-08-23 21:13:03.850+02:00 (HEIC)
                    "yyyy-MM-dd HH:mm:sszzz",              # 2025-08-23 12:55:46+02:00
                    "yyyy-MM-dd HH:mm:ssK",                # Handles timezone offsets
                    "yyyy-MM-dd HH:mm:ss",
                    "yyyy-MM-dd HH:mm:ss.fff",
                    "yyyy-MM-ddTHH:mm:ss",
                    "yyyy-MM-ddTHH:mm:ssZ",
                    "yyyy-MM-ddTHH:mm:ss.fffZ",
                    "yyyy/MM/dd HH:mm:ss",
                    "MM/dd/yyyy HH:mm:ss",
                    "dd/MM/yyyy HH:mm:ss",
                    "yyyy:MM:dd HH:mm:ss"
                )
                
                foreach ($format in $formats) {
                    try {
                        $parsedDate = [DateTime]::ParseExact($dateString, $format, [System.Globalization.CultureInfo]::InvariantCulture)
                        break
                    } catch {
                        continue
                    }
                }
                
                # If ParseExact didn't work, try with DateTimeOffset for timezone handling
                if (-not $parsedDate) {
                    try {
                        $dateTimeOffset = [DateTimeOffset]::Parse($dateString)
                        $parsedDate = $dateTimeOffset.DateTime
                    } catch {
                        # Continue to try regular DateTime.Parse
                    }
                }
                
                # If still no luck, try general Parse
                if (-not $parsedDate) {
                    try {
                        $parsedDate = [DateTime]::Parse($dateString)
                    } catch {
                        continue
                    }
                }
                
                if ($parsedDate) {
                    if ($ShowDetails) {
                        Write-Host "  Successfully parsed date from field '$field': $parsedDate" -ForegroundColor Green
                    }
                    return $parsedDate
                }
            }
        }
        
        # Alternative: Try without the percentage sign
        if ($ShowDetails) {
            Write-Host "`n  Trying alternative MediaInfo syntax:" -ForegroundColor Cyan
        }
        
        # Try getting raw output and parsing it
        $rawOutput = & $MediaInfoPath "--Output=General;Recorded date : %Recorded_Date%`r`nEncoded date : %Encoded_Date%`r`nTagged date : %Tagged_Date%" $FilePath 2>$null
        if ($ShowDetails) {
            Write-Host "  Raw output: $rawOutput" -ForegroundColor DarkGray
        }
        
        # Parse each line
        $lines = $rawOutput -split "`r`n|`n"
        foreach ($line in $lines) {
            if ($line -match ":\s*(.+)$") {
                $dateValue = $matches[1].Trim()
                if ($dateValue -and $dateValue -ne "%Recorded_Date%" -and $dateValue -ne "%Encoded_Date%" -and $dateValue -ne "%Tagged_Date%") {
                    if ($ShowDetails) {
                        Write-Host "  Found date value: '$dateValue'" -ForegroundColor DarkYellow
                    }
                    
                    # Try to parse this date
                    try {
                        # Remove timezone info if it's causing issues
                        $cleanDate = $dateValue -replace '\+\d{2}:\d{2}', ''
                        $parsedDate = [DateTime]::Parse($cleanDate)
                        if ($ShowDetails) {
                            Write-Host "  Parsed date: $parsedDate" -ForegroundColor Green
                        }
                        return $parsedDate
                    } catch {
                        if ($ShowDetails) {
                            Write-Host "  Failed to parse: $_" -ForegroundColor Red
                        }
                    }
                }
            }
        }
        
        # If no date found in General stream, try QuickTime stream for MOV files
        if ($FilePath -match "\.mov$|\.mp4$|\.m4v$") {
            if ($ShowDetails) {
                Write-Host "  Checking QuickTime/MPEG-4 specific metadata..." -ForegroundColor Cyan
            }
            
            # Try to get creation_time from the first video or audio stream
            $streams = @("Video", "Audio", "Other")
            foreach ($stream in $streams) {
                $creationTime = & $MediaInfoPath "--Inform=${stream};%creation_time%" $FilePath 2>$null
                if ($ShowDetails -and $creationTime) {
                    Write-Host "  $stream stream creation_time: $creationTime" -ForegroundColor DarkYellow
                }
                
                if ($creationTime -and $creationTime.Trim() -ne "") {
                    try {
                        $parsedDate = [DateTime]::Parse($creationTime.Trim())
                        if ($ShowDetails) {
                            Write-Host "  Successfully parsed date from $stream stream: $parsedDate" -ForegroundColor Green
                        }
                        return $parsedDate
                    } catch {
                        continue
                    }
                }
            }
        }
        
        return $null
    }
    catch {
        Write-Warning "Error reading MediaInfo for '$FilePath': $_"
        return $null
    }
}

# Check if MediaInfo is available
try {
    $null = & $MediaInfoPath --Version 2>$null
} catch {
    Write-Error "MediaInfo not found. Please ensure MediaInfo CLI is installed and in PATH, or specify the path with -MediaInfoPath parameter."
    exit 1
}

# Get media files
Write-Host "Searching for media files in: $Path" -ForegroundColor Cyan
$searchOption = if ($Recursive) { [System.IO.SearchOption]::AllDirectories } else { [System.IO.SearchOption]::TopDirectoryOnly }

$mediaFiles = @()
foreach ($ext in $mediaExtensions) {
    if ($Recursive) {
        $mediaFiles += Get-ChildItem -Path $Path -Filter $ext -Recurse -File
    } else {
        $mediaFiles += Get-ChildItem -Path $Path -Filter $ext -File
    }
}

if ($mediaFiles.Count -eq 0) {
    Write-Host "No media files found in the specified directory." -ForegroundColor Yellow
    exit 0
}

Write-Host "Found $($mediaFiles.Count) media file(s) to process." -ForegroundColor Green
Write-Host ""

$successCount = 0
$skipCount = 0
$errorCount = 0

foreach ($file in $mediaFiles) {
    Write-Host "Processing: $($file.Name)" -NoNewline
    
    # Get recorded date from MediaInfo
    $recordedDate = Get-MediaInfoDate -FilePath $file.FullName -ShowDetails:$ShowDetails
    
    if ($recordedDate) {
        $currentCreationTime = $file.CreationTime
        
        if ($WhatIf) {
            Write-Host " [WhatIf]" -ForegroundColor Magenta -NoNewline
            Write-Host " Would change creation date from $currentCreationTime to $recordedDate" -ForegroundColor Gray
        } else {
            try {
                # Set the creation time
                $file.CreationTime = $recordedDate
                
                # Also set LastWriteTime (modified date)
                $file.LastWriteTime = $recordedDate
                
                Write-Host " [OK]" -ForegroundColor Green -NoNewline
                Write-Host " Changed from $currentCreationTime to $recordedDate" -ForegroundColor Gray
                $successCount++
            } catch {
                Write-Host " [ERROR]" -ForegroundColor Red -NoNewline
                Write-Host " Failed to set date: $_" -ForegroundColor Red
                $errorCount++
            }
        }
    } else {
        Write-Host " [SKIP]" -ForegroundColor Yellow -NoNewline
        Write-Host " No recorded date found in metadata" -ForegroundColor Gray
        $skipCount++
        
        if ($ShowDetails) {
            Write-Host "  Tip: Run 'mediainfo `"$($file.FullName)`"' to see all available metadata" -ForegroundColor DarkGray
        }
    }
}

Write-Host ""
Write-Host "Summary:" -ForegroundColor Cyan
Write-Host "  Successfully processed: $successCount" -ForegroundColor Green
Write-Host "  Skipped (no date found): $skipCount" -ForegroundColor Yellow
Write-Host "  Errors: $errorCount" -ForegroundColor Red

if ($WhatIf) {
    Write-Host ""
    Write-Host "This was a dry run. Use without -WhatIf to apply changes." -ForegroundColor Magenta
    
    if (-not $NoGui -and -not $Path) {
        Write-Host ""
        $applyChoice = Read-Host "Would you like to apply these changes now? (Y/N)"
        if ($applyChoice -eq 'Y' -or $applyChoice -eq 'y') {
            Write-Host ""
            Write-Host "Applying changes..." -ForegroundColor Cyan
            Write-Host ""
            
            # Re-run the script without WhatIf
            & $MyInvocation.MyCommand.Path -Path $Path -MediaInfoPath $MediaInfoPath -Recursive:$Recursive -NoGui
        }
    }
}