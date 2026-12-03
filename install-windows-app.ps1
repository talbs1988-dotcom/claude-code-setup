# ════════════════════════════════════════════════════════════
#  קורס קלוד קוד ביזנס — התקנה למחשבי Windows, גרסת האפליקציה
#  עותק של install-windows.ps1 בלי VS Code ובלי התוספים שלו.
#  עובדים באפליקציה של Claude (לשונית Code), וקלוד מריץ את הקובץ הזה בעצמו.
#  מתקין: Git · Node · Claude Code (הפקודה claude) · jq (לפקודת האבטחה)
#  משתמש ב-winget (מנהל ההתקנות המובנה של Windows)
#  כל שלב נבדק בפועל — בסוף יש בדיקת אמת של כל הכלים
# ════════════════════════════════════════════════════════════

# מבטיח שהעברית תוצג נכון בחלון
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
$ErrorActionPreference = "Continue"

function Step($m) { Write-Host "`n> $m" -ForegroundColor Blue }
function Ok($m)   { Write-Host "OK   $m" -ForegroundColor Green }
function Warn($m) { Write-Host "..   $m" -ForegroundColor Yellow }
function Bad($m)  { Write-Host "לא   $m" -ForegroundColor Red }

# מרענן את ה-PATH כדי שפקודות שזה עתה הותקנו יהיו זמינות מיד
function Refresh-Path {
  $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" +
              [System.Environment]::GetEnvironmentVariable("Path","User") + ";" +
              "$env:APPDATA\npm;$env:USERPROFILE\.local\bin"
}

# בודק שהפקודה claude באמת רצה, ולא רק שהיא קיימת. בודק כל עותק שנמצא
function Test-Claude {
  Refresh-Path
  foreach ($c in @(Get-Command claude.cmd, claude.exe -All -ErrorAction SilentlyContinue)) {
    $global:LASTEXITCODE = 1
    try { $v = & $c.Source --version 2>$null } catch { continue }
    if ($LASTEXITCODE -eq 0 -and "$v" -match '\d+\.\d+\.\d+') { return $true }
  }
  return $false
}

# מוסיף תיקייה ל-PATH הקבוע של המשתמש, כדי שהאפליקציה תמצא אותה גם אחרי פתיחה מחדש
function Add-UserPath($dir) {
  $u = [Environment]::GetEnvironmentVariable('Path','User'); if (-not $u) { $u = '' }
  if (($u -split ';') -notcontains $dir) {
    [Environment]::SetEnvironmentVariable('Path', (($u.TrimEnd(';') + ';' + $dir).TrimStart(';')), 'User')
  }
}

Write-Host ""
Write-Host "════════════════════════════════════════════" -ForegroundColor Blue
Write-Host "   ברוכים הבאים לקורס קלוד קוד ביזנס" -ForegroundColor Blue
Write-Host "   מתקינים את הכלים — זה לוקח כמה דקות" -ForegroundColor Blue
Write-Host "════════════════════════════════════════════" -ForegroundColor Blue
Write-Host ""

# ── 0. בדיקה שיש winget בכלל ───────────────────────────────
Refresh-Path
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
  Write-Host ""
  Write-Host "════════════════════════════════════════════" -ForegroundColor Red
  Write-Host "   רגע — חסר במחשב הזה כלי בסיסי" -ForegroundColor Red
  Write-Host "════════════════════════════════════════════" -ForegroundColor Red
  Write-Host ""
  Write-Host "התוכנה בשם winget (מנהל ההתקנות של Windows) לא מותקנת אצלך."
  Write-Host "בלעדיה ההתקנה האוטומטית לא יכולה לרוץ."
  Write-Host ""
  Write-Host "מה עושים:" -ForegroundColor Yellow
  Write-Host "  1. פותחים את Microsoft Store"
  Write-Host "  2. מחפשים: App Installer"
  Write-Host "  3. לוחצים Update / Get"
  Write-Host "  4. מבקשים מקלוד להריץ שוב את ההתקנה"
  Write-Host ""
  Write-Host "אם זה לא עוזר — שלחו לטל את ההודעה הזאת:" -ForegroundColor Yellow
  Write-Host "  ›› ההתקנה נעצרה: אין winget במחשב שלי ‹‹" -ForegroundColor Yellow
  Write-Host ""
  return
}

# ── 1. Git (פקודת האבטחה צריכה אותו, ובווינדוס הוא לא מגיע מובנה) ──
Step "בודק את Git..."
Refresh-Path
if (Get-Command git -ErrorAction SilentlyContinue) {
  Ok "Git כבר מותקן"
} else {
  Warn "מתקין את Git... (יקפוץ חלון שמבקש אישור — לוחצים כן)"
  winget install --id Git.Git -e --source winget --accept-source-agreements --accept-package-agreements
  Refresh-Path
  if (Get-Command git -ErrorAction SilentlyContinue) { Ok "Git הותקן" } else { Bad "Git לא הותקן" }
}

# ── 2. Node.js ─────────────────────────────────────────────
Step "בודק את Node.js..."
Refresh-Path
if (Get-Command node -ErrorAction SilentlyContinue) {
  Ok "Node כבר מותקן"
} else {
  Warn "מתקין את Node.js... (יקפוץ חלון שמבקש אישור — לוחצים כן)"
  winget install --id OpenJS.NodeJS.LTS -e --source winget --accept-source-agreements --accept-package-agreements
  Refresh-Path
  if (Get-Command node -ErrorAction SilentlyContinue) { Ok "Node הותקן" } else { Bad "Node לא הותקן" }
}

