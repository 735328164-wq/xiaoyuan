# 把后台页面发布到 GitHub Pages（735328164-wq/xiaoyuan）
# 用法：
#   $env:GH_TOKEN = "ghp_xxx"            # 或 -Token "ghp_xxx"
#   .\publish_pages.ps1                  # 默认发 admin.html
#   .\publish_pages.ps1 -Files admin.html,express.html
# 说明：走 GitHub Contents API，不需要本地 git 仓库；同名文件会被覆盖，commit 里带说明。

param(
  [string]$Token = $env:GH_TOKEN,
  [string]$Owner = "735328164-wq",
  [string]$Repo  = "xiaoyuan",
  [string[]]$Files = @("admin.html"),
  [string]$Message = "后台：新增「评价」管理（列表 / 手动添加 / 删除）"
)

$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path

if (-not $Token) { throw "缺少 GitHub token：先设置 `$env:GH_TOKEN 或传 -Token" }

$api = "https://api.github.com/repos/$Owner/$Repo"
$headers = @{
  Authorization        = "Bearer $Token"
  Accept               = "application/vnd.github+json"
  "User-Agent"         = "xiaoyuan-publish"
  "X-GitHub-Api-Version" = "2022-11-28"
}

# 分支自动探测
$repoInfo = Invoke-RestMethod -Uri $api -Headers $headers -Method Get
$branch = $repoInfo.default_branch
Write-Host "仓库 $Owner/$Repo，默认分支 $branch"

foreach ($f in $Files) {
  $local = Join-Path $here $f
  if (-not (Test-Path $local)) { Write-Warning "跳过（本地没有）：$f"; continue }

  $path = $f -replace '\\', '/'
  $sha = $null
  try {
    $cur = Invoke-RestMethod -Uri "$api/contents/$path`?ref=$branch" -Headers $headers -Method Get
    $sha = $cur.sha
  } catch {
    Write-Host "  $path 远端还不存在，将新建"
  }

  $bytes = [System.IO.File]::ReadAllBytes($local)
  $body = @{
    message = $Message
    branch  = $branch
    content = [Convert]::ToBase64String($bytes)
  }
  if ($sha) { $body.sha = $sha }

  $json = $body | ConvertTo-Json -Depth 5 -Compress
  $res = Invoke-RestMethod -Uri "$api/contents/$path" -Headers $headers -Method Put -Body $json -ContentType "application/json"
  Write-Host ("  已提交 " + $path + " → commit " + $res.commit.sha.Substring(0, 7) + "（" + [math]::Round($bytes.Length / 1KB, 1) + " KB）")
}

Write-Host "`nGitHub Pages 通常 30~90 秒后生效："
Write-Host "  https://$Owner.github.io/$Repo/admin.html"