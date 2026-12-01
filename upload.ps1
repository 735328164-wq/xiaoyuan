# 校小鹿后台 · 一键上传到 GitHub Pages
# 用法：双击「上传后台.bat」，或者在本目录执行 .\上传后台.ps1
#
# 第一次运行会让你粘贴一次 GitHub token，之后存在用户目录里，不再问。
# token 生成地址：https://github.com/settings/tokens
#   选 Fine-grained token → Repository access 选 xiaoyuan
#   Permissions → Contents: Read and write

$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$tokenFile = "$env:USERPROFILE\.xiaoyuan-gh-token"
$repo = "https://github.com/735328164-wq/xiaoyuan.git"

function Say($msg, $color) {
  if ($color) { Write-Host $msg -ForegroundColor $color } else { Write-Host $msg }
}

Say ""
Say "════════════════════════════════════════" Cyan
Say "  校小鹿后台 · 上传到 GitHub Pages" Cyan
Say "════════════════════════════════════════" Cyan
Say ""

Set-Location $here

# ---------- 1. 拿 token ----------
$token = ""
if (Test-Path $tokenFile) {
  $token = (Get-Content $tokenFile -Raw).Trim()
}

if (-not $token) {
  Say "第一次使用，需要一个 GitHub token。" Yellow
  Say ""
  Say "  打开 https://github.com/settings/tokens"
  Say "  点 Generate new token → Fine-grained token"
  Say "  Repository access 勾 xiaoyuan"
  Say "  Permissions → Contents 选 Read and write"
  Say ""
  Say "把生成的那串（ghp_ 或 github_pat_ 开头）粘到这里：" Yellow
  $token = Read-Host "token"
  $token = $token.Trim()
  if (-not $token) { Say "没输入，退出。" Red; exit 1 }
  Set-Content -Path $tokenFile -Value $token -NoNewline -Encoding ascii
  Say "已保存到 $tokenFile（下次不用再输）" Green
  Say ""
}

# ---------- 2. 确保 git 配置正确 ----------
git config --global http.version HTTP/1.1 2>$null | Out-Null
git config user.name "735328164-wq" 2>$null | Out-Null
git config user.email "735328164-wq@users.noreply.github.com" 2>$null | Out-Null
git config core.quotepath false 2>$null | Out-Null

# ---------- 3. 看有没有改动 ----------
$status = git status --porcelain
if (-not $status) {
  Say "没有文件变化，不用上传。" Gray
  Say ""
  Say "（如果你刚改过文件，确认改的是这个目录下的：$here）" Gray
  Start-Sleep -Seconds 2
  exit 0
}

Say "要上传的改动：" Cyan
$status | ForEach-Object { Say "  $_" }
Say ""

# ---------- 4. 提交 ----------
$stamp = Get-Date -Format "MM-dd HH:mm"
git add -A 2>$null
git commit -q -m "更新 $stamp" 2>$null
if ($LASTEXITCODE -ne 0) {
  Say "提交失败，看看上面的报错。" Red
  exit 1
}
Say "✅ 已提交" Green

# ---------- 5. 推送 ----------
Say ""
Say "正在上传…" Cyan

# 用带 token 的地址推，避免弹密码框
$pushUrl = $repo -replace "https://", "https://$token@"
$result = git push --force-with-lease $pushUrl main 2>&1
$code = $LASTEXITCODE

if ($code -eq 0) {
  Say ""
  Say "✅ 上传成功" Green
  Say ""
  Say "等 30~90 秒生效，然后刷新："
  Say "  https://735328164-wq.github.io/xiaoyuan/admin.html" Cyan
  Say ""
  # 顺手打开浏览器
  $open = Read-Host "现在打开看看？(y/n)"
  if ($open -eq "y") { Start-Process "https://735328164-wq.github.io/xiaoyuan/admin.html" }
} else {
  Say ""
  Say "❌ 上传失败" Red
  $result | ForEach-Object { Say "  $_" }
  Say ""
  if ($result -match "401|403|Bad credentials|Authentication failed") {
    Say "token 可能失效或权限不对。" Yellow
    Say "删掉 $tokenFile 再运行一次，重新输入新 token。" Yellow
  } elseif ($result -match "Connection|reset|timeout") {
    Say "网络问题。再运行一次通常就好了。" Yellow
  }
}
Say ""
Read-Host "按回车关闭"