# ── 3. Claude Code ─────────────────────────────────────────
# האפליקציה כבר כוללת את Claude Code. הפקודה claude נדרשת כדי שקלוד יתקין פלאגינים (המשרד) בעצמו.
Step "בודק את הפקודה claude..."
if (Test-Claude) {
  Ok "Claude Code כבר מותקן"
} else {
  Warn "מתקין את Claude Code..."
  if (Get-Command npm -ErrorAction SilentlyContinue) {
    npm.cmd install -g @anthropic-ai/claude-code
    if (-not (Test-Claude)) { npm.cmd uninstall -g @anthropic-ai/claude-code 2>$null | Out-Null }
  }
  if (-not (Test-Claude)) {
    Warn "מנסה את ההתקנה הרשמית של Anthropic..."
    # בתהליך נפרד, כדי ששגיאה בהתקנה הרשמית לא תעצור את כל הסקריפט
    $ps = (Get-Process -Id $PID).Path
    & $ps -NoProfile -ExecutionPolicy Bypass -Command "irm https://claude.ai/install.ps1 | iex"
  }
  if (Test-Path "$env:USERPROFILE\.local\bin\claude.exe") { Add-UserPath "$env:USERPROFILE\.local\bin" }
  if (Test-Path "$env:APPDATA\npm\claude.cmd")            { Add-UserPath "$env:APPDATA\npm" }
  if (Test-Claude) { Ok "Claude Code הותקן" } else { Bad "Claude Code לא הותקן" }
}

# ── 4. jq — הכלי שפקודת האבטחה משתמשת בו ───────────────────
Step "בודק את jq..."
Refresh-Path
if (Get-Command jq -ErrorAction SilentlyContinue) {
  Ok "jq כבר מותקן"
} else {
  Warn "מתקין את jq..."
  winget install --id jqlang.jq -e --source winget --accept-source-agreements --accept-package-agreements
  Refresh-Path
  if (Get-Command jq -ErrorAction SilentlyContinue) { Ok "jq הותקן" } else { Bad "jq לא הותקן" }
}

# ── בדיקת אמת: מה באמת עובד עכשיו ──────────────────────────
Step "בודק בפועל שהכל עובד..."
Refresh-Path
$missing = @()

if (Get-Command git    -ErrorAction SilentlyContinue)  { Ok "Git — עובד" }          else { Bad "Git — חסר";          $missing += "Git" }
if (Get-Command node   -ErrorAction SilentlyContinue)  { Ok "Node — עובד" }         else { Bad "Node — חסר";         $missing += "Node" }
if (Test-Claude)                                       { Ok "Claude Code — עובד" }  else { Bad "Claude Code — חסר";  $missing += "Claude Code" }
if (Get-Command jq     -ErrorAction SilentlyContinue)  { Ok "jq — עובד" }           else { Bad "jq — חסר";           $missing += "jq" }

# ── סיכום ──────────────────────────────────────────────────
Write-Host ""
if ($missing.Count -eq 0) {
  Write-Host "════════════════════════════════════════════" -ForegroundColor Green
  Write-Host "   סיימנו! הכל מותקן ומוכן לסדנה" -ForegroundColor Green
  Write-Host "════════════════════════════════════════════" -ForegroundColor Green
  Write-Host ""
  Write-Host "הצעד הבא: סוגרים את האפליקציה של קלוד לגמרי ופותחים אותה שוב, כדי שתטען את הכלים החדשים."
  Write-Host "ה-X של החלון לא מספיק: לחיצה ימנית על האייקון של קלוד ליד השעון, למטה מימין, ואז Quit."
  Write-Host "מחכים 10 שניות, ופותחים את קלוד מתפריט התחל. אחר כך ממשיכים לפקודת האבטחה."
} else {
  Write-Host "════════════════════════════════════════════" -ForegroundColor Red
  Write-Host "   ההתקנה לא הושלמה" -ForegroundColor Red
  Write-Host "════════════════════════════════════════════" -ForegroundColor Red
  Write-Host ""
  Write-Host "לא הותקן: $($missing -join ', ')" -ForegroundColor Red
  Write-Host ""
  Write-Host "מה עושים — לפי הסדר:" -ForegroundColor Yellow
  Write-Host "  1. סוגרים את האפליקציה של קלוד לגמרי (לחיצה ימנית על האייקון שלה ליד השעון, ואז Quit),"
  Write-Host "     פותחים שוב מתפריט התחל, ומבקשים מקלוד להריץ שוב את ההתקנה."
  Write-Host "     (הרבה פעמים זה פותר — כלים חדשים נטענים רק אחרי פתיחה מחדש)"
  Write-Host "  2. אם קפצה חלונית שמבקשת אישור ולחצתם 'לא' — מריצים שוב ולוחצים 'כן'."
  Write-Host "  3. אם זה מחשב של מקום העבודה ואין לכם הרשאות מנהל — צריך את מנהל המחשוב."
  Write-Host ""
  Write-Host "אם עדיין לא עובד — מעתיקים את השורה הבאה ושולחים לטל בוואטסאפ:" -ForegroundColor Yellow
  Write-Host ""
  Write-Host "  ›› ההתקנה נכשלה. לא הותקן: $($missing -join ', ') ‹‹" -ForegroundColor Yellow
}
Write-Host ""
