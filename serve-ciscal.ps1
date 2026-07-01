$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$listener = [System.Net.HttpListener]::new()
$listener.Prefixes.Add("http://127.0.0.1:5177/")
$listener.Start()

try {
  while ($listener.IsListening) {
    $context = $listener.GetContext()
    $requestPath = [Uri]::UnescapeDataString($context.Request.Url.AbsolutePath.TrimStart("/"))
    if ([string]::IsNullOrWhiteSpace($requestPath)) {
      $requestPath = "index.html"
    }

    $filePath = Join-Path $root $requestPath
    if ((Test-Path -LiteralPath $filePath -PathType Container)) {
      $filePath = Join-Path $filePath "index.html"
    }
    elseif (-not (Test-Path -LiteralPath $filePath) -and -not [IO.Path]::HasExtension($filePath)) {
      $filePath = Join-Path $filePath "index.html"
    }

    $resolvedRoot = [IO.Path]::GetFullPath($root)
    $resolvedFile = [IO.Path]::GetFullPath($filePath)
    if (-not $resolvedFile.StartsWith($resolvedRoot) -or -not (Test-Path -LiteralPath $resolvedFile -PathType Leaf)) {
      $context.Response.StatusCode = 404
      $bytes = [Text.Encoding]::UTF8.GetBytes("Not found")
    }
    else {
      $context.Response.StatusCode = 200
      $extension = [IO.Path]::GetExtension($resolvedFile).ToLowerInvariant()
      $context.Response.ContentType = switch ($extension) {
        ".html" { "text/html; charset=utf-8" }
        ".css" { "text/css; charset=utf-8" }
        ".js" { "application/javascript; charset=utf-8" }
        ".png" { "image/png" }
        ".jpg" { "image/jpeg" }
        ".jpeg" { "image/jpeg" }
        ".webp" { "image/webp" }
        default { "application/octet-stream" }
      }
      $bytes = [IO.File]::ReadAllBytes($resolvedFile)
    }

    $context.Response.ContentLength64 = $bytes.Length
    $context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $context.Response.OutputStream.Close()
  }
}
finally {
  $listener.Stop()
}
