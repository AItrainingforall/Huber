# Render the recorded Huber frame tree for offline QA. Run on Windows from
# PowerShell with -InputJson view.json -OutputPng view.png.
param(
    [Parameter(Mandatory)][string] $InputJson,
    [Parameter(Mandatory)][string] $OutputPng,
    [int] $Columns = 1
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$media = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\Huber\Media')).Path
$nodes = Get-Content -LiteralPath $InputJson -Raw -Encoding UTF8 | ConvertFrom-Json
$output = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputPng)

# GDI+ has no TGA decoder. Huber uses 32-bit BGRA images, either uncompressed
# or RLE, with a bottom-left origin. Decode each source texture only once.
if (-not ('HuberQaTga' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.IO;
public sealed class HuberQaTga {
    public readonly int Width, Height;
    public readonly byte[] Pixels;
    public HuberQaTga(string path) {
        using (var r = new BinaryReader(File.OpenRead(path))) {
            byte[] h = r.ReadBytes(18);
            if (h.Length != 18 || h[1] != 0 || (h[2] != 2 && h[2] != 10) || h[16] != 32)
                throw new InvalidDataException("Expected a true-color 32-bit TGA: " + path);
            Width = BitConverter.ToUInt16(h, 12);
            Height = BitConverter.ToUInt16(h, 14);
            r.BaseStream.Position += h[0];
            int count = checked(Width * Height);
            Pixels = new byte[checked(count * 4)];
            for (int i = 0; i < count; ) {
                int header = h[2] == 10 ? r.ReadByte() : 0;
                int length = (header & 127) + 1;
                if (length > count - i) throw new InvalidDataException("Invalid TGA packet");
                uint pixel = 0;
                for (int j = 0; j < length; j++, i++) {
                    if (j == 0 || header < 128) pixel = r.ReadUInt32();
                    int x = i % Width, y = i / Width;
                    if ((h[17] & 32) == 0) y = Height - 1 - y;
                    if ((h[17] & 16) != 0) x = Width - 1 - x;
                    int offset = (y * Width + x) * 4;
                    for (int c = 0; c < 4; c++) Pixels[offset+c] = (byte)(pixel >> (8*c));
                }
            }
        }
    }
}
'@
}

function Read-HuberTexture([string] $Texture) {
    $name = [IO.Path]::GetFileNameWithoutExtension($Texture)
    if (!$textures.ContainsKey($name)) {
        $data = [HuberQaTga]::new((Join-Path $media "$name.tga"))
        $bitmap = [Drawing.Bitmap]::new($data.Width, $data.Height, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $box = [Drawing.Rectangle]::new(0, 0, $data.Width, $data.Height)
        $bits = $bitmap.LockBits($box, [Drawing.Imaging.ImageLockMode]::WriteOnly, $bitmap.PixelFormat)
        try { [Runtime.InteropServices.Marshal]::Copy($data.Pixels, 0, $bits.Scan0, $data.Pixels.Length) }
        finally { $bitmap.UnlockBits($bits) }
        $textures[$name] = $bitmap
    }
    return $textures[$name]
}

function Get-HuberFont([string] $Path, [single] $Size) {
    if ($Size -le 0) { $Size = 12 }
    $key = "$Path|$Size"
    if (!$fonts.ContainsKey($key)) {
        $family = if ($Path -match 'Medium') { $families['Inter Medium'] } else { $families['Inter'] }
        $style = if ($Path -match 'Bold') { [Drawing.FontStyle]::Bold } else { [Drawing.FontStyle]::Regular }
        $fonts[$key] = [Drawing.Font]::new($family, 2*$Size, $style, [Drawing.GraphicsUnit]::Pixel)
    }
    return $fonts[$key]
}

$canvas = [Drawing.Bitmap]::new((800*$Columns),1360)
$g = [Drawing.Graphics]::FromImage($canvas)
$faces = [Drawing.Text.PrivateFontCollection]::new()
$format = [Drawing.StringFormat]::GenericTypographic
$attributes = [Drawing.Imaging.ImageAttributes]::new()
$fonts, $families, $textures = @{}, @{}, @{}
try {
    foreach ($weight in 'Regular','Medium','Bold') {
        $faces.AddFontFile((Join-Path $media "fonts\Inter-$weight.ttf"))
    }
    foreach ($family in $faces.Families) { $families[$family.Name] = $family }
    $g.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Half
    $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $attributes.SetWrapMode([Drawing.Drawing2D.WrapMode]::TileFlipXY)
    $format.LineAlignment = [Drawing.StringAlignment]::Center
    foreach ($node in $nodes) {
        $x, $y, $w, $h = (2*$node.x), (2*$node.y), (2*$node.w), (2*$node.h)
        if ($w -le 0 -or $h -le 0) { continue }
        $rgba = @(1.0,1.0,1.0,1.0)
        for ($k = 0; $k -lt $node.color.Count -and $k -lt 4; $k++) {
            $rgba[$k] = [math]::Min(1.0,[math]::Max(0.0,[double]$node.color[$k]))
        }
        $r, $green, $b, $a = $rgba
        if ($a -eq 0) { continue }
        if ($node.kind -eq 'Texture' -and $node.texture) {
            $image = Read-HuberTexture $node.texture
            $u0,$u1,$v0,$v1 = 0,1,0,1
            if ($node.coords.Count -eq 4) { $u0,$u1,$v0,$v1 = $node.coords }
            $src = [Drawing.RectangleF]::new($u0*$image.Width,$v0*$image.Height,
                ($u1-$u0)*$image.Width,($v1-$v0)*$image.Height)
            $points = [Drawing.PointF[]]@(
                [Drawing.PointF]::new($x,$y), [Drawing.PointF]::new($x+$w,$y), [Drawing.PointF]::new($x,$y+$h)
            )
            $tint = [Drawing.Imaging.ColorMatrix]::new()
            $tint.Matrix00 = $r
            $tint.Matrix11 = $green
            $tint.Matrix22 = $b
            $tint.Matrix33 = $a
            $attributes.SetColorMatrix($tint)
            $g.DrawImage($image,$points,$src,[Drawing.GraphicsUnit]::Pixel,$attributes)
            continue
        }

        $brush = [Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(255*$a,255*$r,255*$green,255*$b))
        try {
            if ($node.kind -eq 'Texture') {
                $g.FillRectangle($brush,[Drawing.RectangleF]::new($x,$y,$w,$h))
            } elseif ($node.kind -eq 'FontString' -and $node.text) {
                $font = Get-HuberFont $node.font $node.fontSize
                switch ($node.justifyH) {
                    'LEFT'  { $format.Alignment='Near' }
                    'RIGHT' { $format.Alignment='Far'; $x += $w }
                    default { $format.Alignment='Center'; $x += $w/2 }
                }
                $line = $node.text -creplace '\|c[\dA-Fa-f]{8}|\|r',''
                # Make overflow visible for QA.
                $g.DrawString($line,$font,$brush,[Drawing.PointF]::new($x,$y+$h/2),$format)
            }
        } finally { $brush.Dispose() }
    }
    $canvas.Save($output,[Drawing.Imaging.ImageFormat]::Png)
} finally {
    foreach ($obj in @($textures.Values) + @($fonts.Values) + @($families.Values)) { $obj.Dispose() }
    $attributes.Dispose()
    $format.Dispose()
    $faces.Dispose()
    $g.Dispose()
    $canvas.Dispose()
}
