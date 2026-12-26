<#
  Surge RULE-SET merger
  - 按 [Proxy Group] 合并同类规则集; 未合并的独立规则集原样保留
  - 每个合并文件内部只做完全去重 (不做关键字/后缀覆盖删减)
  - 从 Google / Microsoft / Apple 三个大厂合集里剔除已拆分的子服务规则 (YouTube/Gemini/Copilot/GitHub/Xbox/AppleMusic/AppleTV)
  - 生成 Rule/Surge/<Name>/<Name>.list、surge_rule.conf 与 REPORT.md
  用法: powershell -ExecutionPolicy Bypass -File Scripts/build.ps1 [-NoDownload] [-RepoRaw https://raw.githubusercontent.com/<user>/<repo>/main]
#>
param(
    [switch]$NoDownload,
    [string]$RepoRaw = 'https://raw.githubusercontent.com/conbbyn/PrismRule/main'
)
$ErrorActionPreference = 'Stop'
$root    = Split-Path $PSScriptRoot -Parent
$srcFile = Join-Path $root 'sources.txt'
$cache   = Join-Path $root 'source'
$outDir      = Join-Path $root 'Rule/Surge'
$clashOutDir = Join-Path $root 'Rule/Clash'
$customDir   = Join-Path $root 'Custom'
$stateDir    = Join-Path $customDir '.state'
$utf8        = New-Object System.Text.UTF8Encoding($false)
New-Item -ItemType Directory -Force $cache, $outDir, $clashOutDir | Out-Null

# 策略组 -> 输出文件名
$policyName = @{
    'REJECT-NO-DROP' = 'Reject'
    '国外抖音'       = 'TikTok'
    '油管视频'       = 'YouTube'
    '人工智能'       = 'AI'
    '节点选择'       = 'Proxy'
    '环球影视'       = 'GlobalMedia'
    '无损音乐'       = 'Music'
    '电报信息'       = 'Telegram'
    '苹果服务'       = 'Apple'
    '数字游戏'       = 'Game'
    '测速软件'       = 'Speedtest'
    '金融交易'       = 'Finance'
    '微软服务'       = 'Microsoft'
    '谷歌服务'       = 'Google'
    '全球拦截'       = 'Block'
    'Usenet'         = 'Usenet'
    'PT下载'         = 'PrivateTracker'
    '全球直连'       = 'China'
}
# DIRECT 与 全球直连 合并为同一个出口
$policyAlias = @{ 'DIRECT' = '全球直连' }
# 仅保留外部直链、不托管到本库的规则集名 (其余加进 sources.txt 的上游都会托管到本库并定时更新)
$externalOnly = @()
# 保持独立的规则集 (不并入合集, 原样保留): DouYin 必须在 TikTok 前且带 extended-matching; Porn / Direct 独立于合集; ChinaMax_Domain 是大型 DOMAIN-SET; ASN.China 独立托管并跟随上游更新
$keepSoloNames = @('DouYin', 'Porn', 'Direct', 'ChinaMax_Domain', 'ASN.China')

# 不从参考库 (MultiClientProxyCore / SynlenceRule) 补充的规则集
$noSupplement = @('Speedtest', 'Proxy', 'Block', 'Reject', 'Usenet', 'PrivateTracker', 'Direct', 'ChinaMax_Domain', 'ASN.China')

# 从大厂合集中剔除已拆分的子服务规则 (父组名 -> 子来源文件名列表; 使用 [ordered] 保证 REPORT.md 输出顺序稳定)
$subtractFrom = [ordered]@{
    'Google'    = @('YouTube', 'YouTubeMusic', 'Gemini')
    'Microsoft' = @('Copilot', 'GitHub', 'Xbox')
    'Apple'     = @('AppleMusic', 'AppleTV')
}

# 输出 [Rule] 的顺序 (按 clash.yaml 模版顺序: 具体分流与拦截在前, 大厂/游戏/直连兜底在后)
$groupOrder = @(
    'Reject', 'DouYin', 'Block', 'AI', 'Proxy', 'Porn',
    'GlobalMedia', 'Music', 'Telegram', 'YouTube', 'Google',
    'TikTok', 'Finance', 'Apple', 'Microsoft', 'Speedtest',
    'Game', 'Usenet', 'PrivateTracker', 'Direct', 'China',
    'ChinaMax_Domain', 'ASN.China'
)

# ---------------------------------------------------------------- 1. parse sources.txt
$lines   = [IO.File]::ReadAllLines($srcFile, $utf8)
$entries = New-Object System.Collections.ArrayList
$tailComments = @()
$tailRules    = @()
$re = '^(?<c>#\s*)?(?<type>RULE-SET|DOMAIN-SET),(?<url>[^,]+),(?<policy>[^,]+)(?<opts>.*)$'
for ($i = 0; $i -lt $lines.Count; $i++) {
    $l = $lines[$i].Trim()
    if (-not $l) { continue }
    $m = [regex]::Match($l, $re)
    if ($m.Success -and -not $m.Groups['c'].Success) {
        $opts = @($m.Groups['opts'].Value.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notmatch 'update-interval' })
        $url  = $m.Groups['url'].Value
        $seg  = ([Uri]$url).AbsolutePath.Trim('/').Split('/')
        $file = [Uri]::UnescapeDataString($seg[-1])
        $name = [IO.Path]::GetFileNameWithoutExtension($file)
        if ($seg[0] -eq 'Loyalsoldier' -and $name -eq 'direct') { $name = 'ChinaMax_Domain' }
        if (($seg[0] -eq 'Kwisma' -and $name -eq 'CN_ASN') -or ($seg[0] -eq 'budaobu' -and $name -eq 'cn_asn')) { $name = 'ASN.China' }
        $pol  = $m.Groups['policy'].Value
        $canon = if ($policyAlias.ContainsKey($pol)) { $policyAlias[$pol] } else { $pol }
        $e = [pscustomobject]@{
            Line = $i + 1; Type = $m.Groups['type'].Value; Url = $url
            Policy = $pol; Canon = $canon; Opts = ($opts -join ',')
            Owner = $seg[0]; File = $file; Name = $name
            Cache = Join-Path $cache ('{0:D3}_{1}_{2}' -f ($i + 1), $seg[0], $file)
            Rules = $null
        }
        [void]$entries.Add($e)
    } elseif ($l.StartsWith('#')) {
        $tailComments += $l
    } else {
        $tailRules += $l
    }
}

# ---------------------------------------------------------------- 2. download (优先从 ref/<owner>_<repo> 本地浅克隆读取, 避免 150+ 次 raw.githubusercontent.com 请求触发 503)
if (-not $NoDownload) {
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}
    $needHttp = New-Object System.Collections.ArrayList
    $localHits = 0
    foreach ($e in $entries) {
        $copied = $false
        if ($e.Url -match '^https://raw\.githubusercontent\.com/([^/]+)/([^/]+)/[^/]+/(.+)$') {
            $repoDir = Join-Path $root ("ref/$($Matches[1])_$($Matches[2])")
            if (Test-Path $repoDir) {
                $relPath  = [Uri]::UnescapeDataString($Matches[3])
                $localSrc = Join-Path $repoDir $relPath
                if (Test-Path $localSrc) {
                    Copy-Item -LiteralPath $localSrc -Destination $e.Cache -Force
                    $localHits++
                    $copied = $true
                }
            }
        }
        if (-not $copied) { [void]$needHttp.Add($e) }
    }
    if ($localHits -gt 0) { Write-Host ("Sources: {0} from local git clone, {1} via HTTP." -f $localHits, $needHttp.Count) }
    if ($needHttp.Count -gt 0) {
        if ($PSVersionTable.PSVersion.Major -ge 7) {
            $failed = $needHttp | ForEach-Object -Parallel {
                $e = $_
                for ($try = 1; $try -le 5; $try++) {
                    try { Invoke-WebRequest -Uri $e.Url -OutFile $e.Cache -TimeoutSec 60; return }
                    catch {
                        if ($try -eq 5) { return "下载失败: $($e.Url) $_" }
                        Start-Sleep ($try * 3)
                    }
                }
            } -ThrottleLimit 4
            if ($failed) { throw ($failed -join "`n") }
        } else {
            foreach ($e in $needHttp) {
                for ($try = 1; $try -le 5; $try++) {
                    try { Invoke-WebRequest -Uri $e.Url -OutFile $e.Cache -UseBasicParsing -TimeoutSec 60; break }
                    catch { if ($try -eq 5) { throw "下载失败: $($e.Url) $_" }; Start-Sleep ($try * 3) }
                }
            }
        }
    }
}

# ---------------------------------------------------------------- 3. load rules
function Parse-RuleLine([string]$t, [string]$entryType) {
    $body = ($t -replace '\s*//.*$', '').Trim()
    if (-not $body) { return $null }
    if ($entryType -eq 'DOMAIN-SET') {
        if ($body.StartsWith('.')) { $type = 'DOMAIN-SUFFIX'; $val = $body.Substring(1) } else { $type = 'DOMAIN'; $val = $body }
        $text = "$type,$val"
    } else {
        $p = $body.Split(',')
        $type = $p[0].Trim().ToUpper()
        $val  = if ($p.Count -gt 1) { $p[1].Trim() } else { '' }
        $text = $t
        if ($type -in 'AND', 'OR', 'NOT') { $val = $body }
    }
    if ($type -in 'DOMAIN', 'DOMAIN-SUFFIX', 'DOMAIN-KEYWORD') { $val = $val.ToLower() }
    return [pscustomobject]@{ Type = $type; Val = $val; Text = $text; Key = "$type,$val" }
}
$validRuleTypes = @('DOMAIN', 'DOMAIN-SUFFIX', 'DOMAIN-KEYWORD', 'DOMAIN-WILDCARD', 'DOMAIN-REGEX', 'IP-CIDR', 'IP-CIDR6', 'IP-ASN', 'GEOIP', 'USER-AGENT', 'URL-REGEX', 'PROCESS-NAME', 'DEST-PORT', 'SRC-IP', 'PROTOCOL', 'AND', 'OR', 'NOT')
function Test-ValidCustomRule($pr, [string]$entryType) {
    if (-not $pr -or -not $pr.Val) { return $false }
    if ($entryType -eq 'DOMAIN-SET') {
        return ($pr.Val -notmatch '[\s,]') -and ($pr.Val -match '\.')
    }
    return ($validRuleTypes -contains $pr.Type)
}
function Get-Rules($e) {
    $raw = [IO.File]::ReadAllLines($e.Cache, $utf8)
    $list = New-Object System.Collections.Generic.List[object]
    foreach ($r in $raw) {
        $t = $r.Trim()
        if (-not $t -or $t.StartsWith('#') -or $t.StartsWith('//')) { continue }
        $parsed = Parse-RuleLine $t $e.Type
        if ($parsed) { $list.Add($parsed) }
    }
    return , $list
}
# 索引本地参考库 (MultiClientProxyCore / SynlenceRule)
$refMaps = @()
foreach ($rd in @((Join-Path $root 'ref/MultiClientProxyCore/rules/Surge'), (Join-Path $root 'ref/SynlenceRule/Rules/Surge'))) {
    if (Test-Path $rd) {
        $m = @{}
        Get-ChildItem $rd -Recurse -Filter *.list | ForEach-Object {
            $k = $_.BaseName.ToLower()
            if (-not $m.ContainsKey($k)) { $m[$k] = $_.FullName }
        }
        $refMaps += $m
    }
}

$byName = @{}
foreach ($e in $entries) {
    $e.Rules = Get-Rules $e
    $byName[$e.Name] = $e
}

# ---------------------------------------------------------------- 4. group by [Proxy Group] + 自动发现 custom/ 中新建的纯手工独立规则集
$groups = @{}
foreach ($e in $entries) {
    $external = ($externalOnly -contains $e.Name)
    $keepSolo = $external -or ($keepSoloNames -contains $e.Name)
    $gName = if ($keepSolo) { $e.Name } elseif ($policyName.ContainsKey($e.Canon)) { $policyName[$e.Canon] } else { $e.Name }
    if (-not $groups.ContainsKey($gName)) {
        $groups[$gName] = [pscustomobject]@{
            Name     = $gName
            Policy   = if ($keepSolo) { $e.Policy } else { $e.Canon }
            External = $external
            KeepSolo = $keepSolo
            Type     = if ($keepSolo) { $e.Type } else { 'RULE-SET' }
            Members  = New-Object System.Collections.ArrayList
            Opts     = ''
            Out      = $null
            InCount  = 0; DupCount = 0; RefAddCount = 0; CustomCount = 0; SubCount = 0
        }
    }
    [void]$groups[$gName].Members.Add($e)
}

# 扫描 custom/*.list 与 custom/.state/*.add.list: 发现尚未在 sources.txt 中定义的新纯手工独立规则集
if (Test-Path $customDir) {
    $candNames = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($cf in (Get-ChildItem $customDir -Filter *.list -ErrorAction SilentlyContinue)) { [void]$candNames.Add($cf.BaseName) }
    if (Test-Path $stateDir) {
        foreach ($sf in (Get-ChildItem $stateDir -Filter *.add.list -ErrorAction SilentlyContinue)) {
            [void]$candNames.Add(($sf.Name -replace '\.add\.list$', ''))
        }
    }
    foreach ($cName in ($candNames | Sort-Object)) {
        if ($groups.ContainsKey($cName)) { continue }
        $cfPath = Join-Path $customDir "$cName.list"
        $sfPath = Join-Path $stateDir "$cName.add.list"
        $hasInbox = (Test-Path $cfPath) -and (@([IO.File]::ReadAllLines($cfPath, $utf8) | Where-Object { $_.Trim() -and -not $_.Trim().StartsWith('#') -and -not $_.Trim().StartsWith('//') }).Count -gt 0)
        $hasState = (Test-Path $sfPath) -and (@([IO.File]::ReadAllLines($sfPath, $utf8) | Where-Object { $_.Trim() -and -not $_.Trim().StartsWith('#') -and -not $_.Trim().StartsWith('//') }).Count -gt 0)
        if (-not $hasInbox -and -not $hasState) { continue }
        $cPolicy = $cName
        foreach ($pCheck in @($cfPath, $sfPath)) {
            if (Test-Path $pCheck) {
                foreach ($rl in [IO.File]::ReadAllLines($pCheck, $utf8)) {
                    if ($rl -match '^#\s*POLICY:\s*(.+)$') { $cPolicy = $Matches[1].Trim(); break }
                }
            }
            if ($cPolicy -ne $cName) { break }
        }
        $groups[$cName] = [pscustomobject]@{
            Name     = $cName
            Policy   = $cPolicy
            External = $false
            KeepSolo = $true
            Type     = 'RULE-SET'
            Members  = New-Object System.Collections.ArrayList
            Opts     = ''
            Out      = $null
            InCount  = 0; DupCount = 0; RefAddCount = 0; CustomCount = 0; SubCount = 0
        }
    }
}

