#!/bin/bash
# ════════════════════════════════════════════════════════════
#  קורס קלוד קוד ביזנס — התקנה למחשבי Mac, גרסת האפליקציה
#  עותק של install-mac.command בלי VS Code ובלי התוספים שלו.
#  עובדים באפליקציה של Claude (לשונית Code), וקלוד מריץ את הקובץ הזה בעצמו.
#  מתקין: Node · Claude Code (הפקודה claude) · jq (לפקודת האבטחה)
#  בלי סיסמה: הכול נכנס לתיקייה האישית.
#  Git מגיע עם "כלי המפתחים של אפל". אם הם חסרים, הסקריפט פותח את חלון ההתקנה של אפל.
# ════════════════════════════════════════════════════════════

GREEN='\033[0;32m'; BLUE='\033[0;34m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
step() { echo -e "\n${BLUE}▶ $1${NC}"; }
ok()   { echo -e "${GREEN}✓ $1${NC}"; }
warn() { echo -e "${YELLOW}… $1${NC}"; }
bad()  { echo -e "${RED}✗ $1${NC}"; }
MISSING=""

echo -e "${BLUE}"
echo "════════════════════════════════════════════"
echo "   ברוכים הבאים לקורס קלוד קוד ביזנס"
echo "   מתקינים את הכלים — זה לוקח כמה דקות ☕"
echo "════════════════════════════════════════════"
echo -e "${NC}"

# האפליקציה של קלוד טוענת את ההגדרות מהקבצים האלה כשהיא נפתחת.
# במק חדש הם לא קיימים, ובלעדיהם הכלים "נעלמים" אחרי שסוגרים ופותחים את האפליקציה.
touch "$HOME/.zshrc" "$HOME/.zprofile"
for RC in "$HOME/.zprofile" "$HOME/.zshrc"; do
  grep -qs 'HOME/.local/bin' "$RC" || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$RC"
done
export PATH="$HOME/.local/bin:$PATH"
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

# ── 0. כלי המפתחים של אפל (כוללים את Git) ───────────────────
step "בודק את כלי המפתחים של אפל (Git)..."
if xcode-select -p >/dev/null 2>&1 && /usr/bin/git --version >/dev/null 2>&1; then
  ok "כלי המפתחים מותקנים"
else
  xcode-select --install >/dev/null 2>&1
  echo -e "${YELLOW}"
  echo "════════════════════════════════════════════"
  echo "   צריך קודם את כלי המפתחים של אפל"
  echo "════════════════════════════════════════════"
  echo -e "${NC}"
  echo "נפתח עכשיו חלון של אפל (אולי מאחורי האפליקציה, או כאייקון שקופץ ב-Dock)."
  echo "  1. לוחצים Install ואז Agree"
  echo "  2. מחכים שההתקנה תסתיים. זה יכול לקחת 5 עד 20 דקות"
  echo "  3. מבקשים מקלוד להריץ שוב את ההתקנה"
  echo ""
  echo "לא נפתח חלון? מבקשים מקלוד להריץ שוב, והחלון ייפתח."
  echo ""
  exit 1
fi

# ── 1. Node.js — דרך nvm, בתיקיית המשתמש (בלי סיסמה) ────────
step "בודק את Node.js..."
if command -v node >/dev/null 2>&1; then
  ok "Node כבר מותקן ($(node --version))"
