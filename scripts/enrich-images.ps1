param(
  [Parameter(Mandatory = $true)] [string]$Path
)
$client = New-Object System.Net.WebClient
$client.Headers["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/120 Safari/537.36"
$client.Encoding = [Text.Encoding]::UTF8
$data = Get-Content $Path -Raw -Encoding UTF8 | ConvertFrom-Json
$list = if ($data -is [array]) { $data } else { $data.items }
$found = 0
foreach ($item in $list) {
  if ($item.image) { continue }
  try {
    $html = $client.DownloadString($item.link)
    $m = [regex]::Match($html, '<meta[^>]+(?:property|name)="(?:og:image|twitter:image)"[^>]+content="([^"]+)"')
    if (-not $m.Success) {
      $m = [regex]::Match($html, '<meta[^>]+content="([^"]+)"[^>]+(?:property|name)="(?:og:image|twitter:image)"')
    }
    if ($m.Success) {
      $item.image = [System.Net.WebUtility]::HtmlDecode($m.Groups[1].Value)
      $found++
    }
  } catch {
    Write-Output ("skip|" + $item.link)
  }
}
$json = $data | ConvertTo-Json -Depth 6
[IO.File]::WriteAllText((Resolve-Path $Path), $json, (New-Object Text.UTF8Encoding($false)))
Write-Output ("images added: " + $found + " of " + $list.Count)
