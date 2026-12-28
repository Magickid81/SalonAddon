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
        # Nearly all interior alpha values in the source are 250–253. Make
        # the solid interior fully opaque while retaining the transparent edge.
        for ($i=3; $i -lt $taskPixels.Length; $i+=4) {
            if ($taskPixels[$i] -ge 240) { $taskPixels[$i]=255 }
        }
        $taskHeader = [byte[]]::new(18)
        $taskHeader[2]=2; $taskHeader[13]=4; $taskHeader[15]=4; $taskHeader[16]=32; $taskHeader[17]=40
        $taskOutput = Join-Path $PSScriptRoot '..\addon\SalonAddon\Media\GuildLogo.tga'
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $taskOutput) | Out-Null
        $taskStream = [System.IO.File]::Create($taskOutput)
        try { $taskStream.Write($taskHeader); $taskStream.Write($taskPixels) } finally { $taskStream.Dispose() }
        Write-Output 'GuildLogo.tga: 1024x1024, 32-bit BGRA, original alpha.'
    } finally { $taskBitmap.UnlockBits($taskData) }
    # A tight crop keeps the original central rose readable at small sizes.
    # Composite onto the same dark blue used in the addon to avoid alpha
    # artifacts in the minimap and header texture.
    $small=[System.Drawing.Bitmap]::new(128,128,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $smallGraphics=[System.Drawing.Graphics]::FromImage($small)
    try {
        $smallGraphics.Clear([System.Drawing.Color]::FromArgb(255,7,17,31))
        $smallGraphics.InterpolationMode=[System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $cropSize=[int]($taskSource.Width*0.52)
        $cropX=[int](($taskSource.Width-$cropSize)/2)
        $cropY=[int]($taskSource.Height*0.24)
        $crop=[System.Drawing.Rectangle]::new($cropX,$cropY,$cropSize,$cropSize)
        $smallGraphics.DrawImage($taskSource,[System.Drawing.Rectangle]::new(0,0,128,128),$crop,[System.Drawing.GraphicsUnit]::Pixel)
        $smallData=$small.LockBits([System.Drawing.Rectangle]::new(0,0,128,128),[System.Drawing.Imaging.ImageLockMode]::ReadOnly,[System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        try {
            $smallPixels=[byte[]]::new(128*128*4)
            [System.Runtime.InteropServices.Marshal]::Copy($smallData.Scan0,$smallPixels,0,$smallPixels.Length)
            for ($i=3; $i -lt $smallPixels.Length; $i+=4) { $smallPixels[$i]=255 }
            $smallHeader=[byte[]]::new(18);$smallHeader[2]=2;$smallHeader[12]=128;$smallHeader[14]=128;$smallHeader[16]=32;$smallHeader[17]=40
            $out=Join-Path $PSScriptRoot '..\addon\SalonAddon\Media\RoseIcon.tga'
            $stream=[IO.File]::Create($out)
            try { $stream.Write($smallHeader);$stream.Write($smallPixels) } finally { $stream.Dispose() }
        } finally { $small.UnlockBits($smallData) }
        $previewPath=Join-Path $PSScriptRoot '..\artifacts\RoseIcon-preview.png'
        $small.Save($previewPath,[System.Drawing.Imaging.ImageFormat]::Png)
    } finally { $smallGraphics.Dispose();$small.Dispose() }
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