else
  warn "מתקין את Node.js (בלי סיסמה, בתיקייה האישית)..."
  curl -fsSL -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | PROFILE="$HOME/.zshrc" bash
  [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
  nvm install --lts
  if command -v node >/dev/null 2>&1; then ok "Node הותקן"; else bad "Node לא הותקן"; fi
fi
# מוודא ש-nvm נטען גם בשיחה הבאה, אחרי שסוגרים ופותחים את האפליקציה
if [ -s "$NVM_DIR/nvm.sh" ]; then
  for RC in "$HOME/.zprofile" "$HOME/.zshrc"; do
    grep -qs 'nvm.sh' "$RC" || printf '\nexport NVM_DIR="$HOME/.nvm"\n[ -s "$NVM_DIR/nvm.sh" ] && \\. "$NVM_DIR/nvm.sh"\n' >> "$RC"
  done
fi

# ── 2. Claude Code — הפקודה claude ─────────────────────────
# האפליקציה כבר כוללת את Claude Code. הפקודה claude נדרשת כדי שקלוד יתקין פלאגינים (המשרד) בעצמו.
step "בודק את הפקודה claude..."
if claude --version >/dev/null 2>&1; then
  ok "Claude Code כבר מותקן"
else
  warn "מתקין את Claude Code..."
  if command -v npm >/dev/null 2>&1; then
    npm install -g @anthropic-ai/claude-code
    # עותק שבור מ-npm מסתיר את ההתקנה הרשמית, אז מוחקים אותו לפני הגיבוי
    claude --version >/dev/null 2>&1 || npm uninstall -g @anthropic-ai/claude-code >/dev/null 2>&1
  fi
  if ! claude --version >/dev/null 2>&1; then
    warn "מנסה את ההתקנה הרשמית של Anthropic..."
    curl -fsSL https://claude.ai/install.sh | bash
    hash -r
  fi
  if claude --version >/dev/null 2>&1; then ok "Claude Code הותקן"; else bad "Claude Code לא הותקן"; fi
fi

# ── 3. jq — הכלי שפקודת האבטחה משתמשת בו ───────────────────
# ב-macOS 15 ומעלה הוא מובנה. במק ישן מורידים אותו מהאתר הרשמי לתיקייה האישית.
step "בודק את jq..."
if command -v jq >/dev/null 2>&1; then
  ok "jq כבר מותקן"
else
  warn "מתקין את jq (בלי סיסמה, בתיקייה האישית)..."
  mkdir -p "$HOME/.local/bin"
  ARCH="arm64"; [ "$(uname -m)" = "x86_64" ] && ARCH="amd64"
  curl -fsSL -o "$HOME/.local/bin/jq" "https://github.com/jqlang/jq/releases/latest/download/jq-macos-$ARCH" \
    && chmod +x "$HOME/.local/bin/jq"
  if command -v jq >/dev/null 2>&1; then ok "jq הותקן"; else bad "jq לא הותקן"; fi
fi

# ── בדיקת אמת: בודק בחלון חדש, כמו שהאפליקציה תראה אחרי פתיחה מחדש ──
step "בודק בפועל שהכל עובד, גם בשיחה הבאה..."
fresh() { env -i HOME="$HOME" USER="$USER" TERM=dumb /bin/zsh -lic "$1" </dev/null >/dev/null 2>&1; }
fresh 'node --version'   && ok "Node — עובד"        || { bad "Node — חסר";        MISSING="$MISSING Node,"; }
fresh 'claude --version' && ok "Claude Code — עובד" || { bad "Claude Code — חסר"; MISSING="$MISSING Claude Code,"; }
fresh 'git --version'    && ok "Git — עובד"         || { bad "Git — חסר";         MISSING="$MISSING Git,"; }
fresh 'jq --version'     && ok "jq — עובד"          || { bad "jq — חסר";          MISSING="$MISSING jq,"; }

# ── סיכום ──────────────────────────────────────────────────
if [ -n "$MISSING" ]; then
  MISSING="${MISSING%,}"
  echo -e "${RED}"
  echo "════════════════════════════════════════════"
  echo "   ההתקנה לא הושלמה"
  echo "════════════════════════════════════════════"
  echo -e "${NC}"
  echo -e "${RED}לא הותקן:$MISSING${NC}"
  echo ""
  echo -e "${YELLOW}מה עושים — לפי הסדר:${NC}"
  echo "  1. סוגרים את האפליקציה של קלוד לגמרי (Cmd+Q), פותחים שוב, ומבקשים מקלוד להריץ שוב את ההתקנה."
  echo "  2. בודקים שיש חיבור אינטרנט יציב ומריצים שוב."
  echo ""
  echo -e "${YELLOW}אם עדיין לא עובד — מעתיקים את השורה הבאה ושולחים לטל בוואטסאפ:${NC}"
  echo ""
  echo -e "${YELLOW}  ›› ההתקנה נכשלה. לא הותקן:$MISSING ‹‹${NC}"
  echo ""
  exit 1
fi

echo -e "${GREEN}"
echo "════════════════════════════════════════════"
echo "   🎉 סיימנו! הכל מותקן ומוכן לסדנה"
echo "════════════════════════════════════════════"
echo -e "${NC}"
echo "הצעד הבא: סוגרים את האפליקציה של קלוד (Cmd+Q) ופותחים אותה שוב,"
echo "כדי שתטען את הכלים החדשים. אחר כך ממשיכים לפקודת האבטחה."
echo ""
