Add-Type -Name K -Namespace W -MemberDefinition '[DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k);'
Add-Type -Name D -Namespace W -MemberDefinition '[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();'
[void][W.D]::SetProcessDPIAware()
$l = New-Object System.Net.HttpListener
$l.Prefixes.Add('http://localhost:5173/')
try { $l.Start() } catch { exit }
while ($l.IsListening) {
  $c = $l.GetContext()
  try {
    if ($c.Request.Url.AbsolutePath -eq '/tecla') {
      # só verifica Ctrl (17), Alt (18), Espaço (32) e P (80)
      $d = { param($k) [bool]([W.K]::GetAsyncKeyState($k) -band 0x8000) }
      $v = 0
      if ((& $d 17) -and (& $d 18)) { if (& $d 32) { $v = 1 } elseif (& $d 80) { $v = 2 } }
      $b = [Text.Encoding]::ASCII.GetBytes([string]$v)
      $c.Response.OutputStream.Write($b, 0, $b.Length)
      $c.Response.Close()
      continue
    }
    if ($c.Request.Url.AbsolutePath -in '/busca','/ler') {
      [Net.ServicePointManager]::SecurityProtocol = 'Tls12'
      $m = New-Object IO.MemoryStream
      $c.Request.InputStream.CopyTo($m)
      $wc = New-Object Net.WebClient
      $wc.Headers.Add('Content-Type', 'application/json')
      $wc.Headers.Add('X-Tavily-Access-Mode', 'keyless')
      try { $b = $wc.UploadData($(if ($c.Request.Url.AbsolutePath -eq '/ler') {'https://api.tavily.com/extract'} else {'https://api.tavily.com/search'}), $m.ToArray()) }
      catch { $c.Response.StatusCode = 502; $b = [byte[]]@() }
      $c.Response.ContentType = 'application/json; charset=utf-8'
      $c.Response.OutputStream.Write($b, 0, $b.Length)
      $c.Response.Close()
      continue
    }
    if ($c.Request.Url.AbsolutePath -eq '/bipe') {
      1..3 | ForEach-Object { [Console]::Beep(1200, 300); Start-Sleep -Milliseconds 150 }
      $c.Response.Close()
      continue
    }
    if ($c.Request.Url.AbsolutePath -eq '/print') {
      Add-Type -AssemblyName System.Windows.Forms, System.Drawing
      $a = [Windows.Forms.Screen]::PrimaryScreen.Bounds
      $full = New-Object Drawing.Bitmap $a.Width, $a.Height
      [Drawing.Graphics]::FromImage($full).CopyFromScreen($a.Location, [Drawing.Point]::Empty, $a.Size)
      $w = [Math]::Min(1280, $a.Width)
      $small = New-Object Drawing.Bitmap $full, $w, ([int]($a.Height * $w / $a.Width))
      $m = New-Object IO.MemoryStream
      $small.Save($m, [Drawing.Imaging.ImageFormat]::Jpeg)
      $full.Dispose(); $small.Dispose()
      $b = [Text.Encoding]::ASCII.GetBytes([Convert]::ToBase64String($m.ToArray()))
      $c.Response.ContentType = 'text/plain'
      $c.Response.OutputStream.Write($b, 0, $b.Length)
      $c.Response.Close()
      continue
    }
    if ($c.Request.Url.AbsolutePath -eq '/ok') { [Console]::Beep(880, 150); $c.Response.Close(); continue }
    if ($c.Request.Url.AbsolutePath -eq '/versao') {
      $b = [Text.Encoding]::ASCII.GetBytes('2')
      $c.Response.OutputStream.Write($b, 0, 1)
      $c.Response.Close()
      continue
    }
    $b = [IO.File]::ReadAllBytes((Join-Path $PSScriptRoot 'Iris.html'))
    $c.Response.ContentType = 'text/html; charset=utf-8'
    $c.Response.OutputStream.Write($b, 0, $b.Length)
    $c.Response.Close()
  } catch { try { $c.Response.StatusCode = 500; $c.Response.Close() } catch {} }
}
