$ErrorActionPreference = "Continue"
$root = Split-Path -Parent $PSScriptRoot
$feeds = @(
  @{ topic = "Политика"; source = "BBC Русская служба"; url = "https://feeds.bbci.co.uk/russian/rss.xml" },
  @{ topic = "Политика"; source = "DW"; url = "https://rss.dw.com/rdf/rss-ru-all" },
  @{ topic = "Политика"; source = "Meduza"; url = "https://meduza.io/rss/all" },
  @{ topic = "Компьютерные игры"; source = "7 Days to Die (Steam)"; url = "https://store.steampowered.com/feeds/news/app/251570/" },
  @{ topic = "Компьютерные игры"; source = "Marvel Rivals (Steam)"; url = "https://store.steampowered.com/feeds/news/app/2767030/" },
  @{ topic = "Компьютерные игры"; source = "Project Zomboid (Steam)"; url = "https://store.steampowered.com/feeds/news/app/108600/" },
  @{ topic = "Финансы и бизнес"; source = "РБК"; url = "https://rssexport.rbc.ru/rbcnews/news/30/full.rss" },
  @{ topic = "Финансы и бизнес"; source = "Ведомости"; url = "https://www.vedomosti.ru/rss/news" },
  @{ topic = "Финансы и бизнес"; source = "BBC Business"; url = "https://www.bbc.com/news/business/rss.xml" },
  @{ topic = "Мир"; source = "BBC World"; url = "https://feeds.bbci.co.uk/news/world/rss.xml" },
  @{ topic = "Мир"; source = "NPR"; url = "https://feeds.npr.org/1001/rss.xml" },
  @{ topic = "Технологии и ИИ"; source = "Хабр"; url = "https://habr.com/ru/rss/all/all/" },
  @{ topic = "Наука и космос"; source = "NASA"; url = "https://www.nasa.gov/feed/" },
  @{ topic = "Спорт"; source = "BBC Sport F1"; url = "https://feeds.bbci.co.uk/sport/formula1/rss.xml" }
)

$client = New-Object System.Net.WebClient
$client.Headers["User-Agent"] = "Mozilla/5.0"
$items = @()
foreach ($f in $feeds) {
  try {
    $bytes = $client.DownloadData($f.url)
    $text = [Text.Encoding]::UTF8.GetString($bytes)
    [xml]$x = $text
    $list = @()
    if ($x.rss) { $list = @($x.rss.channel.item) }
    elseif ($x.RDF) { $list = @($x.RDF.item) }
    $count = 0
    foreach ($i in ($list | Select-Object -First 6)) {
      $raw = $i.InnerXml
      $img = $null
      if ($raw -match 'url="(https?://[^"]+?\.(?:jpg|jpeg|png|webp)[^"]*)"') { $img = $matches[1] -replace '&amp;', '&' }
      $title = $i.title
      if ($title -is [System.Xml.XmlElement]) { $title = $title.InnerText }
      $desc = $i.description
      if ($desc -is [System.Xml.XmlElement]) { $desc = $desc.InnerText }
      $desc = [string]$desc
      $desc = $desc -replace 'System\.Xml\.XmlElement', ''
      $desc = [regex]::Replace($desc, '<[^>]+>', ' ')
      $desc = [regex]::Replace($desc, '\s+', ' ').Trim()
      if ($desc.Length -gt 400) { $desc = $desc.Substring(0, 400) + "…" }
      $items += [pscustomobject]@{
        topic = $f.topic
        source = $f.source
        title = ([string]$title).Trim()
        link = ([string]$i.link).Trim()
        description = $desc
        image = $img
        published = [string]$i.pubDate
      }
      $count++
    }
    Write-Output ("OK|" + $f.source + "|" + $count)
  } catch {
    Write-Output ("FAIL|" + $f.source + "|" + $_.Exception.Message.Split("`n")[0])
  }
}

$dir = Join-Path $root "docs\data"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$json = $items | ConvertTo-Json -Depth 4
[IO.File]::WriteAllText((Join-Path $dir "raw.json"), $json, (New-Object Text.UTF8Encoding($false)))
Write-Output ("TOTAL|" + $items.Count)
