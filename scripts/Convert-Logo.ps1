param([string]$Source = (Join-Path $PSScriptRoot '..\assets\guild-logo-original.png'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$taskSource = [System.Drawing.Image]::FromFile((Resolve-Path -LiteralPath $Source).Path)
$taskBitmap = [System.Drawing.Bitmap]::new(1024, 1024, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$taskGraphics = [System.Drawing.Graphics]::FromImage($taskBitmap)
try {
    $taskGraphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
    $taskGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $taskGraphics.DrawImage($taskSource, [System.Drawing.Rectangle]::new(0,0,1024,1024))
    # WoW uses power-of-two textures. The UI restores the logo's original aspect
    # ratio. This is format conversion only, with the supplied alpha preserved.
    $taskData = $taskBitmap.LockBits([System.Drawing.Rectangle]::new(0,0,1024,1024),
        [System.Drawing.Imaging.ImageLockMode]::ReadOnly,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    try {
        $taskPixels = [byte[]]::new(1024*1024*4)
        [System.Runtime.InteropServices.Marshal]::Copy($taskData.Scan0,$taskPixels,0,$taskPixels.Length)
        $taskHeader = [byte[]]::new(18)
        $taskHeader[2]=2; $taskHeader[13]=4; $taskHeader[15]=4; $taskHeader[16]=32; $taskHeader[17]=40
        $taskOutput = Join-Path $PSScriptRoot '..\addon\SalonAddon\Media\GuildLogo.tga'
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $taskOutput) | Out-Null
        $taskStream = [System.IO.File]::Create($taskOutput)
        try { $taskStream.Write($taskHeader); $taskStream.Write($taskPixels) } finally { $taskStream.Dispose() }
        Write-Output 'GuildLogo.tga: 1024x1024, 32-bit BGRA, original alpha.'
    } finally { $taskBitmap.UnlockBits($taskData) }
    $taskIcon=[System.Drawing.Bitmap]::new(400,400,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $taskIconGraphics=[System.Drawing.Graphics]::FromImage($taskIcon)
    try {
        $taskIconGraphics.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $taskRatio=[math]::Min(400/$taskSource.Width,400/$taskSource.Height)
        $taskWidth=[int]($taskSource.Width*$taskRatio);$taskHeight=[int]($taskSource.Height*$taskRatio)
        $taskIconGraphics.DrawImage($taskSource,[System.Drawing.Rectangle]::new([int]((400-$taskWidth)/2),[int]((400-$taskHeight)/2),$taskWidth,$taskHeight))
        $taskIcon.Save((Join-Path $PSScriptRoot '..\distribution\curseforge-icon.png'),[System.Drawing.Imaging.ImageFormat]::Png)
    } finally { $taskIconGraphics.Dispose();$taskIcon.Dispose() }
} finally { $taskGraphics.Dispose(); $taskBitmap.Dispose(); $taskSource.Dispose() }