# 先为需要补充的来源列表计算「原始 + 参考库」全集 (用于大厂剔除子服务时也覆盖参考库新增的子服务规则)
function Get-SourceWithRefs($srcEntry, [bool]$allowRef) {
    $all = New-Object System.Collections.Generic.List[object]
    foreach ($r in $srcEntry.Rules) { $all.Add($r) }
    if ($allowRef -and $refMaps.Count) {
        $sk = $srcEntry.Name.ToLower()
        foreach ($rm in $refMaps) {
            if ($rm.ContainsKey($sk)) {
                $fake = [pscustomobject]@{ Cache = $rm[$sk]; Type = $srcEntry.Type }
                foreach ($r in (Get-Rules $fake)) { $all.Add($r) }
            }
        }
    }
    return , $all
}

# 排序 (已知顺序在前; 新增独立规则集排在 ChinaMax_Domain / ASN.China 之前)
$ordered = New-Object System.Collections.ArrayList
$tailAnchor = @('ChinaMax_Domain', 'ASN.China')
foreach ($n in $groupOrder) {
    if ($tailAnchor -contains $n) { continue }
    if ($groups.ContainsKey($n)) { [void]$ordered.Add($groups[$n]) }
}
foreach ($n in ($groups.Keys | Sort-Object)) {
    if ($groupOrder -notcontains $n) { [void]$ordered.Add($groups[$n]) }
}
foreach ($n in $tailAnchor) {
    if ($groups.ContainsKey($n)) { [void]$ordered.Add($groups[$n]) }
}

