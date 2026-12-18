$port = 8090
$root = "D:\wedding"
$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $port)
$listener.Start()
Write-Output "Serving $root static files on http://0.0.0.0:$port"

$mimeMap = @{
    ".html" = "text/html; charset=utf-8"
    ".jpg"  = "image/jpeg"
    ".jpeg" = "image/jpeg"
    ".png"  = "image/png"
    ".webp" = "image/webp"
    ".css"  = "text/css; charset=utf-8"
    ".js"   = "application/javascript; charset=utf-8"
    ".mp4"  = "video/mp4"
    ".svg"  = "image/svg+xml"
}

while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
        $stream = $client.GetStream()
        $reader = New-Object System.IO.StreamReader($stream)
        $reqLine = $reader.ReadLine()
        while ($true) {
            $h = $reader.ReadLine()
            if ([string]::IsNullOrEmpty($h)) { break }
        }
        if ([string]::IsNullOrEmpty($reqLine)) { continue }
        $parts = $reqLine.Split(" ")
        $rawPath = if ($parts.Length -ge 2) { $parts[1] } else { "/" }
        $cleanPath = ($rawPath -split "\?")[0].TrimStart("/")
        if ([string]::IsNullOrEmpty($cleanPath)) { $cleanPath = "index.html" }
        $cleanPath = $cleanPath.Replace("/", "\")
        if ($cleanPath.Contains("..")) { continue }

        $fullPath = Join-Path $root $cleanPath
        if (Test-Path $fullPath -PathType Leaf) {
            $ext = [System.IO.Path]::GetExtension($fullPath).ToLower()
            $ct = if ($mimeMap.ContainsKey($ext)) { $mimeMap[$ext] } else { "application/octet-stream" }
            $cache = if ($ext -eq ".html") { "no-store" } else { "public, max-age=3600" }
            $bytes = [System.IO.File]::ReadAllBytes($fullPath)
            $hdr = "HTTP/1.1 200 OK`r`nContent-Type: $ct`r`nContent-Length: $($bytes.Length)`r`nCache-Control: $cache`r`nConnection: close`r`n`r`n"
            $hdrBytes = [System.Text.Encoding]::ASCII.GetBytes($hdr)
            $stream.Write($hdrBytes, 0, $hdrBytes.Length)
            $stream.Write($bytes, 0, $bytes.Length)
        } else {
            $nf = [System.Text.Encoding]::ASCII.GetBytes("Not Found")
            $hdr = "HTTP/1.1 404 Not Found`r`nContent-Length: $($nf.Length)`r`nConnection: close`r`n`r`n"
            $hdrBytes = [System.Text.Encoding]::ASCII.GetBytes($hdr)
            $stream.Write($hdrBytes, 0, $hdrBytes.Length)
            $stream.Write($nf, 0, $nf.Length)
        }
        $stream.Flush()
    } catch {
    } finally {
        $client.Close()
    }
}
