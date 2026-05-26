# ShopEasy Data Analyst Local HTTP Server
$port = 8080
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")

# Stop any active listener if rerun in same console session
if ($null -ne $global:HttpListenerSession) {
    try { $global:HttpListenerSession.Stop() } catch {}
}
$global:HttpListenerSession = $listener

try {
    $listener.Start()
    Write-Output "=========================================================="
    Write-Output " ShopEasy Data Analyst Dashboard Local HTTP Server Started "
    Write-Output " URL: http://localhost:$port/ "
    Write-Output "=========================================================="
    Write-Output "Press Ctrl+C in this terminal block to close the server."

    while ($listener.IsListening) {
        $context = $listener.GetContext()
        $request = $context.Request
        $response = $context.Response
        
        $urlPath = $request.Url.LocalPath
        if ($urlPath -eq "/" -or $urlPath -eq "") {
            $urlPath = "/index.html"
        }
        
        # Construct absolute path in workspace
        $relPath = $urlPath.TrimStart('/')
        $filePath = Join-Path -Path $PSScriptRoot -ChildPath $relPath
        
        if (Test-Path $filePath -PathType Leaf) {
            $bytes = [System.IO.File]::ReadAllBytes($filePath)
            
            # Content Type header matches
            if ($filePath.EndsWith(".html")) {
                $response.ContentType = "text/html; charset=utf-8"
            } elseif ($filePath.EndsWith(".css")) {
                $response.ContentType = "text/css; charset=utf-8"
            } elseif ($filePath.EndsWith(".js")) {
                $response.ContentType = "application/javascript; charset=utf-8"
            } elseif ($filePath.EndsWith(".svg")) {
                $response.ContentType = "image/svg+xml"
            }
            
            $response.ContentLength64 = $bytes.Length
            $response.OutputStream.Write($bytes, 0, $bytes.Length)
        } else {
            $response.StatusCode = 404
            $errBytes = [System.Text.Encoding]::UTF8.GetBytes("404 Not Found: $urlPath")
            $response.OutputStream.Write($errBytes, 0, $errBytes.Length)
        }
        $response.OutputStream.Close()
    }
} catch {
    Write-Output "Shutting down listener..."
} finally {
    $listener.Stop()
}