# ---------------------------------------------------------------- 5. merge (组内去重 + 参考库补充 + 大厂剔除子服务; 不补充的独立集原样保留)
$subDetails    = @{}
$customSummary = New-Object System.Collections.Generic.List[object]
foreach ($g in $ordered) {
    $o = @($g.Members | ForEach-Object { if ($_.Opts) { $_.Opts.Split(',') } } | Where-Object { $_ } | Select-Object -Unique)
    $g.Opts = ($o -join ',')
    $allowRef = ($noSupplement -notcontains $g.Name) -and (-not $g.External)

    $customFile = Join-Path $customDir "$($g.Name).list"
    $addFile    = Join-Path $stateDir "$($g.Name).add.list"
    $delFile    = Join-Path $stateDir "$($g.Name).del.list"

    # 加载持久化自定义状态 (custom/.state/<Name>.add.list / .del.list)
    $addMap = New-Object 'System.Collections.Generic.Dictionary[string,string]'
    $delMap = New-Object 'System.Collections.Generic.Dictionary[string,string]'
    if (Test-Path $addFile) {
        foreach ($rl in [IO.File]::ReadAllLines($addFile, $utf8)) {
            $t = $rl.Trim(); if (-not $t -or $t.StartsWith('#') -or $t.StartsWith('//')) { continue }
            $pr = Parse-RuleLine $t $g.Type
            if ($pr -and -not $addMap.ContainsKey($pr.Key)) { $addMap[$pr.Key] = $t }
        }
    }
    if (Test-Path $delFile) {
        foreach ($rl in [IO.File]::ReadAllLines($delFile, $utf8)) {
            $t = $rl.Trim(); if (-not $t -or $t.StartsWith('#') -or $t.StartsWith('//')) { continue }
            $pr = Parse-RuleLine $t $g.Type
            if ($pr -and -not $delMap.ContainsKey($pr.Key)) { $delMap[$pr.Key] = $t }
        }
    }

    # 处理 custom/<Name>.list 收件箱指令 (+或直接写=新增, -开头=删除), 持久化后自动清空有效指令并保留无效行告警
    if (Test-Path $customFile) {
        $rawCustom    = [IO.File]::ReadAllLines($customFile, $utf8)
        $headerLines  = New-Object System.Collections.Generic.List[string]
        $cmdLines     = New-Object System.Collections.Generic.List[string]
        $invalidLines = New-Object System.Collections.Generic.List[string]
        foreach ($rl in $rawCustom) {
            $t = $rl.Trim()
            if (-not $t -or $t.StartsWith('#') -or $t.StartsWith('//')) {
                if ($cmdLines.Count -eq 0 -and -not $t.StartsWith('# [格式无效未生效]')) { $headerLines.Add($rl) }
            } else {
                $cmdLines.Add($t)
            }
        }
        if ($cmdLines.Count -gt 0) {
            foreach ($cmd in $cmdLines) {
                # 自动修正中文逗号/中文减号
                $norm = $cmd.Replace([char]0xFF0C, ',').Replace([char]0xFF0D, '-')
                if ($norm.StartsWith('-')) {
                    $inner = $norm.Substring(1).Trim()
                    $pr = Parse-RuleLine $inner $g.Type
                    if (Test-ValidCustomRule $pr $g.Type) {
                        [void]$addMap.Remove($pr.Key)
                        $delMap[$pr.Key] = $inner
                    } else {
                        $invalidLines.Add("# [格式无效未生效] $cmd")
                    }
                } else {
                    $inner = if ($norm.StartsWith('+')) { $norm.Substring(1).Trim() } else { $norm }
                    $pr = Parse-RuleLine $inner $g.Type
                    if (Test-ValidCustomRule $pr $g.Type) {
                        [void]$delMap.Remove($pr.Key)
                        $addMap[$pr.Key] = $inner
                    } else {
                        $invalidLines.Add("# [格式无效未生效] $cmd")
                    }
                }
            }
            New-Item -ItemType Directory -Force $stateDir | Out-Null
            if ($addMap.Count -gt 0) {
                $aOut = @("# POLICY: $($g.Policy)") + @($addMap.Values | Sort-Object)
                [IO.File]::WriteAllText($addFile, ($aOut -join "`n") + "`n", $utf8)
            } elseif (Test-Path $addFile) { Remove-Item $addFile -Force }
            if ($delMap.Count -gt 0) {
                $dOut = @($delMap.Values | Sort-Object)
                [IO.File]::WriteAllText($delFile, ($dOut -join "`n") + "`n", $utf8)
            } elseif (Test-Path $delFile) { Remove-Item $delFile -Force }
            # 自动清空 custom/<Name>.list 中的有效指令行, 保留头部注释模板与无效格式提示
            $cleanParts = New-Object System.Collections.Generic.List[string]
            foreach ($hl in $headerLines) { $cleanParts.Add($hl) }
            foreach ($il in $invalidLines) { $cleanParts.Add($il) }
            $cleanText = ($cleanParts -join "`n").TrimEnd()
            [IO.File]::WriteAllText($customFile, $cleanText + "`n", $utf8)
        }
    }

    $hasCustomState = ($addMap.Count -gt 0) -or ($delMap.Count -gt 0)

    # 未合并、不从参考库补充且无自定义增删状态的独立规则集: 原样保留, 不删任何规则
    if ($g.Members.Count -eq 1 -and -not $allowRef -and -not $hasCustomState) {
        $e = $g.Members[0]
        $g.InCount = $e.Rules.Count
        $g.Out = $e.Rules
        continue
    }

    # 准备大厂要剔除的子服务规则集合 (含参考库中子服务的新增规则)
    $subKeys = New-Object 'System.Collections.Generic.HashSet[string]'
    $subDoms = New-Object 'System.Collections.Generic.HashSet[string]'
    $subNames = @()
    if ($subtractFrom.Contains($g.Name)) {
        foreach ($childName in $subtractFrom[$g.Name]) {
            $subNames += $childName.ToLower()
            if (-not $byName.ContainsKey($childName)) { continue }
            $childRules = Get-SourceWithRefs $byName[$childName] $true
            foreach ($r in $childRules) {
                [void]$subKeys.Add($r.Key)
                if ($r.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') { [void]$subDoms.Add($r.Val) }
            }
        }
    }

    $local   = New-Object 'System.Collections.Generic.HashSet[string]'
    $out     = New-Object System.Collections.Generic.List[object]
    $removed = New-Object System.Collections.Generic.List[string]
    # 先加载原始来源规则 (跳过被 custom 删除的规则)
    foreach ($e in $g.Members) {
        foreach ($r in $e.Rules) {
            $g.InCount++
            if ($delMap.ContainsKey($r.Key)) { continue }
            if (-not $local.Add($r.Key)) { $g.DupCount++; continue }
            $hitSub = $subKeys.Contains($r.Key) -or (($r.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') -and $subDoms.Contains($r.Val))
            if (-not $hitSub -and $r.Type -eq 'DOMAIN-KEYWORD' -and $subNames.Count) {
                foreach ($sn in $subNames) { if ($r.Val.Contains($sn)) { $hitSub = $true; break } }
            }
            if ($hitSub) { $g.SubCount++; $removed.Add($r.Text); continue }
            $out.Add($r)
        }
    }
    # 再补充参考库 (MCP + SynlenceRule) 中的新增规则 (跳过被 custom 删除的规则)
    if ($allowRef -and $refMaps.Count) {
        foreach ($e in $g.Members) {
            $sk = $e.Name.ToLower()
            foreach ($rm in $refMaps) {
                if (-not $rm.ContainsKey($sk)) { continue }
                $fake = [pscustomobject]@{ Cache = $rm[$sk]; Type = $e.Type }
                foreach ($r in (Get-Rules $fake)) {
                    # 过滤参考库中损坏的裸 2 字母国家顶级域名 (如 MultiClientProxyCore/Google.list 中的 DOMAIN-SUFFIX,hk / co / sg)
                    if ($r.Type -eq 'DOMAIN-SUFFIX' -and $r.Val -match '^[a-z]{2}$') { continue }
                    if ($delMap.ContainsKey($r.Key)) { continue }
                    if (-not $local.Add($r.Key)) { continue }
                    $hitSub = $subKeys.Contains($r.Key) -or (($r.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') -and $subDoms.Contains($r.Val))
                    if (-not $hitSub -and $r.Type -eq 'DOMAIN-KEYWORD' -and $subNames.Count) {
                        foreach ($sn in $subNames) { if ($r.Val.Contains($sn)) { $hitSub = $true; break } }
                    }
                    if ($hitSub) { $g.SubCount++; $removed.Add($r.Text); continue }
                    $g.RefAddCount++
                    $out.Add($r)
                }
            }
        }
    }
    # 最后合并持久化自定义新增规则 (优先级最高, 永不被剔除)
    if ($addMap.Count -gt 0) {
        foreach ($rawAdd in $addMap.Values) {
            $r = Parse-RuleLine $rawAdd $g.Type
            if (-not $r -or -not $local.Add($r.Key)) { continue }
            $g.CustomCount++
            $out.Add($r)
        }
    }
    if ($addMap.Count -gt 0 -or $delMap.Count -gt 0) {
        $customSummary.Add([pscustomobject]@{
            Name    = $g.Name
            Policy  = $g.Policy
            Type    = $g.Type
            Added   = @($addMap.Values | Sort-Object)
            Deleted = @($delMap.Values | Sort-Object)
        })
    }
    $g.Out = $out
    if ($removed.Count) { $subDetails[$g.Name] = $removed }
}

# ---------------------------------------------------------------- 5.5 过滤纯代理规则集中混入的国内域名 (手动 Custom 新增规则不受限制)
$cnDomSet = New-Object 'System.Collections.Generic.HashSet[string]'
$cnSufSet = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($cnName in @('China', 'DouYin', 'ChinaMax_Domain')) {
    if (-not $groups.ContainsKey($cnName)) { continue }
    foreach ($r in $groups[$cnName].Out) {
        if ($r.Type -eq 'DOMAIN') { [void]$cnDomSet.Add($r.Val) }
        elseif ($r.Type -eq 'DOMAIN-SUFFIX') { [void]$cnSufSet.Add($r.Val) }
    }
}
$manualKeyMap = @{}
foreach ($cs in $customSummary) {
    $ks = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($rawAdd in $cs.Added) {
        $pr = Parse-RuleLine $rawAdd $cs.Type
        if ($pr) { [void]$ks.Add($pr.Key) }
    }
    $manualKeyMap[$cs.Name] = $ks
}
$stripCnFull = @('AI')
$stripCnTld  = @('Proxy', 'Google', 'GlobalMedia', 'Music', 'Telegram', 'YouTube', 'Finance')
foreach ($g in $ordered) {
    $modeFull = $stripCnFull -contains $g.Name
    $modeTld  = $stripCnTld -contains $g.Name
    if (-not $modeFull -and -not $modeTld) { continue }
    $mKeys = if ($manualKeyMap.ContainsKey($g.Name)) { $manualKeyMap[$g.Name] } else { $null }
    $kept = New-Object System.Collections.Generic.List[object]
    foreach ($r in $g.Out) {
        if ($mKeys -and $mKeys.Contains($r.Key)) { $kept.Add($r); continue }
        if ($r.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') {
            $d = $r.Val
            $isCn = ($d -match '\.(cn|xn--fiqs8s)$')
            if (-not $isCn -and $modeFull) {
                if ($cnDomSet.Contains($d)) {
                    $isCn = $true
                } else {
                    $x = $d
                    while ($x) {
                        if ($cnSufSet.Contains($x)) { $isCn = $true; break }
                        $dot = $x.IndexOf('.')
                        if ($dot -lt 0) { break }
                        $x = $x.Substring($dot + 1)
                    }
                }
            }
            if ($isCn) { continue }
        }
        $kept.Add($r)
    }
    $g.Out = $kept
}

# ---------------------------------------------------------------- 5.6 AI 规则集二层判别: 国内 DoH (AliDNS/DNSPod) + 中国大陆 IP 段自动识别国内站, 并持久化缓存至 Custom/.state/AI.cn_cache.list 防止反复抖动
if ($groups.ContainsKey('AI')) {
    $aiGroup   = $groups['AI']
    $aiManual  = if ($manualKeyMap.ContainsKey('AI')) { $manualKeyMap['AI'] } else { $null }
    $cnCacheFile = Join-Path $stateDir 'AI.cn_cache.list'
    $cnDetected  = New-Object 'System.Collections.Generic.Dictionary[string,string]'
    if (Test-Path $cnCacheFile) {
        foreach ($cl in [IO.File]::ReadAllLines($cnCacheFile, $utf8)) {
            $rawTrim = $cl.Trim()
            if (-not $rawTrim -or $rawTrim.StartsWith('#')) { continue }
            $hashIdx = $rawTrim.IndexOf('#')
            if ($hashIdx -ge 0) {
                $domPart = $rawTrim.Substring(0, $hashIdx).Trim().ToLower()
                $notePart = $rawTrim.Substring($hashIdx).Trim()
            } else {
                $domPart = $rawTrim.ToLower()
                $notePart = ''
            }
            if ($domPart -and -not $cnDetected.ContainsKey($domPart)) { $cnDetected[$domPart] = $notePart }
        }
    }
    # 若用户通过 Custom/AI.list 手动新增了某域名, 则将其从自动国内缓存中移除 (手动优先)
    $cacheChanged = $false
    if ($aiManual) {
        foreach ($r in $aiGroup.Out) {
            if ($aiManual.Contains($r.Key) -and ($r.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') -and $cnDetected.Remove($r.Val)) {
                $cacheChanged = $true
            }
        }
    }
    if (-not $NoDownload) {
        $cnIpFile = Join-Path $cache 'china_ip_list.txt'
        $cnIpOk   = $false
        foreach ($cnIpUrl in @(
            'https://raw.githubusercontent.com/17mon/china_ip_list/master/china_ip_list.txt',
            'https://raw.githubusercontent.com/Hackl0us/GeoIP2-CN/release/CN-ip-cidr.txt'
        )) {
            try {
                Invoke-WebRequest -Uri $cnIpUrl -OutFile $cnIpFile -UseBasicParsing -TimeoutSec 30
                if ((Test-Path $cnIpFile) -and (Get-Item $cnIpFile).Length -gt 1024) { $cnIpOk = $true; break }
            } catch {}
        }
        if ($cnIpOk) {
            # 解析 CN IPv4 CIDR 为有序区间数组, 二分查找 O(log N)
            $ranges = New-Object System.Collections.Generic.List[object]
            foreach ($cl in [IO.File]::ReadAllLines($cnIpFile, $utf8)) {
                $t = $cl.Trim()
                if ($t -match '^(\d+\.\d+\.\d+\.\d+)/(\d+)$') {
                    $b = ([Net.IPAddress]::Parse($Matches[1])).GetAddressBytes()
                    [Array]::Reverse($b)
                    $ipNum    = [int64][BitConverter]::ToUInt32($b, 0)
                    $bits     = [int]$Matches[2]
                    $hostMask = if ($bits -eq 32) { [int64]0 } else { ([int64]1 -shl (32 - $bits)) - 1 }
                    $mask     = [int64]4294967295 -bxor $hostMask
                    $start    = $ipNum -band $mask
                    $end      = $start -bor $hostMask
                    $ranges.Add([pscustomobject]@{ S = $start; E = $end })
                }
            }
            $sortedRanges = @($ranges | Sort-Object S)
            $starts = [int64[]]($sortedRanges | ForEach-Object S)
            $ends   = [int64[]]($sortedRanges | ForEach-Object E)

            $candDoms = New-Object 'System.Collections.Generic.HashSet[string]'
            foreach ($r in $aiGroup.Out) {
                if ($aiManual -and $aiManual.Contains($r.Key)) { continue }
                if (($r.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') -and -not $cnDetected.ContainsKey($r.Val)) { [void]$candDoms.Add($r.Val) }
            }

            if ($candDoms.Count -gt 0 -and $PSVersionTable.PSVersion.Major -ge 7) {
                $hits = @($candDoms) | ForEach-Object -Parallel {
                    $dom = $_
                    $sArr = $using:starts
                    $eArr = $using:ends
                    $ips = @()
                    foreach ($ep in @(
                        "https://dns.alidns.com/resolve?name=$dom&type=A",
                        "https://dns.alidns.com/resolve?name=$dom&type=A",
                        "https://doh.pub/resolve?name=$dom&type=A"
                    )) {
                        try {
                            $resp = Invoke-RestMethod -Uri $ep -TimeoutSec 8
                            if ($resp.Status -eq 0) {
                                $ips = @($resp.Answer | Where-Object { $_.type -eq 1 -and $_.data -match '^\d+\.\d+\.\d+\.\d+$' } | ForEach-Object data)
                                break
                            }
                        } catch { Start-Sleep -Milliseconds 300 }
                    }
                    if ($ips.Count -eq 0) { return }
                    $allCn = $true
                    foreach ($ipStr in $ips) {
                        $bytes = ([Net.IPAddress]::Parse($ipStr)).GetAddressBytes()
                        [Array]::Reverse($bytes)
                        $val = [int64][BitConverter]::ToUInt32($bytes, 0)
                        $lo = 0; $hi = $sArr.Length - 1; $inCn = $false
                        while ($lo -le $hi) {
                            $mid = [int](($lo + $hi) / 2)
                            if ($val -lt $sArr[$mid]) { $hi = $mid - 1 }
                            elseif ($val -gt $eArr[$mid]) { $lo = $mid + 1 }
                            else { $inCn = $true; break }
                        }
                        if (-not $inCn) { $allCn = $false; break }
                    }
                    if ($allCn) { return [pscustomobject]@{ Dom = $dom; Ip = $ips[0] } }
                } -ThrottleLimit 8
                $todayStr = (Get-Date).ToUniversalTime().AddHours(8).ToString('yyyy-MM-dd')
                foreach ($h in $hits) {
                    if ($h -and -not $cnDetected.ContainsKey($h.Dom)) {
                        $geoNote = ''
                        try {
                            $gInfo = Invoke-RestMethod -Uri ("http://ip-api.com/json/$($h.Ip)?lang=zh-CN&fields=status,regionName,city,isp,org") -TimeoutSec 5
                            if ($gInfo.status -eq 'success') {
                                $loc = (@($gInfo.regionName, $gInfo.city) | Where-Object { $_ } | Select-Object -Unique) -join ''
                                $org = if ($gInfo.isp) { $gInfo.isp } elseif ($gInfo.org) { $gInfo.org } else { '' }
                                $parts = @($loc, $org) | Where-Object { $_ }
                                if ($parts.Count -gt 0) { $geoNote = ' | ' + ($parts -join ' · ') }
                            }
                        } catch {}
                        $cnDetected[$h.Dom] = "# CN IP: $($h.Ip)$geoNote ($todayStr)"
                        $cacheChanged = $true
                    }
                }
            }
        }
    }
    if ($cacheChanged) {
        New-Item -ItemType Directory -Force $stateDir | Out-Null
        if ($cnDetected.Count -gt 0) {
            $cOut = @('# 自动识别为中国大陆 IP 的 AI 域名缓存 (永久跳过, 避免重复查询与抖动; 如需恢复请在 Custom/AI.list 手动添加)')
            foreach ($k in ($cnDetected.Keys | Sort-Object)) {
                $note = $cnDetected[$k]
                $cOut += if ($note) { "$k  $note" } else { $k }
            }
            [IO.File]::WriteAllText($cnCacheFile, ($cOut -join "`n") + "`n", $utf8)
        } elseif (Test-Path $cnCacheFile) { Remove-Item $cnCacheFile -Force }
    }
    if ($cnDetected.Count -gt 0) {
        $kept2 = New-Object System.Collections.Generic.List[object]
        $strippedCount = 0
        foreach ($r in $aiGroup.Out) {
            if ($aiManual -and $aiManual.Contains($r.Key)) { $kept2.Add($r); continue }
            if (($r.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') -and $cnDetected.ContainsKey($r.Val)) { $strippedCount++; continue }
            $kept2.Add($r)
        }
        $aiGroup.Out = $kept2
        if ($strippedCount -gt 0) { Write-Host ("AI GeoIP-CN DoH filter stripped {0} domestic domains (cache size={1})." -f $strippedCount, $cnDetected.Count) }
    }
}

# ---------------------------------------------------------------- 5.7 ChinaMax_Domain 独有旧域名 DNS 存活筛选 (仅检测非 Loyalsoldier 差集, 双 DoH 确认 NXDOMAIN 后写入持久缓存)
if ($groups.ContainsKey('ChinaMax_Domain')) {
    $cmGroup  = $groups['ChinaMax_Domain']
    $cmManual = if ($manualKeyMap.ContainsKey('ChinaMax_Domain')) { $manualKeyMap['ChinaMax_Domain'] } else { $null }
    $loyalMembers = @($cmGroup.Members | Where-Object { $_.Owner -eq 'Loyalsoldier' })

    if ($loyalMembers.Count -gt 0 -and $cmGroup.Members.Count -gt $loyalMembers.Count) {
        $trustedDoms = New-Object 'System.Collections.Generic.HashSet[string]'
        foreach ($lm in $loyalMembers) {
            foreach ($r in $lm.Rules) {
                if ($r.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') { [void]$trustedDoms.Add($r.Val) }
            }
        }

        $deadCacheFile = Join-Path $stateDir 'ChinaMax_Domain.dead_cache.list'
        $deadSet       = New-Object 'System.Collections.Generic.HashSet[string]'
        if (Test-Path $deadCacheFile) {
            foreach ($dl in [IO.File]::ReadAllLines($deadCacheFile, $utf8)) {
                $dt = ($dl -replace '\s*#.*$', '').Trim().ToLower()
                if ($dt) { [void]$deadSet.Add($dt) }
            }
        }

        $deadCacheChanged = $false
        if ($cmManual) {
            foreach ($r in $cmGroup.Out) {
                if ($cmManual.Contains($r.Key) -and ($r.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') -and $deadSet.Remove($r.Val)) {
                    $deadCacheChanged = $true
                }
            }
        }

        if (-not $NoDownload -and $PSVersionTable.PSVersion.Major -ge 7) {
            $candDoms = New-Object 'System.Collections.Generic.HashSet[string]'
            foreach ($r in $cmGroup.Out) {
                if ($cmManual -and $cmManual.Contains($r.Key)) { continue }
                if (($r.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') -and ($r.Val -match '\.') -and -not $trustedDoms.Contains($r.Val) -and -not $deadSet.Contains($r.Val)) {
                    [void]$candDoms.Add($r.Val)
                }
            }

            if ($candDoms.Count -gt 0) {
                Write-Host ("ChinaMax_Domain DNS liveness check: probing {0} legacy-only domains..." -f $candDoms.Count)
                $newDead = @($candDoms) | ForEach-Object -Parallel {
                    $dom = $_
                    $nxCount = 0
                    foreach ($ep in @(
                        "https://dns.alidns.com/resolve?name=$dom&type=NS",
                        "https://doh.pub/resolve?name=$dom&type=NS"
                    )) {
                        $status = $null
                        for ($try = 1; $try -le 2; $try++) {
                            try {
                                $resp = Invoke-RestMethod -Uri $ep -TimeoutSec 6
                                $status = $resp.Status
                                break
                            } catch {
                                if ($try -eq 1) { Start-Sleep -Milliseconds 300 }
                            }
                        }
                        if ($status -eq 3) { $nxCount++ }
                        else { return }
                    }
                    if ($nxCount -eq 2) { return $dom }
                } -ThrottleLimit 12

                foreach ($d in $newDead) {
                    if ($d -and $deadSet.Add($d)) { $deadCacheChanged = $true }
                }
            }
        }

        if ($deadCacheChanged) {
            New-Item -ItemType Directory -Force $stateDir | Out-Null
            if ($deadSet.Count -gt 0) {
                $dOut = @('# 自动识别为 NXDOMAIN 的 ChinaMax_Domain 历史失效域名缓存 (如需恢复请在 Custom/ChinaMax_Domain.list 手动添加)') + @($deadSet | Sort-Object)
                [IO.File]::WriteAllText($deadCacheFile, ($dOut -join "`n") + "`n", $utf8)
            } elseif (Test-Path $deadCacheFile) { Remove-Item $deadCacheFile -Force }
        }

        if ($deadSet.Count -gt 0) {
            $cmKept = New-Object System.Collections.Generic.List[object]
            $cmStripped = 0
            foreach ($r in $cmGroup.Out) {
                if ($cmManual -and $cmManual.Contains($r.Key)) { $cmKept.Add($r); continue }
                if (($r.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') -and -not $trustedDoms.Contains($r.Val) -and $deadSet.Contains($r.Val)) {
                    $cmStripped++
                    continue
                }
                $cmKept.Add($r)
            }
            $cmGroup.Out = $cmKept
            if ($cmStripped -gt 0) { Write-Host ("ChinaMax_Domain DNS filter stripped {0} NXDOMAIN domains (cache size={1})." -f $cmStripped, $deadSet.Count) }
        }
    }
}

# ---------------------------------------------------------------- 5.8 ASN.China 规范化(移除 no-resolve) + APNIC 官方注册表剔除旧源失效 ASN
if ($groups.ContainsKey('ASN.China')) {
    $asnGroup  = $groups['ASN.China']
    $asnManual = if ($manualKeyMap.ContainsKey('ASN.China')) { $manualKeyMap['ASN.China'] } else { $null }

    # 统一移除 IP-ASN 规则中的 no-resolve 与行尾注释, 保证域名请求能正常解析并命中 ASN.China
    foreach ($r in $asnGroup.Out) {
        if ($asnManual -and $asnManual.Contains($r.Key)) { continue }
        if ($r.Type -eq 'IP-ASN' -and $r.Val -match '^\d+$') {
            $r.Text = "IP-ASN,$($r.Val)"
        }
    }

    # 合并多源时, 对仅存在于旧静态源 (如 VirgilClyne) 且不在活跃源 (Kwisma / budaobu) 中的 ASN, 用 APNIC 官方 CN 分配表校验并剔除已失效/回收 ASN
    $liveAsnMembers = @($asnGroup.Members | Where-Object { $_.Owner -in 'Kwisma', 'budaobu' })
    if ($liveAsnMembers.Count -gt 0 -and $asnGroup.Members.Count -gt $liveAsnMembers.Count) {
        $trustedAsns = New-Object 'System.Collections.Generic.HashSet[int]'
        foreach ($lm in $liveAsnMembers) {
            foreach ($r in $lm.Rules) {
                if ($r.Type -eq 'IP-ASN' -and $r.Val -match '^\d+$') { [void]$trustedAsns.Add([int]$r.Val) }
            }
        }

        $apnicFile = Join-Path $cache 'delegated-apnic-latest.txt'
        $apnicOk   = $false
        if (-not $NoDownload) {
            try {
                Invoke-WebRequest -Uri 'https://ftp.apnic.net/stats/apnic/delegated-apnic-latest' -OutFile $apnicFile -UseBasicParsing -TimeoutSec 30
                if ((Test-Path $apnicFile) -and (Get-Item $apnicFile).Length -gt 102400) { $apnicOk = $true }
            } catch {}
        } elseif ((Test-Path $apnicFile) -and (Get-Item $apnicFile).Length -gt 102400) {
            $apnicOk = $true
        }

        if ($apnicOk) {
            $apnicCn = New-Object 'System.Collections.Generic.HashSet[int]'
            foreach ($al in [IO.File]::ReadAllLines($apnicFile, $utf8)) {
                $p = $al.Split('|')
                if ($p.Count -ge 7 -and $p[1] -eq 'CN' -and $p[2] -eq 'asn' -and ($p[6] -in 'allocated', 'assigned')) {
                    $st = [int]$p[3]; $cnt = [int]$p[4]
                    for ($idx = 0; $idx -lt $cnt; $idx++) { [void]$apnicCn.Add($st + $idx) }
                }
            }
            if ($apnicCn.Count -gt 1000) {
                $asnKept = New-Object System.Collections.Generic.List[object]
                $asnDead = New-Object 'System.Collections.Generic.HashSet[int]'
                foreach ($r in $asnGroup.Out) {
                    if ($asnManual -and $asnManual.Contains($r.Key)) { $asnKept.Add($r); continue }
                    if ($r.Type -eq 'IP-ASN' -and $r.Val -match '^\d+$') {
                        $num = [int]$r.Val
                        if (-not $trustedAsns.Contains($num) -and -not $apnicCn.Contains($num)) {
                            [void]$asnDead.Add($num)
                            continue
                        }
                    }
                    $asnKept.Add($r)
                }
                $asnGroup.Out = $asnKept
                $asnDeadFile = Join-Path $stateDir 'ASN.China.dead_cache.list'
                if ($asnDead.Count -gt 0) {
                    New-Item -ItemType Directory -Force $stateDir | Out-Null
                    $aOut = @("# 自动识别为已失效/非 CN 的 ASN.China 历史 ASN 清单 (共 $($asnDead.Count) 条; 如需恢复请在 Custom/ASN.China.list 手动添加)") + @($asnDead | Sort-Object | ForEach-Object { "IP-ASN,$_" })
                    [IO.File]::WriteAllText($asnDeadFile, ($aOut -join "`n") + "`n", $utf8)
                    Write-Host ("ASN.China APNIC filter stripped {0} retired/non-CN legacy ASNs." -f $asnDead.Count)
                } elseif (Test-Path $asnDeadFile) {
                    Remove-Item $asnDeadFile -Force
                }
            }
        }
    }
}

# ---------------------------------------------------------------- 6. write rule/Surge/<Name>/<Name>.list + README.md
# 仅在内容真正变化(忽略纯时间戳行)时才写入文件, 避免未变动的规则集被刷新时间戳污染 git diff
function Write-IfChanged([string]$path, [string]$newText) {
    $normNew = $newText.Replace("`r`n", "`n")
    if (Test-Path $path) {
        $normOld = [IO.File]::ReadAllText($path, $utf8).Replace("`r`n", "`n")
        $stripOld = ([regex]::Replace($normOld, '(?m)^(# UPDATED:|生成时间:|- \*\*更新时间\*\*：).*$', ''))
        $stripNew = ([regex]::Replace($normNew, '(?m)^(# UPDATED:|生成时间:|- \*\*更新时间\*\*：).*$', ''))
        if ($stripOld -eq $stripNew) { return $false }
    }
    [IO.File]::WriteAllText($path, $normNew, $utf8)
    return $true
}

$hostedNames = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($g in $ordered) { if (-not $g.External) { [void]$hostedNames.Add($g.Name) } }
foreach ($d in (Get-ChildItem $outDir -Directory -ErrorAction SilentlyContinue)) {
    if (-not $hostedNames.Contains($d.Name)) { Remove-Item $d.FullName -Recurse -Force }
}
$stamp   = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss') + ' UTC'
$stampCN = (Get-Date).ToUniversalTime().AddHours(8).ToString('yyyy-MM-dd HH:mm') + ' (UTC+8)'
$repoBlob = ($RepoRaw -replace '^https://raw\.githubusercontent\.com/([^/]+/[^/]+)/(.+)$', 'https://github.com/$1/tree/$2')
$changelogEntries = New-Object System.Collections.Generic.List[object]
foreach ($g in $ordered) {
    if ($g.External) { continue }   # 外部仓库保持原链接, 不复制到本库
    $isDS = ($g.Type -eq 'DOMAIN-SET')
    $gDir = Join-Path $outDir $g.Name
    New-Item -ItemType Directory -Force $gDir | Out-Null

    # 统计各类型规则条数
    $typeCounts = [ordered]@{}
    foreach ($r in $g.Out) {
        if ($typeCounts.Contains($r.Type)) { $typeCounts[$r.Type]++ } else { $typeCounts[$r.Type] = 1 }
    }

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("# NAME: $($g.Name)")
    [void]$sb.AppendLine("# POLICY: $($g.Policy)")
    [void]$sb.AppendLine("# UPDATED: $stamp")
    foreach ($tk in ($typeCounts.Keys | Sort-Object)) { [void]$sb.AppendLine("# ${tk}: $($typeCounts[$tk])") }
    [void]$sb.AppendLine("# TOTAL: $($g.Out.Count)")
    foreach ($e in $g.Members) { [void]$sb.AppendLine("# SOURCE: $($e.Url)") }
    $newRuleLines = New-Object System.Collections.Generic.List[string]
    if ($isDS) {
        foreach ($r in $g.Out) {
            $rlOut = if ($r.Type -eq 'DOMAIN-SUFFIX') { '.' + $r.Val } else { $r.Val }
            $newRuleLines.Add($rlOut)
            [void]$sb.AppendLine($rlOut)
        }
    } else {
        $typeOrd = @{ 'DOMAIN' = 0; 'DOMAIN-SUFFIX' = 1; 'DOMAIN-KEYWORD' = 2; 'DOMAIN-WILDCARD' = 3 }
        $sorted = $g.Out | Sort-Object @{ e = { if ($typeOrd.ContainsKey($_.Type)) { $typeOrd[$_.Type] } elseif ($_.Type -match '^IP') { 9 } else { 5 } } }, @{ e = { $_.Type } }, @{ e = { $_.Text } }
        foreach ($r in $sorted) {
            $newRuleLines.Add($r.Text)
            [void]$sb.AppendLine($r.Text)
        }
    }
    $sListPath = Join-Path $gDir "$($g.Name).list"
    # 记录本次规则增删明细 (与磁盘旧文件对比)
    $oldSet = New-Object 'System.Collections.Generic.HashSet[string]'
    if (Test-Path $sListPath) {
        foreach ($ol in [IO.File]::ReadAllLines($sListPath, $utf8)) {
            $ot = $ol.Trim()
            if ($ot -and -not $ot.StartsWith('#')) { [void]$oldSet.Add($ot) }
        }
    }
    $newSet = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($nl in $newRuleLines) { [void]$newSet.Add($nl) }
    $addedRules   = @($newSet | Where-Object { -not $oldSet.Contains($_) } | Sort-Object)
    $removedRules = @($oldSet | Where-Object { -not $newSet.Contains($_) } | Sort-Object)
    if ($addedRules.Count -gt 0 -or $removedRules.Count -gt 0) {
        $changelogEntries.Add([pscustomobject]@{
            Name    = $g.Name
            Policy  = $g.Policy
            Added   = $addedRules
            Removed = $removedRules
        })
    }
    [void](Write-IfChanged $sListPath $sb.ToString())
    # DOMAIN-SET 类型同步生成 Egern 原生 YAML 规则集 (Egern rule_set 不兼容 Surge 的裸域名 .example.com 格式)
    if ($isDS) {
        $egSuf = New-Object System.Collections.Generic.List[string]
        $egDom = New-Object System.Collections.Generic.List[string]
        foreach ($r in $g.Out) {
            if ($r.Type -eq 'DOMAIN-SUFFIX') { $egSuf.Add($r.Val) } else { $egDom.Add($r.Val) }
        }
        $esb = New-Object System.Text.StringBuilder
        [void]$esb.AppendLine("# NAME: $($g.Name) (Egern Native)")
        [void]$esb.AppendLine("# UPDATED: $stamp")
        if ($egDom.Count -gt 0) {
            [void]$esb.AppendLine('domain_set:')
            foreach ($d in ($egDom | Sort-Object)) { [void]$esb.AppendLine("  - $d") }
        }
        if ($egSuf.Count -gt 0) {
            [void]$esb.AppendLine('domain_suffix_set:')
            foreach ($s in ($egSuf | Sort-Object)) { [void]$esb.AppendLine("  - $s") }
        }
        [void](Write-IfChanged (Join-Path $gDir "$($g.Name)_Egern.yaml") $esb.ToString())
    }

    # 每个规则集目录的 README.md
    $rawUrl = "$RepoRaw/Rule/Surge/$($g.Name)/$($g.Name).list"
    $opt    = if ($g.Opts) { ",$($g.Opts)" } else { '' }
    $rm = New-Object System.Text.StringBuilder
    [void]$rm.AppendLine("# $($g.Name)`n")
    [void]$rm.AppendLine("- **策略组**：``$($g.Policy)``")
    [void]$rm.AppendLine("- **规则总数**：$($g.Out.Count) 条")
    [void]$rm.AppendLine("- **更新时间**：$stamp")
    [void]$rm.AppendLine("- **Raw 链接**：$rawUrl`n")
    [void]$rm.AppendLine("## Surge 配置`n")
    [void]$rm.AppendLine('```ini')
    [void]$rm.AppendLine("$($g.Type),$rawUrl,$($g.Policy)$opt,update-interval=86400")
    [void]$rm.AppendLine('```')
    [void]$rm.AppendLine('')
    [void]$rm.AppendLine("## 规则统计`n")
    [void]$rm.AppendLine('| 类型 | 数量 |')
    [void]$rm.AppendLine('|---|---:|')
    foreach ($tk in ($typeCounts.Keys | Sort-Object)) { [void]$rm.AppendLine("| $tk | $($typeCounts[$tk]) |") }
    [void]$rm.AppendLine("| **TOTAL** | **$($g.Out.Count)** |`n")
    [void]$rm.AppendLine("## 来源列表`n")
    foreach ($e in $g.Members) { [void]$rm.AppendLine("- [$($e.Name)]($($e.Url))") }
    if ($g.RefAddCount -gt 0) {
        [void]$rm.AppendLine("`n> 另外从参考库（MultiClientProxyCore / SynlenceRule）补充了 **$($g.RefAddCount)** 条规则。")
    }
    if ($g.SubCount -gt 0 -and $subtractFrom.Contains($g.Name)) {
        [void]$rm.AppendLine("`n> 已剔除拆分至其他策略组的子服务规则（$($subtractFrom[$g.Name] -join ' / ')）共 **$($g.SubCount)** 条。")
    }
    [void](Write-IfChanged (Join-Path $gDir 'README.md') $rm.ToString())
}

# ---------------------------------------------------------------- 6.5 write Rule/Clash/<Name>/<Name>.yaml + README.md & clash_rule.yaml
foreach ($d in (Get-ChildItem $clashOutDir -Directory -ErrorAction SilentlyContinue)) {
    if (-not $hostedNames.Contains($d.Name)) { Remove-Item $d.FullName -Recurse -Force }
}
$clashSupported = @('DOMAIN', 'DOMAIN-SUFFIX', 'DOMAIN-KEYWORD', 'DOMAIN-WILDCARD', 'IP-CIDR', 'IP-CIDR6', 'IP-ASN', 'PROCESS-NAME', 'DST-PORT')
$clashStats = @{}

function Format-YamlItem([string]$s) {
    # 含特殊字符(: * # ? [ ] { } , & ! | > ' " % @ `)的条目用单引号包裹, 防止 YAML 解析出错
    if ($s -match '[:*#?\[\]{}&!|>''"%@`]|^\s|\s$') {
        return "  - '" + $s.Replace("'", "''") + "'"
    }
    return "  - $s"
}

foreach ($g in $ordered) {
    if ($g.External) { continue }
    $isDS = ($g.Type -eq 'DOMAIN-SET')
    $cDir = Join-Path $clashOutDir $g.Name
    New-Item -ItemType Directory -Force $cDir | Out-Null

    $cRules = New-Object System.Collections.Generic.List[object]
    $skipped = 0
    $cTypeCounts = [ordered]@{}

    if ($isDS) {
        foreach ($r in $g.Out) {
            $val = if ($r.Type -eq 'DOMAIN-SUFFIX') { "+.$($r.Val)" } else { $r.Val }
            $cRules.Add([pscustomobject]@{ Type = $r.Type; Text = $val })
            if ($cTypeCounts.Contains($r.Type)) { $cTypeCounts[$r.Type]++ } else { $cTypeCounts[$r.Type] = 1 }
        }
    } else {
        $typeOrd = @{ 'DOMAIN' = 0; 'DOMAIN-SUFFIX' = 1; 'DOMAIN-KEYWORD' = 2; 'DOMAIN-WILDCARD' = 3 }
        $sorted = $g.Out | Sort-Object @{ e = { if ($typeOrd.ContainsKey($_.Type)) { $typeOrd[$_.Type] } elseif ($_.Type -match '^IP') { 9 } else { 5 } } }, @{ e = { $_.Type } }, @{ e = { $_.Text } }
        foreach ($r in $sorted) {
            $ct = $r.Type
            $line = ($r.Text -replace '\s*//.*$', '').Trim()
            if ($ct -eq 'DEST-PORT') {
                $ct = 'DST-PORT'
                $line = $line -replace '^DEST-PORT,', 'DST-PORT,'
            }
            if ($clashSupported -notcontains $ct) {
                $skipped++
                continue
            }
            $cRules.Add([pscustomobject]@{ Type = $ct; Text = $line })
            if ($cTypeCounts.Contains($ct)) { $cTypeCounts[$ct]++ } else { $cTypeCounts[$ct] = 1 }
        }
    }

    $behavior = if ($isDS) { 'domain' } else { 'classical' }
    $clashStats[$g.Name] = [pscustomobject]@{ Count = $cRules.Count; Skipped = $skipped; Behavior = $behavior }

    # 写入 <Name>.yaml
    $ysb = New-Object System.Text.StringBuilder
    [void]$ysb.AppendLine("# NAME: $($g.Name)")
    [void]$ysb.AppendLine("# POLICY: $($g.Policy)")
    [void]$ysb.AppendLine("# BEHAVIOR: $behavior")
    [void]$ysb.AppendLine("# UPDATED: $stamp")
    foreach ($tk in ($cTypeCounts.Keys | Sort-Object)) { [void]$ysb.AppendLine("# ${tk}: $($cTypeCounts[$tk])") }
    [void]$ysb.AppendLine("# TOTAL: $($cRules.Count)")
    [void]$ysb.AppendLine("payload:")
    foreach ($cr in $cRules) {
        [void]$ysb.AppendLine((Format-YamlItem $cr.Text))
    }
    [void](Write-IfChanged (Join-Path $cDir "$($g.Name).yaml") $ysb.ToString())

    # 写入 Clash 目录 README.md
    $cRawUrl = "$RepoRaw/Rule/Clash/$($g.Name)/$($g.Name).yaml"
    $crm = New-Object System.Text.StringBuilder
    [void]$crm.AppendLine("# $($g.Name) (Clash / Mihomo)`n")
    [void]$crm.AppendLine("- **策略组**：``$($g.Policy)``")
    [void]$crm.AppendLine("- **Behavior**：``$behavior``")
    [void]$crm.AppendLine("- **规则总数**：$($cRules.Count) 条")
    [void]$crm.AppendLine("- **更新时间**：$stamp")
    [void]$crm.AppendLine("- **Raw 链接**：$cRawUrl`n")
    [void]$crm.AppendLine("## Clash / Mihomo 配置`n")
    [void]$crm.AppendLine('```yaml')
    [void]$crm.AppendLine("rule-providers:")
    [void]$crm.AppendLine("  $($g.Name):")
    [void]$crm.AppendLine("    type: http")
    [void]$crm.AppendLine("    behavior: $behavior")
    [void]$crm.AppendLine("    url: `"$cRawUrl`"")
    [void]$crm.AppendLine("    path: ./ruleset/$($g.Name).yaml")
    [void]$crm.AppendLine("    interval: 86400")
    [void]$crm.AppendLine("")
    [void]$crm.AppendLine("rules:")
    [void]$crm.AppendLine("  - RULE-SET,$($g.Name),$($g.Policy)")
    [void]$crm.AppendLine('```')
    [void]$crm.AppendLine('')
    [void]$crm.AppendLine("## 规则统计`n")
    [void]$crm.AppendLine('| 类型 | 数量 |')
    [void]$crm.AppendLine('|---|---:|')
    foreach ($tk in ($cTypeCounts.Keys | Sort-Object)) { [void]$crm.AppendLine("| $tk | $($cTypeCounts[$tk]) |") }
    [void]$crm.AppendLine("| **TOTAL** | **$($cRules.Count)** |`n")
    if ($skipped -gt 0) {
        [void]$crm.AppendLine("> 已自动过滤 Clash/Mihomo rule-provider 不支持的 Surge 专属规则（`USER-AGENT` / `URL-REGEX` / 复合 `OR`）共 **$skipped** 条。`n")
    }
    [void](Write-IfChanged (Join-Path $cDir 'README.md') $crm.ToString())
}

# 通用 Fake-IP 跳过 / Real-IP 域名列表 (不含任何机场或私有域名, 供 Clash / Surge / Egern / Loon 模板共用)
$genericRealIp = @(
    '*.lan', '*.local', '*.localhost', '*.localdomain', '*.home.arpa', '*.direct', '*.test', '*.invalid', '*.example',
    '*.msftconnecttest.com', '*.msftncsi.com', 'detectportal.firefox.com', 'network-test.debian.org',
    '*.pool.ntp.org', '*.ntp.org.cn', '*.time.edu.cn', 'time.nist.gov', 'time1.cloud.tencent.com',
    'time.*.com', 'time.*.gov', 'time.*.edu.cn', 'time.*.apple.com', 'time1.*.com', 'time2.*.com',
    'ntp.*.com', 'ntp1.*.com', 'ntp2.*.com', 'stun.*', '*.stun.*.*', '*.stun.*.*.*', '*.stun.*.*.*.*', '*.stun.*.*.*.*.*',
    'global.turn.twilio.com', 'global.stun.twilio.com', 'teredo.*.*', 'teredo.*.*.*',
    'localhost.*.qq.com', 'localhost.*.weixin.qq.com',
    '*.push.apple.com', 'swscan.apple.com', 'swquery.apple.com', 'swdownload.apple.com', 'swcdn.apple.com', 'swdist.apple.com', 'mesu.apple.com',
    '*.nintendo.net', '*.xboxlive.com', '*.battlenet.com.cn', '*.logon.battle.net', '*.blzstatic.cn', 'xbox.*.microsoft.com', 'xbox.*.*.microsoft.com',
    '*.music.163.com', '*.126.net', '*.kuwo.cn', '*.y.qq.com', '*.music.tc.qq.com', '*.stream.qqmusic.qq.com', '*.music.migu.cn',
    'musicapi.taihe.com', 'music.taihe.com', 'songsearch.kugou.com', 'trackercdn.kugou.com', 'api-jooxtt.sanook.com', 'api.joox.com', 'joox.com',
    '*.mcdn.bilivideo.cn', 'a.w.bilicdn1.com', 'api.bilibili.com', 'www.bilibili.com', 'www.douyu.com', 'activityapi.huya.com', 'activityapi.huya.com.w.cdngslb.com',
    '*.cmpassport.com', '*.wosms.cn', '*.jegotrip.com.cn', '*.icitymobile.mobi', '*.10099.com.cn', '*.microdone.cn',
    'id6.me', 'open.e.189.cn', 'opencloud.wostore.cn', 'id.mail.wo.cn', 'mdn.open.wo.cn', 'hmrz.wo.cn', 'nishub1.10010.com', 'enrichgw.10010.com',
    '*.pingan.com.cn', '*.cmbchina.com'
)
$clashFakeIpFilter = ($genericRealIp | ForEach-Object { $v = if ($_.StartsWith('*.')) { '+.' + $_.Substring(2) } else { $_ }; "'$v'" }) -join ', '
$egernRealIp       = ($genericRealIp | ForEach-Object { "'$_'" }) -join ', '
$surgeRealIp       = $genericRealIp -join ', '

# 写入 Config/clash_rule.yaml (完整通用 Mihomo 模板: 基础设置 + sniffer + dns + proxy-groups + rule-providers + rules)
$configDir = Join-Path $root 'Config'
New-Item -ItemType Directory -Force $configDir | Out-Null
$ccfg = New-Object System.Text.StringBuilder
[void]$ccfg.AppendLine('mixed-port: 7890')
[void]$ccfg.AppendLine('allow-lan: true')
[void]$ccfg.AppendLine('mode: rule')
[void]$ccfg.AppendLine('log-level: info')
[void]$ccfg.AppendLine('ipv6: true')
[void]$ccfg.AppendLine('tcp-concurrent: true')
[void]$ccfg.AppendLine('keep-alive-interval: 30')
[void]$ccfg.AppendLine('keep-alive-idle: 600')
[void]$ccfg.AppendLine('find-process-mode: strict')
[void]$ccfg.AppendLine('geodata-mode: true')
[void]$ccfg.AppendLine('geodata-loader: memconservative')
[void]$ccfg.AppendLine('geosite-matcher: succinct')
[void]$ccfg.AppendLine('profile: { store-selected: true, store-fake-ip: true }')
[void]$ccfg.AppendLine("sniffer: { enable: true, force-dns-mapping: true, parse-pure-ip: true, override-destination: false, sniff: { HTTP: { ports: [80, 8080-8880], override-destination: true }, TLS: { ports: [443, 8443] }, QUIC: { ports: [443, 8443] } }, skip-domain: ['+.push.apple.com', 'Mijia Cloud'] }")
[void]$ccfg.AppendLine('dns:')
[void]$ccfg.AppendLine('  enable: true')
[void]$ccfg.AppendLine('  ipv6: true')
[void]$ccfg.AppendLine("  listen: '0.0.0.0:1053'")
[void]$ccfg.AppendLine('  prefer-h3: false')
[void]$ccfg.AppendLine('  respect-rules: false')
[void]$ccfg.AppendLine('  use-hosts: true')
[void]$ccfg.AppendLine('  use-system-hosts: false')
[void]$ccfg.AppendLine('  enhanced-mode: fake-ip')
[void]$ccfg.AppendLine('  fake-ip-range: 198.18.0.1/16')
[void]$ccfg.AppendLine('  cache-algorithm: arc')
[void]$ccfg.AppendLine('  default-nameserver: [223.5.5.5, 119.29.29.29, 182.254.116.116, 114.114.114.114]')
[void]$ccfg.AppendLine("  nameserver: ['https://cloudflare-dns.com/dns-query#节点选择', 'https://dns.google/dns-query#节点选择']")
[void]$ccfg.AppendLine("  proxy-server-nameserver: ['https://dns.alidns.com/dns-query', 'https://doh.pub/dns-query']")
[void]$ccfg.AppendLine("  direct-nameserver: ['https://dns.alidns.com/dns-query', 'https://doh.pub/dns-query']")
[void]$ccfg.AppendLine('  direct-nameserver-follow-policy: true')
[void]$ccfg.AppendLine('  # 机场专属 DNS 示例 (按需取消注释并替换，支持多个备用 DoH)')
[void]$ccfg.AppendLine('  # proxy-server-nameserver-policy:')
[void]$ccfg.AppendLine("  #   '+.airport.com': ['https://doh1.airport.com/dns-query', 'https://doh2.airport.com/dns-query']")
[void]$ccfg.AppendLine('  nameserver-policy:')
[void]$ccfg.AppendLine("    # 'doh.airport.com': ['https://dns.alidns.com/dns-query', 'https://doh.pub/dns-query']")
[void]$ccfg.AppendLine("    'geosite:cn,private': ['https://dns.alidns.com/dns-query', 'https://doh.pub/dns-query']")
[void]$ccfg.AppendLine("    'rule-set:DouYin,China,Direct,ChinaMax_Domain': ['https://dns.alidns.com/dns-query', 'https://doh.pub/dns-query']")
[void]$ccfg.AppendLine("  fake-ip-filter: [$clashFakeIpFilter]")
[void]$ccfg.AppendLine('')
[void]$ccfg.AppendLine("proxy-providers:")
[void]$ccfg.AppendLine("  机场订阅: { type: http, url: '机场订阅链接', path: ./Proxies/Airport.yaml, interval: 3600, health-check: { enable: true, url: 'http://www.gstatic.com/generate_204', interval: 300 } }")
[void]$ccfg.AppendLine('')
[void]$ccfg.AppendLine("proxy-groups:")
[void]$ccfg.AppendLine("  - { name: 节点选择, type: select, proxies: [自动选择, DIRECT], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Proxy.png }")
[void]$ccfg.AppendLine("  - { name: 自动选择, type: url-test, use: [机场订阅], url: 'http://www.gstatic.com/generate_204', interval: 300, tolerance: 50, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Auto.png }")
[void]$ccfg.AppendLine("  - { name: PT下载, type: select, proxies: [节点选择, 全球直连], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Download.png }")
[void]$ccfg.AppendLine("  - { name: Usenet, type: select, proxies: [节点选择, 全球直连], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Qure.png }")
[void]$ccfg.AppendLine("  - { name: 人工智能, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/ChatGPT.png }")
[void]$ccfg.AppendLine("  - { name: 电报信息, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Telegram.png }")
[void]$ccfg.AppendLine("  - { name: 无损音乐, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Spotify.png }")
[void]$ccfg.AppendLine("  - { name: 油管视频, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/YouTube.png }")
[void]$ccfg.AppendLine("  - { name: 环球影视, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Netflix.png }")
[void]$ccfg.AppendLine("  - { name: 国外抖音, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/TikTok.png }")
[void]$ccfg.AppendLine("  - { name: 谷歌服务, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Google_Search.png }")
[void]$ccfg.AppendLine("  - { name: 苹果服务, type: select, proxies: [全球直连, 节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Apple.png }")
[void]$ccfg.AppendLine("  - { name: 微软服务, type: select, proxies: [全球直连, 节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Microsoft.png }")
[void]$ccfg.AppendLine("  - { name: 金融交易, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/PayPal.png }")
[void]$ccfg.AppendLine("  - { name: 测速软件, type: select, proxies: [全球直连, 节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Speedtest.png }")
[void]$ccfg.AppendLine("  - { name: 数字游戏, type: select, proxies: [全球直连, 节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Game.png }")
[void]$ccfg.AppendLine("  - { name: 全球直连, type: select, proxies: [DIRECT, REJECT], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Direct.png }")
[void]$ccfg.AppendLine("  - { name: 全球拦截, type: select, proxies: [REJECT, DIRECT], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Reject.png }")
[void]$ccfg.AppendLine("  - { name: 漏网之鱼, type: select, proxies: [节点选择, 全球直连, 自动选择], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Final.png }")
[void]$ccfg.AppendLine('')
[void]$ccfg.AppendLine("rule-providers:")
foreach ($g in ($ordered | Sort-Object Name)) {
    if ($g.External) {
        [void]$ccfg.AppendLine("  $($g.Name): { type: http, behavior: classical, format: text, interval: 86400, url: '$($g.Members[0].Url)', path: ./Rules/$($g.Name).list }")
    } else {
        $st = $clashStats[$g.Name]
        $cRawUrl = "$RepoRaw/Rule/Clash/$($g.Name)/$($g.Name).yaml"
        [void]$ccfg.AppendLine("  $($g.Name): { type: http, behavior: $($st.Behavior), interval: 86400, url: '$cRawUrl', path: ./Rules/$($g.Name).yaml }")
    }
}
[void]$ccfg.AppendLine('')
[void]$ccfg.AppendLine("rules:")
foreach ($g in $ordered) {
    $cPol = if ($g.Policy -eq 'REJECT-NO-DROP') { 'REJECT-DROP' } else { $g.Policy }
    if ($g.Name -eq 'ASN.China') {
        [void]$ccfg.AppendLine("  - GEOSITE,private,全球直连")
        [void]$ccfg.AppendLine("  - GEOSITE,cn,全球直连")
    }
    [void]$ccfg.AppendLine("  - RULE-SET,$($g.Name),$cPol")
}
[void]$ccfg.AppendLine("  - GEOIP,CN,DIRECT")
[void]$ccfg.AppendLine("  - MATCH,漏网之鱼")
$clashText = $ccfg.ToString().Replace("`r`n", "`n")
[IO.File]::WriteAllText((Join-Path $configDir 'clash_rule.yaml'), $clashText, $utf8)

# 写入 Config/smartclash_rule.yaml (Mihomo Smart / FlClash 专用模板: 启用 LightGBM + smart 策略组)
$smartText = $clashText
$smartText = $smartText.Replace("ipv6: true`ntcp-concurrent: true", "ipv6: true`nlgbm-auto-update: true`nlgbm-update-interval: 72`nlgbm-url: `"https://github.com/vernesong/mihomo/releases/download/LightGBM-Model/Model.bin`"`ntcp-concurrent: true")
$smartText = $smartText.Replace('profile: { store-selected: true, store-fake-ip: true }', 'profile: { store-selected: true, store-fake-ip: true, smart-collector-size: 100 }')
$smartText = $smartText.Replace("type: url-test, use: [机场订阅], url: 'http://www.gstatic.com/generate_204', interval: 300, tolerance: 50,", "type: smart, use: [机场订阅], url: 'http://www.gstatic.com/generate_204', interval: 300, lazy: false, uselightgbm: true, collectdata: false,")
[IO.File]::WriteAllText((Join-Path $configDir 'smartclash_rule.yaml'), $smartText, $utf8)

# ---------------------------------------------------------------- 6.5 write stash_rule.yaml (完整通用 Stash 官方规范模板)
$stcfg = New-Object System.Text.StringBuilder
[void]$stcfg.AppendLine('mode: rule')
[void]$stcfg.AppendLine('log-level: info')
[void]$stcfg.AppendLine("http: { force-http-engine: ['*:80'], mitm: ['g.cn', '*.google.cn'], url-rewrite: ['^https?://(www\.)?g\.cn https://www.google.com 302', '^https?://(www\.)?google\.cn https://www.google.com 302'] }")
[void]$stcfg.AppendLine('# 如需屏蔽 QUIC (UDP 443) 强制回退 HTTP/2，可取消下方与 rules 中 SCRIPT,quic 的注释')
[void]$stcfg.AppendLine('# script: { shortcuts: { quic: "network == ''udp'' and (dst_port == 443 or dst_port == 4483 or dst_port == 9305)" } }')
[void]$stcfg.AppendLine('hosts:')
[void]$stcfg.AppendLine('  localhost: 127.0.0.1')
[void]$stcfg.AppendLine('  # 机场或自定义域名映射示例 (按需取消注释并替换)')
[void]$stcfg.AppendLine('  # node.airport.com: real.airport.com')
[void]$stcfg.AppendLine('dns:')
[void]$stcfg.AppendLine('  default-nameserver: [223.5.5.5, 119.29.29.29, system]')
[void]$stcfg.AppendLine("  nameserver: ['https://doh.pub/dns-query', 'https://dns.alidns.com/dns-query']")
[void]$stcfg.AppendLine("  proxy-server-nameserver: ['https://dns.alidns.com/dns-query', 'https://doh.pub/dns-query']")
[void]$stcfg.AppendLine('  # 机场专属 DNS 示例 (按需取消注释并替换，支持多个备用 DoH)')
[void]$stcfg.AppendLine('  # proxy-server-nameserver-policy:')
[void]$stcfg.AppendLine("  #   '+.airport.com': ['https://doh1.airport.com/dns-query', 'https://doh2.airport.com/dns-query']")
[void]$stcfg.AppendLine('  nameserver-policy:')
[void]$stcfg.AppendLine("    # 'doh.airport.com': 223.5.5.5")
[void]$stcfg.AppendLine("    '*.apple.com': system")
[void]$stcfg.AppendLine("    '*.icloud.com': system")
[void]$stcfg.AppendLine("    'geosite:cn': ['https://dns.alidns.com/dns-query', 'https://doh.pub/dns-query']")
[void]$stcfg.AppendLine("  fake-ip-filter: [$clashFakeIpFilter]")
[void]$stcfg.AppendLine('')
[void]$stcfg.AppendLine('proxy-providers:')
[void]$stcfg.AppendLine("  机场订阅: { type: http, url: '机场订阅链接', path: ./Proxies/Airport.yaml, interval: 3600, health-check: { enable: true, url: 'http://www.gstatic.com/generate_204', interval: 300 } }")
[void]$stcfg.AppendLine('')
[void]$stcfg.AppendLine('proxy-groups:')
[void]$stcfg.AppendLine("  - { name: 节点选择, type: select, proxies: [自动选择, DIRECT], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Proxy.png }")
[void]$stcfg.AppendLine("  - { name: 自动选择, type: smart, use: [机场订阅], url: 'http://www.gstatic.com/generate_204', interval: 300, lazy: false, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Auto.png }")
[void]$stcfg.AppendLine("  - { name: PT下载, type: select, proxies: [节点选择, 全球直连], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Download.png }")
[void]$stcfg.AppendLine("  - { name: Usenet, type: select, proxies: [节点选择, 全球直连], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Qure.png }")
[void]$stcfg.AppendLine("  - { name: 人工智能, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/ChatGPT.png }")
[void]$stcfg.AppendLine("  - { name: 电报信息, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Telegram.png }")
[void]$stcfg.AppendLine("  - { name: 无损音乐, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Spotify.png }")
[void]$stcfg.AppendLine("  - { name: 油管视频, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/YouTube.png }")
[void]$stcfg.AppendLine("  - { name: 环球影视, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Netflix.png }")
[void]$stcfg.AppendLine("  - { name: 国外抖音, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/TikTok.png }")
[void]$stcfg.AppendLine("  - { name: 谷歌服务, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Google_Search.png }")
[void]$stcfg.AppendLine("  - { name: 苹果服务, type: select, proxies: [全球直连, 节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Apple.png }")
[void]$stcfg.AppendLine("  - { name: 微软服务, type: select, proxies: [全球直连, 节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Microsoft.png }")
[void]$stcfg.AppendLine("  - { name: 金融交易, type: select, proxies: [节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/PayPal.png }")
[void]$stcfg.AppendLine("  - { name: 测速软件, type: select, proxies: [全球直连, 节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Speedtest.png }")
[void]$stcfg.AppendLine("  - { name: 数字游戏, type: select, proxies: [全球直连, 节点选择, 自动选择], use: [机场订阅], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Game.png }")
[void]$stcfg.AppendLine("  - { name: 全球直连, type: select, proxies: [DIRECT, REJECT], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Direct.png }")
[void]$stcfg.AppendLine("  - { name: 全球拦截, type: select, proxies: [REJECT, DIRECT], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Reject.png }")
[void]$stcfg.AppendLine("  - { name: 漏网之鱼, type: select, proxies: [节点选择, 全球直连, 自动选择], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Final.png }")
[void]$stcfg.AppendLine('')
[void]$stcfg.AppendLine('rule-providers:')
foreach ($g in ($ordered | Sort-Object Name)) {
    if ($g.External) {
        [void]$stcfg.AppendLine("  $($g.Name): { behavior: classical, interval: 86400, url: '$($g.Members[0].Url)' }")
    } else {
        $st = $clashStats[$g.Name]
        $cRawUrl = "$RepoRaw/Rule/Clash/$($g.Name)/$($g.Name).yaml"
        [void]$stcfg.AppendLine("  $($g.Name): { behavior: $($st.Behavior), interval: 86400, url: '$cRawUrl' }")
    }
}
[void]$stcfg.AppendLine('')
[void]$stcfg.AppendLine('rules:')
[void]$stcfg.AppendLine('  # - SCRIPT,quic,REJECT,no-track')
foreach ($g in $ordered) {
    $cPol = if ($g.Policy -eq 'REJECT-NO-DROP') { 'REJECT-DROP' } else { $g.Policy }
    [void]$stcfg.AppendLine("  - RULE-SET,$($g.Name),$cPol")
}
[void]$stcfg.AppendLine('  - GEOIP,CN,DIRECT')
[void]$stcfg.AppendLine('  - MATCH,漏网之鱼')
[IO.File]::WriteAllText((Join-Path $configDir 'stash_rule.yaml'), $stcfg.ToString().Replace("`r`n", "`n"), $utf8)

# ---------------------------------------------------------------- 7. write surge_rule.conf
$cfg = New-Object System.Text.StringBuilder
[void]$cfg.AppendLine('[General]')
[void]$cfg.AppendLine('loglevel = notify')
[void]$cfg.AppendLine('show-error-page-for-reject = true')
[void]$cfg.AppendLine('dns-server = 223.5.5.5, 182.254.116.116, 119.29.29.29, 223.6.6.6')
[void]$cfg.AppendLine('encrypted-dns-server = https://1.1.1.1/dns-query, https://8.8.8.8/dns-query')
[void]$cfg.AppendLine('encrypted-dns-follow-outbound-mode = true')
[void]$cfg.AppendLine('encrypted-dns-skip-cert-verification = false')
[void]$cfg.AppendLine('hijack-dns = *:53')
[void]$cfg.AppendLine('allow-dns-svcb = false')
[void]$cfg.AppendLine('skip-proxy = 192.168.0.0/16, 10.0.0.0/8, 172.16.0.0/12, 100.64.0.0/10, 127.0.0.1, localhost, *.local')
[void]$cfg.AppendLine("always-real-ip = $surgeRealIp")
[void]$cfg.AppendLine('allow-wifi-access = true')
[void]$cfg.AppendLine('http-listen = 0.0.0.0:8888')
[void]$cfg.AppendLine('socks5-listen = 0.0.0.0:8889')
[void]$cfg.AppendLine('wifi-access-http-port = 8888')
[void]$cfg.AppendLine('wifi-access-socks5-port = 8889')
[void]$cfg.AppendLine('external-controller-access = 123456@0.0.0.0:6170')
[void]$cfg.AppendLine('internet-test-url = http://www.baidu.com')
[void]$cfg.AppendLine('proxy-test-url = http://cp.cloudflare.com/generate_204')
[void]$cfg.AppendLine('geoip-maxmind-url = https://github.com/Hackl0us/GeoIP2-CN/raw/release/Country.mmdb')
[void]$cfg.AppendLine('test-timeout = 2')
[void]$cfg.AppendLine('exclude-simple-hostnames = true')
[void]$cfg.AppendLine('read-etc-hosts = true')
[void]$cfg.AppendLine('wifi-assist = false')
[void]$cfg.AppendLine('compatibility-mode = 5')
[void]$cfg.AppendLine('hide-vpn-icon = false')
[void]$cfg.AppendLine('all-hybrid = false')
[void]$cfg.AppendLine('ipv6 = true')
[void]$cfg.AppendLine('ipv6-vif = auto')
[void]$cfg.AppendLine('http-api = 123456@0.0.0.0:6171')
[void]$cfg.AppendLine('http-api-tls = false')
[void]$cfg.AppendLine('http-api-web-dashboard = true')
[void]$cfg.AppendLine('use-local-host-item-for-proxy = true')
[void]$cfg.AppendLine('auto-suspend = false')
[void]$cfg.AppendLine('proxy-restricted-to-lan = false')
[void]$cfg.AppendLine('udp-policy-not-supported-behaviour = REJECT')
[void]$cfg.AppendLine('')
[void]$cfg.AppendLine('[Host]')
[void]$cfg.AppendLine('doh.pub = server:119.29.29.29')
[void]$cfg.AppendLine('dns.alidns.com = server:223.5.5.5')
[void]$cfg.AppendLine('# 机场专属 DNS 示例 (按需取消注释并替换)')
[void]$cfg.AppendLine('# doh.airport.com = server:223.5.5.5')
[void]$cfg.AppendLine('# *.airport.com = server:https://doh.airport.com/dns-query')
[void]$cfg.AppendLine("RULE-SET:$RepoRaw/Rule/Surge/AI/AI.list = server:https://1.1.1.1/dns-query")
[void]$cfg.AppendLine("RULE-SET:$RepoRaw/Rule/Surge/Google/Google.list = server:https://1.1.1.1/dns-query")
[void]$cfg.AppendLine("RULE-SET:$RepoRaw/Rule/Surge/Direct/Direct.list = server:https://doh.pub/dns-query")
[void]$cfg.AppendLine("RULE-SET:$RepoRaw/Rule/Surge/DouYin/DouYin.list = server:https://doh.pub/dns-query")
[void]$cfg.AppendLine("RULE-SET:$RepoRaw/Rule/Surge/China/China.list = server:https://doh.pub/dns-query")
[void]$cfg.AppendLine("DOMAIN-SET:$RepoRaw/Rule/Surge/ChinaMax_Domain/ChinaMax_Domain.list = server:https://doh.pub/dns-query")
[void]$cfg.AppendLine('*.cn = server:https://doh.pub/dns-query')
[void]$cfg.AppendLine('*.xn--fiqs8s = server:https://doh.pub/dns-query')
[void]$cfg.AppendLine('')
[void]$cfg.AppendLine('[Proxy Group]')
[void]$cfg.AppendLine('节点选择 = select, 自动选择, 机场订阅, DIRECT, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Proxy.png')
[void]$cfg.AppendLine('自动选择 = url-test, include-other-group=机场订阅, url=http://www.gstatic.com/generate_204, interval=300, tolerance=50, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Auto.png')
[void]$cfg.AppendLine('PT下载 = select, 节点选择, 全球直连, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Download.png')
[void]$cfg.AppendLine('Usenet = select, 节点选择, 全球直连, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Qure.png')
[void]$cfg.AppendLine('人工智能 = select, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/ChatGPT.png')
[void]$cfg.AppendLine('电报信息 = select, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Telegram.png')
[void]$cfg.AppendLine('无损音乐 = select, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Spotify.png')
[void]$cfg.AppendLine('油管视频 = select, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/YouTube.png')
[void]$cfg.AppendLine('环球影视 = select, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Netflix.png')
[void]$cfg.AppendLine('国外抖音 = select, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/TikTok.png')
[void]$cfg.AppendLine('谷歌服务 = select, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Google_Search.png')
[void]$cfg.AppendLine('苹果服务 = select, 全球直连, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Apple.png')
[void]$cfg.AppendLine('微软服务 = select, 全球直连, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Microsoft.png')
[void]$cfg.AppendLine('金融交易 = select, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/PayPal.png')
[void]$cfg.AppendLine('测速软件 = select, 全球直连, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Speedtest.png')
[void]$cfg.AppendLine('数字游戏 = select, 全球直连, 节点选择, 自动选择, include-other-group=机场订阅, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Game.png')
[void]$cfg.AppendLine('全球直连 = select, DIRECT, REJECT, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Direct.png')
[void]$cfg.AppendLine('全球拦截 = select, REJECT, DIRECT, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Reject.png')
[void]$cfg.AppendLine('漏网之鱼 = select, 节点选择, 全球直连, 自动选择, icon-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Final.png')
[void]$cfg.AppendLine('机场订阅 = smart, policy-path=机场订阅链接, update-interval=3600, no-alert=0, hidden=1')
[void]$cfg.AppendLine('')
[void]$cfg.AppendLine('[Rule]')
foreach ($g in $ordered) {
    $url = if ($g.External) { $g.Members[0].Url } else { "$RepoRaw/Rule/Surge/$($g.Name)/$($g.Name).list" }
    $opt = if ($g.Opts) { ",$($g.Opts)" } else { '' }
    [void]$cfg.AppendLine("$($g.Type),$url,$($g.Policy)$opt,update-interval=86400")
}
foreach ($c in $tailComments) { [void]$cfg.AppendLine($c) }
foreach ($t in $tailRules)    { [void]$cfg.AppendLine($t) }
[IO.File]::WriteAllText((Join-Path $configDir 'surge_rule.conf'), $cfg.ToString().Replace("`r`n", "`n"), $utf8)

# ---------------------------------------------------------------- 7.2 write egern_rule.yaml
$ecfg = New-Object System.Text.StringBuilder
[void]$ecfg.AppendLine('ipv6: true')
[void]$ecfg.AppendLine('http_port: 3080')
[void]$ecfg.AppendLine('socks_port: 3090')
[void]$ecfg.AppendLine('allow_external_connections: false')
[void]$ecfg.AppendLine('vif_only: true')
[void]$ecfg.AppendLine("hijack_dns: ['*:53']")
[void]$ecfg.AppendLine('geoip_db_url: https://raw.githubusercontent.com/Loyalsoldier/geoip/release/Country.mmdb')
[void]$ecfg.AppendLine('asn_db_url: https://raw.githubusercontent.com/Loyalsoldier/geoip/release/GeoLite2-ASN.mmdb')
[void]$ecfg.AppendLine('proxy_latency_test_url: http://www.gstatic.com/generate_204')
[void]$ecfg.AppendLine('direct_latency_test_url: http://www.apple.com/library/test/success.html')
[void]$ecfg.AppendLine('compat_route: false')
[void]$ecfg.AppendLine('include_all_networks: false')
[void]$ecfg.AppendLine('include_apns: false')
[void]$ecfg.AppendLine('include_cellular_services: false')
[void]$ecfg.AppendLine('include_local_networks: false')
[void]$ecfg.AppendLine("real_ip_domains: [$egernRealIp]")
[void]$ecfg.AppendLine('')
[void]$ecfg.AppendLine('dns:')
[void]$ecfg.AppendLine('  bootstrap: [223.5.5.5, 119.29.29.29]')
[void]$ecfg.AppendLine('  upstreams:')
[void]$ecfg.AppendLine("    国内DNS: ['quic://223.5.5.5:853', 'https://223.5.5.5/dns-query', 'https://doh.pub/dns-query']")
[void]$ecfg.AppendLine("    国外DNS: ['https://dns.google/dns-query', 'https://cloudflare-dns.com/dns-query']")
[void]$ecfg.AppendLine("    # 机场DNS: ['https://doh.airport.com/dns-query']")
[void]$ecfg.AppendLine('  forward:')
[void]$ecfg.AppendLine('    # 机场专属 DNS 示例 (按需取消注释并替换, 并在 upstreams 中添加对应名称)')
[void]$ecfg.AppendLine("    # - domain: { match: 'doh.airport.com', value: 国内DNS }")
[void]$ecfg.AppendLine("    # - domain_suffix: { match: 'airport.com', value: 机场DNS }")
[void]$ecfg.AppendLine("    - domain_suffix: { match: 'cn', value: 国内DNS }")
[void]$ecfg.AppendLine("    - domain_suffix: { match: 'xn--fiqs8s', value: 国内DNS }")
[void]$ecfg.AppendLine("    - proxy_rule_set: { match: $RepoRaw/Rule/Surge/DouYin/DouYin.list, value: 国内DNS, update_interval: 86400 }")
[void]$ecfg.AppendLine("    - proxy_rule_set: { match: $RepoRaw/Rule/Surge/Direct/Direct.list, value: 国内DNS, update_interval: 86400 }")
[void]$ecfg.AppendLine("    - proxy_rule_set: { match: $RepoRaw/Rule/Surge/China/China.list, value: 国内DNS, update_interval: 86400 }")
[void]$ecfg.AppendLine("    - proxy_rule_set: { match: $RepoRaw/Rule/Surge/ChinaMax_Domain/ChinaMax_Domain_Egern.yaml, value: 国内DNS, update_interval: 86400 }")
[void]$ecfg.AppendLine("    - domain_wildcard: { match: '*', value: 国外DNS }")
[void]$ecfg.AppendLine('  hosts: { localhost: 127.0.0.1 }')
[void]$ecfg.AppendLine('')
[void]$ecfg.AppendLine('policy_groups:')
[void]$ecfg.AppendLine('- { select: { name: 节点选择, policies: [自动选择, 机场订阅, DIRECT], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Proxy.png } }')
[void]$ecfg.AppendLine('- { auto_test: { name: 自动选择, policies: [机场订阅], flatten: true, url: http://www.gstatic.com/generate_204, interval: 300, tolerance: 50, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Auto.png } }')
[void]$ecfg.AppendLine('- { select: { name: PT下载, policies: [节点选择, 全球直连, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Download.png } }')
[void]$ecfg.AppendLine('- { select: { name: Usenet, policies: [节点选择, 全球直连, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Qure.png } }')
[void]$ecfg.AppendLine('- { select: { name: 人工智能, policies: [节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/ChatGPT.png } }')
[void]$ecfg.AppendLine('- { select: { name: 电报信息, policies: [节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Telegram.png } }')
[void]$ecfg.AppendLine('- { select: { name: 无损音乐, policies: [节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Spotify.png } }')
[void]$ecfg.AppendLine('- { select: { name: 油管视频, policies: [节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/YouTube.png } }')
[void]$ecfg.AppendLine('- { select: { name: 环球影视, policies: [节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Netflix.png } }')
[void]$ecfg.AppendLine('- { select: { name: 国外抖音, policies: [节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/TikTok.png } }')
[void]$ecfg.AppendLine('- { select: { name: 谷歌服务, policies: [节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Google_Search.png } }')
[void]$ecfg.AppendLine('- { select: { name: 苹果服务, policies: [全球直连, 节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Apple.png } }')
[void]$ecfg.AppendLine('- { select: { name: 微软服务, policies: [全球直连, 节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Microsoft.png } }')
[void]$ecfg.AppendLine('- { select: { name: 金融交易, policies: [节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/PayPal.png } }')
[void]$ecfg.AppendLine('- { select: { name: 测速软件, policies: [全球直连, 节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Speedtest.png } }')
[void]$ecfg.AppendLine('- { select: { name: 数字游戏, policies: [全球直连, 节点选择, 自动选择, 机场订阅], flatten: true, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Game.png } }')
[void]$ecfg.AppendLine('- { select: { name: 全球直连, policies: [DIRECT, REJECT], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Direct.png } }')
[void]$ecfg.AppendLine('- { select: { name: 全球拦截, policies: [REJECT, DIRECT], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Reject.png } }')
[void]$ecfg.AppendLine('- { select: { name: 漏网之鱼, policies: [节点选择, 全球直连, 自动选择], icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Final.png } }')
[void]$ecfg.AppendLine("- { external: { name: 机场订阅, type: select, urls: ['机场订阅链接'], update_interval: 3600, icon: https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Proxy.png, hidden: true } }")
[void]$ecfg.AppendLine('')
[void]$ecfg.AppendLine('rules:')
[void]$ecfg.AppendLine('- { ip_cidr: { match: 223.5.5.5/32, policy: DIRECT } }')
[void]$ecfg.AppendLine('- { ip_cidr: { match: 119.29.29.29/32, policy: DIRECT } }')
[void]$ecfg.AppendLine('- { domain: { match: doh.pub, policy: DIRECT } }')
[void]$ecfg.AppendLine('- { domain: { match: dns.google, policy: 节点选择 } }')
[void]$ecfg.AppendLine('- { domain: { match: cloudflare-dns.com, policy: 节点选择 } }')
foreach ($g in $ordered) {
    $url  = if ($g.External) { $g.Members[0].Url } elseif ($g.Type -eq 'DOMAIN-SET') { "$RepoRaw/Rule/Surge/$($g.Name)/$($g.Name)_Egern.yaml" } else { "$RepoRaw/Rule/Surge/$($g.Name)/$($g.Name).list" }
    $ePol = if ($g.Policy -eq 'REJECT-NO-DROP') { 'REJECT' } else { $g.Policy }
    [void]$ecfg.AppendLine("- { rule_set: { match: $url, policy: $ePol } }")
}
[void]$ecfg.AppendLine('- { geoip: { match: CN, policy: DIRECT } }')
[void]$ecfg.AppendLine('- { default: { policy: 漏网之鱼 } }')
[IO.File]::WriteAllText((Join-Path $configDir 'egern_rule.yaml'), $ecfg.ToString().Replace("`r`n", "`n"), $utf8)

# ---------------------------------------------------------------- 7.3 write loon_rule.conf
$lcfg = New-Object System.Text.StringBuilder
[void]$lcfg.AppendLine('[General]')
[void]$lcfg.AppendLine('disable-stun = true')
[void]$lcfg.AppendLine('sni-sniffing = true')
[void]$lcfg.AppendLine('ip-mode = dual')
[void]$lcfg.AppendLine('hijack-dns = *:53')
[void]$lcfg.AppendLine('doh-server = https://doh.pub/dns-query,https://dns.alidns.com/dns-query')
[void]$lcfg.AppendLine('dns-server = 119.29.29.29,182.254.116.116,223.5.5.5,223.6.6.6')
[void]$lcfg.AppendLine("real-ip = $surgeRealIp")
[void]$lcfg.AppendLine('skip-proxy = 10.0.0.0/8,172.16.0.0/12,192.168.0.0/16,localhost,*.local,e.crashlytics.com,*.cmpassport.com,*.jegotrip.com.cn,*.icitymobile.mobi,id6.me,*.pingan.com.cn,*.cmbchina.com')
[void]$lcfg.AppendLine('bypass-tun = 10.0.0.0/8,100.64.0.0/10,127.0.0.0/8,169.254.0.0/16,172.16.0.0/12,192.0.0.0/24,192.0.2.0/24,192.88.99.0/24,198.51.100.0/24,203.0.113.0/24,224.0.0.0/4,255.255.255.255/32')
[void]$lcfg.AppendLine('allow-wifi-access = false')
[void]$lcfg.AppendLine('wifi-access-http-port = 7222')
[void]$lcfg.AppendLine('wifi-access-socks5-port = 7221')
[void]$lcfg.AppendLine('proxy-test-url = http://www.gstatic.com/generate_204')
[void]$lcfg.AppendLine('internet-test-url = http://wifi.vivo.com.cn/generate_204')
[void]$lcfg.AppendLine('test-timeout = 2')
[void]$lcfg.AppendLine('interface-mode = auto')
[void]$lcfg.AppendLine('switch-node-after-failure-times = 3')
[void]$lcfg.AppendLine('')
[void]$lcfg.AppendLine('[Host]')
[void]$lcfg.AppendLine('*.taobao.com = server:223.5.5.5')
[void]$lcfg.AppendLine('*.tmall.com = server:223.5.5.5')
[void]$lcfg.AppendLine('*.jd.com = server:119.29.29.29')
[void]$lcfg.AppendLine('*.qq.com = server:119.29.29.29')
[void]$lcfg.AppendLine('*.tencent.com = server:119.29.29.29')
[void]$lcfg.AppendLine('*.alicdn.com = server:223.5.5.5')
[void]$lcfg.AppendLine('*.aliyun.com = server:223.5.5.5')
[void]$lcfg.AppendLine('*.weixin.com = server:119.29.29.29')
[void]$lcfg.AppendLine('*.163.com = server:119.29.29.29')
[void]$lcfg.AppendLine('*.126.com = server:119.29.29.29')
[void]$lcfg.AppendLine('*.126.net = server:119.29.29.29')
[void]$lcfg.AppendLine('*.127.net = server:119.29.29.29')
[void]$lcfg.AppendLine('*.netease.com = server:119.29.29.29')
[void]$lcfg.AppendLine('*.mi.com = server:119.29.29.29')
[void]$lcfg.AppendLine('*.xiaomi.com = server:119.29.29.29')
[void]$lcfg.AppendLine('*.bilibili.com = server:119.29.29.29')
[void]$lcfg.AppendLine('*testflight.apple.com = server:8.8.4.4')
[void]$lcfg.AppendLine('mtalk.google.com = 108.177.125.188')
[void]$lcfg.AppendLine('dl.google.com = server:119.29.29.29')
[void]$lcfg.AppendLine('dl.l.google.com = server:119.29.29.29')
[void]$lcfg.AppendLine('# 机场专属 DNS 示例 (按需取消注释并替换)')
[void]$lcfg.AppendLine('# *.airport.com = server:https://doh.airport.com/dns-query')
[void]$lcfg.AppendLine('')
[void]$lcfg.AppendLine('[Remote Proxy]')
[void]$lcfg.AppendLine('机场订阅 = 机场订阅链接,udp=true,block-quic=true,fast-open=true,vmess-aead=false,skip-cert-verify=default,enabled=true,flexible-sni=true')
[void]$lcfg.AppendLine('')
[void]$lcfg.AppendLine('[Proxy Group]')
[void]$lcfg.AppendLine('节点选择 = select,自动选择,机场订阅,DIRECT,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Proxy.png')
[void]$lcfg.AppendLine('自动选择 = url-test,机场订阅,url=http://www.gstatic.com/generate_204,interval=300,tolerance=50,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Auto.png')
[void]$lcfg.AppendLine('PT下载 = select,节点选择,全球直连,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Download.png')
[void]$lcfg.AppendLine('Usenet = select,节点选择,全球直连,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Qure.png')
[void]$lcfg.AppendLine('人工智能 = select,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/ChatGPT.png')
[void]$lcfg.AppendLine('电报信息 = select,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Telegram.png')
[void]$lcfg.AppendLine('无损音乐 = select,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Spotify.png')
[void]$lcfg.AppendLine('油管视频 = select,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/YouTube.png')
[void]$lcfg.AppendLine('环球影视 = select,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Netflix.png')
[void]$lcfg.AppendLine('国外抖音 = select,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/TikTok.png')
[void]$lcfg.AppendLine('谷歌服务 = select,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Google_Search.png')
[void]$lcfg.AppendLine('苹果服务 = select,全球直连,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Apple.png')
[void]$lcfg.AppendLine('微软服务 = select,全球直连,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Microsoft.png')
[void]$lcfg.AppendLine('金融交易 = select,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/PayPal.png')
[void]$lcfg.AppendLine('测速软件 = select,全球直连,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Speedtest.png')
[void]$lcfg.AppendLine('数字游戏 = select,全球直连,节点选择,自动选择,机场订阅,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Game.png')
[void]$lcfg.AppendLine('全球直连 = select,DIRECT,REJECT,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Direct.png')
[void]$lcfg.AppendLine('全球拦截 = select,REJECT,DIRECT,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Reject.png')
[void]$lcfg.AppendLine('漏网之鱼 = select,节点选择,全球直连,自动选择,img-url=https://raw.githubusercontent.com/Koolson/Qure/master/IconSet/Color/Final.png')
[void]$lcfg.AppendLine('')
[void]$lcfg.AppendLine('[Remote Rule]')
foreach ($g in $ordered) {
    $url  = if ($g.External) { $g.Members[0].Url } else { "$RepoRaw/Rule/Surge/$($g.Name)/$($g.Name).list" }
    $lPol = if ($g.Policy -eq 'REJECT-NO-DROP') { 'REJECT-DROP' } else { $g.Policy }
    [void]$lcfg.AppendLine("$url, policy=$lPol, tag=$($g.Name), enabled=true")
}
[void]$lcfg.AppendLine('')
[void]$lcfg.AppendLine('[Rule]')
[void]$lcfg.AppendLine('GEOIP,CN,DIRECT')
[void]$lcfg.AppendLine('FINAL,漏网之鱼')
[IO.File]::WriteAllText((Join-Path $configDir 'loon_rule.conf'), $lcfg.ToString().Replace("`r`n", "`n"), $utf8)

# ---------------------------------------------------------------- 7.5 write root README.md
$rootRm = New-Object System.Text.StringBuilder
[void]$rootRm.AppendLine("# PrismRule`n")
[void]$rootRm.AppendLine("自用精简合并分流规则库，同时提供 **Surge**、**Clash / Mihomo**、**Stash**、**Egern** 与 **Loon** 规则集及配置模板。`n")
$hostedCount = @($ordered | Where-Object { -not $_.External }).Count
$extCount    = @($ordered | Where-Object External).Count
$countDesc   = if ($extCount -gt 0) { "本库托管 $hostedCount 个 + 外部直链 $extCount 个" } else { "全部 $hostedCount 个均由本库托管并跟随上游自动更新" }
[void]$rootRm.AppendLine("- 原 $($entries.Count) 个零散规则集按策略组合并精简为 **$($ordered.Count)** 个（$countDesc）。")
[void]$rootRm.AppendLine("- 三大厂规则（`Apple` / `Microsoft` / `Google`）已自动剔除已拆分的子服务规则（`AppleMusic`、`AppleTV`、`YouTube`、`Gemini`、`Copilot`、`GitHub`、`Xbox`）。")
[void]$rootRm.AppendLine("- 完整配置模板（位于 [Config/](./Config)）：Surge 见 [surge_rule.conf](./Config/surge_rule.conf)，Clash / Mihomo 见 [clash_rule.yaml](./Config/clash_rule.yaml)，Mihomo Smart / FlClash 见 [smartclash_rule.yaml](./Config/smartclash_rule.yaml)，Stash 见 [stash_rule.yaml](./Config/stash_rule.yaml)，Egern 见 [egern_rule.yaml](./Config/egern_rule.yaml)，Loon 见 [loon_rule.conf](./Config/loon_rule.conf)，合并明细见 [REPORT.md](./REPORT.md)，自动增删记录见 [CHANGELOG.md](./CHANGELOG.md)。`n")
[void]$rootRm.AppendLine("## 规则集目录`n")
[void]$rootRm.AppendLine('| 规则集 | 策略组 | Surge | Clash / Mihomo |')
[void]$rootRm.AppendLine('|---|---|---|---|')
foreach ($g in $ordered) {
    if ($g.External) {
        [void]$rootRm.AppendLine("| $($g.Name) | $($g.Policy) | [外部直链]($($g.Members[0].Url)) ($($g.Out.Count)) | [外部直链]($($g.Members[0].Url)) |")
    } else {
        $sDir = "./Rule/Surge/$($g.Name)"
        $sRaw = "$RepoRaw/Rule/Surge/$($g.Name)/$($g.Name).list"
        $cDir = "./Rule/Clash/$($g.Name)"
        $cRaw = "$RepoRaw/Rule/Clash/$($g.Name)/$($g.Name).yaml"
        $st   = $clashStats[$g.Name]
        [void]$rootRm.AppendLine("| $($g.Name) | $($g.Policy) | [目录]($sDir) · [raw]($sRaw) ($($g.Out.Count)) | [目录]($cDir) · [raw]($cRaw) ($($st.Count), $($st.Behavior)) |")
    }
}
[IO.File]::WriteAllText((Join-Path $root 'README.md'), $rootRm.ToString().Replace("`r`n", "`n"), $utf8)

# ---------------------------------------------------------------- 8. write REPORT.md
$rp = New-Object System.Text.StringBuilder
[void]$rp.AppendLine("# 合并报告`n`n生成时间: $stamp`n")
[void]$rp.AppendLine("原规则集: $($entries.Count) 个 → 合并后: $($ordered.Count) 个（$countDesc）`n")
[void]$rp.AppendLine('| 文件 | 策略 | 来源数 | 原规则 | 组内去重 | 参考库补充 | 剔除子服务 | 输出 |')
[void]$rp.AppendLine('|---|---|---|---|---|---|---|---|')
foreach ($g in $ordered) {
    $tag = if ($g.External) { ' (外部直链)' } elseif ($g.Members.Count -eq 1 -and $g.RefAddCount -eq 0) { ' (未合并)' } else { '' }
    [void]$rp.AppendLine("| $($g.Name)$tag | $($g.Policy) | $($g.Members.Count) | $($g.InCount) | $($g.DupCount) | +$($g.RefAddCount) | -$($g.SubCount) | **$($g.Out.Count)** |")
}
[void]$rp.AppendLine("`n## 合并组成`n")
foreach ($g in ($ordered | Where-Object { $_.Members.Count -gt 1 })) {
    [void]$rp.AppendLine("- **$($g.Name)** ($($g.Policy)): " + (($g.Members | ForEach-Object Name) -join ', '))
}
[void]$rp.AppendLine("`n## 从大厂合集中剔除的子服务规则`n")
foreach ($k in $subtractFrom.Keys) {
    $cnt = if ($subDetails.ContainsKey($k)) { $subDetails[$k].Count } else { 0 }
    [void]$rp.AppendLine("### $k (剔除 $($subtractFrom[$k] -join ', ') 共 $cnt 条)`n")
    if ($cnt) { foreach ($line in ($subDetails[$k] | Sort-Object)) { [void]$rp.AppendLine("- ``$line``") }; [void]$rp.AppendLine('') }
    else { [void]$rp.AppendLine("无重叠。`n") }
}
[void]$rp.AppendLine("`n## 自定义规则汇总与跨组冲突检查`n")
if ($customSummary.Count -eq 0) {
    [void]$rp.AppendLine("当前无自定义增删记录。`n")
} else {
    foreach ($cs in $customSummary) {
        [void]$rp.AppendLine("### $($cs.Name) ($($cs.Policy))`n")
        if ($cs.Added.Count -gt 0) {
            [void]$rp.AppendLine("- **已新增 ($($cs.Added.Count))**：" + (($cs.Added | ForEach-Object { "``$_``" }) -join '、'))
        }
        if ($cs.Deleted.Count -gt 0) {
            [void]$rp.AppendLine("- **已删除 ($($cs.Deleted.Count))**：" + (($cs.Deleted | ForEach-Object { "``$_``" }) -join '、'))
        }
        [void]$rp.AppendLine('')
    }
    # 检查自定义新增规则是否被排在更前面的规则集提前命中
    $earlierKeyOwner = New-Object 'System.Collections.Generic.Dictionary[string,string]'
    $earlierSufOwner = New-Object 'System.Collections.Generic.Dictionary[string,string]'
    $customMap = @{}
    foreach ($cs in $customSummary) { $customMap[$cs.Name] = $cs }
    $conflicts = New-Object System.Collections.Generic.List[string]
    foreach ($g in $ordered) {
        if ($customMap.ContainsKey($g.Name)) {
            $cs = $customMap[$g.Name]
            foreach ($rawAdd in $cs.Added) {
                $pr = Parse-RuleLine $rawAdd $cs.Type
                if (-not $pr) { continue }
                $hitBy = $null
                if ($earlierKeyOwner.ContainsKey($pr.Key)) {
                    $hitBy = $earlierKeyOwner[$pr.Key]
                } elseif ($pr.Type -in 'DOMAIN', 'DOMAIN-SUFFIX') {
                    $dom = $pr.Val
                    while ($true) {
                        if ($earlierSufOwner.ContainsKey($dom)) { $hitBy = $earlierSufOwner[$dom]; break }
                        $dot = $dom.IndexOf('.')
                        if ($dot -lt 0) { break }
                        $dom = $dom.Substring($dot + 1)
                    }
                }
                if ($hitBy) {
                    $conflicts.Add("- **$($g.Name)** ($($g.Policy)) 新增的 ``$rawAdd`` 会被排在前面的 **$hitBy** 提前命中（如需生效，请在对应前置规则集的 ``Custom/*.list`` 中用 ``-$rawAdd`` 删除）")
                }
            }
        }
        $ownerLabel = "$($g.Name) ($($g.Policy))"
        foreach ($r in $g.Out) {
            if (-not $earlierKeyOwner.ContainsKey($r.Key)) { $earlierKeyOwner[$r.Key] = $ownerLabel }
            if ($r.Type -eq 'DOMAIN-SUFFIX' -and -not $earlierSufOwner.ContainsKey($r.Val)) { $earlierSufOwner[$r.Val] = $ownerLabel }
        }
    }
    if ($conflicts.Count -gt 0) {
        [void]$rp.AppendLine("### 跨组冲突提醒 ($($conflicts.Count) 条)`n")
        foreach ($cf in $conflicts) { [void]$rp.AppendLine($cf) }
        [void]$rp.AppendLine('')
    } else {
        [void]$rp.AppendLine("跨组冲突检查：无冲突。`n")
    }
}
[void](Write-IfChanged (Join-Path $root 'REPORT.md') $rp.ToString())

# ---------------------------------------------------------------- 8.5 update CHANGELOG.md (按时间倒序追加本次规则增删记录, 仅保留最近 60 次)
if ($changelogEntries.Count -gt 0) {
    $clPath = Join-Path $root 'CHANGELOG.md'
    $clHeader = "# 规则变更日志`n`n记录每次自动更新与手动增删的具体规则变动（北京时间 UTC+8，仅保留最近 60 次记录）。`n"
    $newBlock = New-Object System.Text.StringBuilder
    [void]$newBlock.AppendLine("## $stampCN`n")
    $maxShow = 50
    foreach ($ce in $changelogEntries) {
        [void]$newBlock.AppendLine("### $($ce.Name) ($($ce.Policy)) [+$($ce.Added.Count) / -$($ce.Removed.Count)]`n")
        if ($ce.Added.Count -gt 0) {
            $showAdd = if ($ce.Added.Count -gt $maxShow) { $ce.Added[0..($maxShow - 1)] } else { $ce.Added }
            foreach ($a in $showAdd) { [void]$newBlock.AppendLine("- ``+ $a``") }
            if ($ce.Added.Count -gt $maxShow) { [void]$newBlock.AppendLine("- *... 其余新增 $($ce.Added.Count - $maxShow) 条省略（完整记录见对应 Git Commit）*") }
        }
        if ($ce.Removed.Count -gt 0) {
            $showRem = if ($ce.Removed.Count -gt $maxShow) { $ce.Removed[0..($maxShow - 1)] } else { $ce.Removed }
            foreach ($rmItem in $showRem) { [void]$newBlock.AppendLine("- ``- $rmItem``") }
            if ($ce.Removed.Count -gt $maxShow) { [void]$newBlock.AppendLine("- *... 其余删除 $($ce.Removed.Count - $maxShow) 条省略（完整记录见对应 Git Commit）*") }
        }
        [void]$newBlock.AppendLine('')
    }
    $existingBlocks = @()
    if (Test-Path $clPath) {
        $oldCl = [IO.File]::ReadAllText($clPath, $utf8).Replace("`r`n", "`n")
        $mIdx = $oldCl.IndexOf("`n## ")
        if ($mIdx -ge 0) {
            $body = $oldCl.Substring($mIdx + 1).Trim()
            $existingBlocks = @([regex]::Split($body, '(?m)(?=^## )') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        }
    }
    $allBlocks = @($newBlock.ToString().TrimEnd()) + @($existingBlocks | Select-Object -First 59)
    $finalCl = $clHeader + "`n" + ($allBlocks -join "`n`n") + "`n"
    [IO.File]::WriteAllText($clPath, $finalCl, $utf8)
}

Write-Output ("OK: entries={0} -> groups={1} (hosted={2})" -f $entries.Count, $ordered.Count, (@($ordered | Where-Object { -not $_.External }).Count))
