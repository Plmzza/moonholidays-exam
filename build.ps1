# build.ps1 — Assembles moonholidays-exam/index.html for Vercel
# Run: cd "C:\Users\LT-022\Downloads\New folder\moonholidays-exam"; .\build.ps1

Set-StrictMode -Off
$ErrorActionPreference = 'Stop'

$srcDir   = 'C:\Users\LT-022\Downloads\New folder\Moon Holidays Exam Handoff\src'
$snippets = 'C:\Users\LT-022\Downloads\New folder\moonholidays-exam\snippets'
$outFile  = 'C:\Users\LT-022\Downloads\New folder\moonholidays-exam\index.html'

# ── Load files ───────────────────────────────────────────────────────────────
$enc  = [System.Text.Encoding]::UTF8
$app  = [System.IO.File]::ReadAllText("$srcDir\App (Google Sites embed).html",  $enc)
$exam = [System.IO.File]::ReadAllText("$srcDir\Exam (Google Sites embed).html", $enc)
$scr  = [System.IO.File]::ReadAllText("$snippets\exam-screen.html",             $enc)

# ── Patch 1: clear EXAM_URL ──────────────────────────────────────────────────
$app = $app.Replace(
    'window.EXAM_URL = ''https://sites.google.com/view/moonholidays-presentation1/exam'';',
    'window.EXAM_URL = ''''; // exam is inline - see #screenExamTake'
)

# ── Patch 1b: GIS script tag not needed (using OAuth redirect, not GIS) ──────


$oldA = '<a id="examStartLink" href="#" target="_blank" rel="noopener" class="inline-flex items-center gap-2 px-7 py-3.5 rounded-2xl bg-orange-500 hover:bg-orange-400 text-white text-lg font-bold shadow-lg shadow-orange-500/25 transition-colors">'
$newB = '<button type="button" id="examStartLink" onclick="window.examStart()" class="inline-flex items-center gap-2 px-7 py-3.5 rounded-2xl bg-orange-500 hover:bg-orange-400 text-white text-lg font-bold shadow-lg shadow-orange-500/25 transition-colors">'
$app = $app.Replace($oldA, $newB)

# Replace the closing </a> right after the arrow SVG (CRLF variant first, then LF)
foreach ($nl in @("`r`n", "`n")) {
    $oldClose = "</svg>${nl}          </a>"
    $newClose = "</svg>${nl}          </button>"
    if ($app.Contains($oldClose)) { $app = $app.Replace($oldClose, $newClose); break }
}

# ── Patch 3: extend showScreen() ────────────────────────────────────────────
$oldShowLines = @(
    '      function showScreen(name, resetSlides) {',
    '        screen = name;',
    "        screens.forEach((s) => s.classList.toggle('active', s.dataset.screen === name));",
    "        const inPres = name === 'presentation';",
    "        nav.classList.toggle('hidden', !inPres);",
    "        nav.classList.toggle('flex', inPres);",
    "        document.body.classList.toggle('in-presentation', inPres);",
    "        homeBtn.style.display = name === 'home' ? 'none' : '';",
    "        homeSep.style.display = name === 'home' || LANGS.length < 2 ? 'none' : '';",
    '        if (inPres) {',
    '          if (resetSlides) currentIndex = 0;',
    '          updateUI();',
    '        }',
    '        window.scrollTo(0, 0);',
    '      }'
)
$newShowLines = @(
    '      function showScreen(name, resetSlides) {',
    '        screen = name;',
    "        screens.forEach((s) => s.classList.toggle('active', s.dataset.screen === name));",
    "        const inPres     = name === 'presentation';",
    "        const inExamTake = name === 'examtake';",
    "        nav.classList.toggle('hidden', !inPres);",
    "        nav.classList.toggle('flex', inPres);",
    "        document.body.classList.toggle('in-presentation', inPres);",
    "        document.body.classList.toggle('in-exam-take', inExamTake);",
    "        homeBtn.style.display = name === 'home' ? 'none' : '';",
    "        homeSep.style.display = name === 'home' || LANGS.length < 2 ? 'none' : '';",
    '        if (inPres) {',
    '          if (resetSlides) currentIndex = 0;',
    '          updateUI();',
    '        }',
    "        if (inExamTake && typeof window.examInit === 'function') window.examInit();",
    '        window.scrollTo(0, 0);',
    '      }'
)
# Try CRLF then LF join
foreach ($nl in @("`r`n", "`n")) {
    $old = $oldShowLines -join $nl
    $new = $newShowLines -join $nl
    if ($app.Contains($old)) { $app = $app.Replace($old, $new); break }
}

# ── Patch 3b: expose showScreen globally after it is defined (button onclick needs it)
# Insert window.showScreen = showScreen; right after the closing brace of showScreen().
# Identify the unique line that follows it.
$afterShowScreen = "      document.querySelectorAll('[data-go]').forEach((el) => {"
$app = $app.Replace(
    $afterShowScreen,
    '      window.showScreen = showScreen; // expose for inline onclick attributes' + "`r`n" + $afterShowScreen
)
if (-not $app.Contains('window.showScreen = showScreen')) {
    # Try LF line ending
    $afterShowScreen2 = $afterShowScreen.Replace("`r`n", "`n")
    $app = $app.Replace(
        $afterShowScreen2,
        '      window.showScreen = showScreen;' + "`n" + $afterShowScreen2
    )
}

# ── Patch 3c: replace updateExamLink() — the exam is inline now, the Start
#    button must stay enabled even though EXAM_URL is empty.
$oldUpd = @(
    '      function updateExamLink() {',
    "        const url = EXAM_URL ? EXAM_URL + (EXAM_URL.indexOf('?') === -1 ? '?' : '&') + 'lang=' + encodeURIComponent(lang) : '';",
    '        if (url) {',
    '          examLink.href = url;',
    '          examLink.removeAttribute(''aria-disabled'');',
    '          examLink.classList.remove(''opacity-40'', ''pointer-events-none'');',
    '          examNotReady.classList.add(''hidden'');',
    '        } else {',
    '          examLink.removeAttribute(''href'');',
    '          examLink.setAttribute(''aria-disabled'', ''true'');',
    '          examLink.classList.add(''opacity-40'', ''pointer-events-none'');',
    '          examNotReady.classList.remove(''hidden'');',
    '        }',
    '      }'
)
$newUpd = @(
    '      function updateExamLink() {',
    '        // Exam runs inline on this page now: the Start button is always active.',
    '        examLink.removeAttribute(''aria-disabled'');',
    '        examLink.classList.remove(''opacity-40'', ''pointer-events-none'');',
    '        examNotReady.classList.add(''hidden'');',
    '      }'
)
foreach ($nl in @("`r`n", "`n")) {
    $old = $oldUpd -join $nl
    $new = $newUpd -join $nl
    if ($app.Contains($old)) { $app = $app.Replace($old, $new); break }
}

# ── Patch 4: extend screen names list ────────────────────────────────────────
$app = $app.Replace(
    "let screen = ['home', 'presentation', 'exam'].includes(window.__SCREEN) ? window.__SCREEN : 'home';",
    "let screen = ['home', 'presentation', 'exam', 'examtake'].includes(window.__SCREEN) ? window.__SCREEN : 'home';"
)

# ── Patch 5: add examtake to small-screen CSS selector ───────────────────────
foreach ($nl in @("`r`n", "`n")) {
    $old5 = "      #screenHome, #screenExam {${nl}        justify-content: flex-start;${nl}        padding-top: 5rem;${nl}        padding-bottom: 3rem;${nl}      }"
    $new5 = "      #screenHome, #screenExam, #screenExamTake {${nl}        justify-content: flex-start;${nl}        padding-top: 5rem;${nl}        padding-bottom: 3rem;${nl}      }"
    if ($app.Contains($old5)) { $app = $app.Replace($old5, $new5); break }
}

# ── Extract CSS and JS from standalone exam HTML ─────────────────────────────
$cssStart = $exam.IndexOf('<style>') + 7
$cssEnd   = $exam.IndexOf('</style>')
$examCss  = $exam.Substring($cssStart, $cssEnd - $cssStart).Trim()

$jsStart  = $exam.LastIndexOf('<script>') + 8
$jsEnd    = $exam.LastIndexOf('</script>')
$examJs   = $exam.Substring($jsStart, $jsEnd - $jsStart).Trim()

# Remap $ helper to fix clashing IDs (langs -> examLangs, intro -> examIntro)
$examJs = $examJs.Replace(
    '  const $ = (id) => document.getElementById(id);',
    '  const $ = (id) => { const m={langs:''examLangs'',intro:''examIntro''}; return document.getElementById(m[id]||id); };'
)

# Remove the auto-start render() at the very end (we call it from examInit instead)
$trailingRender = 'render();'
$trimmed = $examJs.TrimEnd()
if ($trimmed.EndsWith($trailingRender)) {
    $examJs = $trimmed.Substring(0, $trimmed.Length - $trailingRender.Length).TrimEnd()
}

# Also remove the language-button bootstrap block from auto-init (we do it in examInit)
# The block is: LANGUAGES.forEach((l) => { ... $('langs').appendChild(b); });
# Keep it — it references $('langs') which now remaps to examLangs, so it's safe.

# ── Inject sign-in overlay into #screenExam (before closing </section>) ──────
# The overlay sits on top of the exam info screen when user clicks Start the exam
$overlayHtml = '
      <!-- Sign-in note (shown when user clicks Start the exam) -->
      <div id="examSignInOverlay" class="hidden" style="position:absolute;inset:0;background:rgba(15,23,42,.75);display:flex;align-items:center;justify-content:center;z-index:100;border-radius:inherit">
        <div style="background:#fff;border-radius:20px;padding:28px 32px;text-align:center;max-width:340px;width:90%;box-shadow:0 20px 60px rgba(0,0,0,.35)">
          <p style="font-weight:700;font-size:17px;margin:0 0 6px;color:#0f172a">Redirecting to Google sign-in…</p>
          <p style="font-size:13px;color:#64748b;margin:0 0 18px">You will be taken to Google to sign in with your company account, then returned here automatically.</p>
          <div style="display:inline-block;width:28px;height:28px;border:3px solid #e2e8f0;border-top-color:#f97316;border-radius:50%;animation:spin .8s linear infinite"></div>
        </div>
      </div>'

# Find the closing </section> of screenExam — it's the first one after id="screenExam"
$examSecStart = $app.IndexOf('id="screenExam"')
$examSecClose = $app.IndexOf('</section>', $examSecStart)
if ($examSecClose -gt $examSecStart) {
    $app = $app.Substring(0, $examSecClose) + $overlayHtml + "`n" + $app.Substring($examSecClose)
    Write-Host "  [build] Injected sign-in overlay into #screenExam"
} else {
    Write-Host "  [build] WARNING: could not find #screenExam closing tag"
}

# ── Patch render() in exam JS: remove 'signin' from view list ────────────────
# The views array in render(): ['signin','loading','blocked','notInList','donePassed','exam','result']
$examJs = $examJs.Replace(
    "    ['signin', 'loading', 'blocked', 'notInList', 'donePassed', 'exam', 'result'].forEach((id) => {",
    "    ['loading', 'blocked', 'notInList', 'donePassed', 'exam', 'result'].forEach((id) => {"
)
# Remove the signin render block
$examJs = $examJs -replace "(?s)    \} else if \(view === 'signin'\) \{[^}]+\}", ''

# ── Inject exam screen HTML before </main> ────────────────────────────────────
$app = $app.Replace('</main>', $scr + [System.Environment]::NewLine + '</main>')

# ── Inject exam CSS into <head> ───────────────────────────────────────────────
$cssPart1 = '
  <!-- Exam take screen CSS -->
  <style>
    /* Exam take screen: fixed overlay, scrollable, above the scaled stage */
    #screenExamTake {
      position: fixed !important;
      inset: 0;
      overflow-y: auto;
      z-index: 50;
      background: #f1f5f9;
      display: none !important;
    }
    #screenExamTake.active { display: block !important; }
    @media (max-width: 899px) {
      #screenExamTake { position: static !important; }
    }
    /* Styles from the standalone exam page */'
$cssPart2 = '  </style>
'
$examCssBlock = $cssPart1 + [System.Environment]::NewLine + $examCss + [System.Environment]::NewLine + $cssPart2
$app = $app.Replace('</head>', $examCssBlock + '</head>')

# ── Inject exam JS before </body> ─────────────────────────────────────────────
# GIS-based sign-in: google.accounts.id.initialize + renderButton
# No popup, no polling. GIS calls onSignIn(response) with an ID token,
# we POST {action:'start', idToken} to Apps Script A (examApi_start_ handles it).
$jsPre = '
<!-- Exam take screen JS (GIS direct sign-in, no popup) -->
<script>
(function () {
  ''use strict'';

  // ── Settings ──────────────────────────────────────────────────────────────
  const API_URL = ''https://script.google.com/macros/s/AKfycbys6WbjEgTJUZmMaj8jCpPONERBN28NQTeLEleYHk86WVQmgC8Zm5W9U6-M97uMrkC3/exec'';
  const CLIENT_ID = ''99286904229-7pl4rkrm09trukoslosc7iogr5vuuj44.apps.googleusercontent.com'';
  const DOMAINS = [''moonholidays.com'', ''moonholidaysthai.com'', ''thaitours.co.il''];

'
# Strip the top-level const declarations from the extracted exam JS
# (API_URL, DOMAINS, LANGUAGES are already declared above)
# We keep LANGUAGES from the exam script since it owns the exam UI strings.
# But API_URL and DOMAINS conflict — remove them from $examJs.
$examJs = $examJs -replace '(?m)^  const API_URL\s*=.*$', ''
$examJs = $examJs -replace '(?m)^  const DOMAINS\s*=.*$', ''

# Remove the popup/polling sign-in functions and replace with GIS flow.
# We strip: signIn(), startPolling(), stopPolling()
# and replace them with a GIS-based onSignIn callback + gisInit().
$oldSignInFns = @'
  // ===================================================================
  // SIGN IN — Opens popup to Apps Script OAuth flow
  // ===================================================================
  function signIn() {
    signInError = '';
    stopPolling();
    // Generate random handshake ID (32 hex chars)
    hsId = Array.from(crypto.getRandomValues(new Uint8Array(16)), b => b.toString(16).padStart(2,'0')).join('');
    const signInUrl = API_URL + '?page=signin&hs=' + encodeURIComponent(hsId) + '&lang=' + encodeURIComponent(lang);
    const popup = window.open(signInUrl, 'mh_signin', 'width=600,height=700');
    if (!popup || popup.closed || typeof popup.closed === 'undefined') {
      signInError = 'popupBlocked';
      render();
      return;
    }
    view = 'loading';
    render();
    startPolling();
  }

  function startPolling() {
    let attempts = 0;
    const maxAttempts = 200;  // 200 × 1.5s = 5 minutes
    pollTimer = setInterval(async () => {
      attempts++;
      if (attempts > maxAttempts) {
        stopPolling();
        signInError = 'signInFailed';
        view = 'signin';
        render();
        return;
      }
      try {
        const r = await api({ action: 'poll', hs: hsId });
        if (!r || !r.ok) throw new Error((r && r.error) || 'POLL_ERROR');
        if (r.waiting) return;  // keep polling
        stopPolling();
        handleStart(r);
      } catch (err) {
        console.error('Poll error:', err);
        stopPolling();
        signInError = 'signInFailed';
        view = 'signin';
        render();
      }
    }, 1500);
  }

  function stopPolling() {
    if (pollTimer) clearInterval(pollTimer);
    pollTimer = null;
  }
'@
$newSignInFns = @'
  // ===================================================================
  // SIGN IN — direct OAuth redirect from Vercel, bypassing Apps Script entry
  // examStart() builds the Google OAuth URL itself and redirects there.
  // Google then redirects to EXEC_URL (clean, no /u/1/) with code+state.
  // Apps Script exchanges the code and redirects back to Vercel?session=<hs>
  // ===================================================================
  const OAUTH_CLIENT_ID = '99286904229-7pl4rkrm09trukoslosc7iogr5vuuj44.apps.googleusercontent.com';
  const OAUTH_REDIRECT_URI = 'https://script.google.com/macros/s/AKfycbys6WbjEgTJUZmMaj8jCpPONERBN28NQTeLEleYHk86WVQmgC8Zm5W9U6-M97uMrkC3/exec';

  function generateHsId() {
    return Array.from(crypto.getRandomValues(new Uint8Array(16)),
      function(b) { return b.toString(16).padStart(2, '0'); }).join('');
  }

  // Called by Start the exam button onclick="window.examStart()"
  window.examStart = function() {
    var hsId = generateHsId();
    try { sessionStorage.setItem('mh_hs', hsId); } catch(e) {}
    // Build Google OAuth URL directly — no Apps Script entry point, so Chrome cannot inject /u/1/
    var authUrl = 'https://accounts.google.com/o/oauth2/v2/auth' +
      '?client_id=' + encodeURIComponent(OAUTH_CLIENT_ID) +
      '&redirect_uri=' + encodeURIComponent(OAUTH_REDIRECT_URI) +
      '&response_type=code' +
      '&scope=openid%20email' +
      '&state=' + encodeURIComponent(hsId) +
      '&prompt=select_account' +
      '&access_type=online';
    window.location.href = authUrl;
  };

  // On page load: check if we just returned from OAuth redirect (?session=<hs>)
  (function checkSessionReturn() {
    var params = new URLSearchParams(window.location.search);
    var hs = params.get('session');
    if (!hs) return;
    // Clean URL without reloading
    history.replaceState(null, '', window.location.pathname);
    // Navigate to exam take screen and poll
    window.showScreen('examtake', true);
    view = 'loading'; render();
    api({ action: 'poll', hs: hs }).then(function(r) {
      if (!r) throw new Error('NO_REPLY');
      if (r.waiting) throw new Error('SESSION_NOT_READY');
      handleStart(r);
    }).catch(function(err) {
      console.error('Session poll error:', err);
      // Retry once after 1.5s
      setTimeout(function() {
        api({ action: 'poll', hs: hs }).then(function(r) {
          if (!r || r.waiting) { window.showScreen('exam', false); return; }
          handleStart(r);
        }).catch(function() { window.showScreen('exam', false); });
      }, 1500);
    });
  })();

  function switchAccount() {
    session = null;
    window.examStart();
  }

  function stopPolling() {}
'@
# Remove popup/polling sign-in functions by index surgery.
# Find start of the SIGN IN comment block and end of stopPolling() closing brace.
$signInStart = $examJs.IndexOf('  // ===================================================================
  // SIGN IN')
$stopPollingEnd = $examJs.IndexOf('  function stopPolling() {')
# Find the closing } of stopPolling by scanning forward from its opening brace
$bracePos = $examJs.IndexOf('{', $stopPollingEnd)
$depth = 0
$closePos = $bracePos
for ($i = $bracePos; $i -lt $examJs.Length; $i++) {
    if ($examJs[$i] -eq '{') { $depth++ }
    elseif ($examJs[$i] -eq '}') { $depth--; if ($depth -eq 0) { $closePos = $i; break } }
}
if ($signInStart -ge 0 -and $closePos -gt $signInStart) {
    $examJs = $examJs.Substring(0, $signInStart) + $newSignInFns + $examJs.Substring($closePos + 1)
    Write-Host "  [build] Replaced sign-in functions OK"
} else {
    Write-Host "  [build] WARNING: could not locate sign-in functions to replace"
}

# Update the signInBtn click handler → no longer needed (GIS renders its own button)
# Remove the signInBtn addEventListener line
$examJs = $examJs -replace '(?m)^\s*\$\(''signInBtn''\)\.addEventListener\(''click'',\s*signIn\);\s*$', ''

# Update switchBtn to call switchAccount()
$examJs = $examJs.Replace(
    '$(' + "'" + 'switchBtn' + "'" + ').addEventListener(' + "'" + 'click' + "'" + ', () => {
    stopPolling();
    session = null; signInError = ''''; view = ''signin''; render();
    setTimeout(signIn, 100);
  });',
    '$(' + "'" + 'switchBtn' + "'" + ').addEventListener(' + "'" + 'click' + "'" + ', switchAccount);'
)

# Remove hsId state variable only (pollTimer is kept — still used by signIn())
$examJs = $examJs -replace '(?m)^  let hsId = null;.*$', ''

$jsPost = '
  // examInit: called when examtake screen becomes active
  // Just syncs lang and populates language buttons — no sign-in here
  window.examInit = function () {
    try {
      var stored = localStorage.getItem(''mh_lang'');
      if (stored && LANGUAGES.some(function(l){ return l.code === stored; })) lang = stored;
    } catch(e) {}
    var el = document.getElementById(''examLangs'');
    if (el && !el.children.length) {
      LANGUAGES.forEach(function(l) {
        var b = document.createElement(''button'');
        b.type = ''button''; b.textContent = l.label; b.dataset.lang = l.code;
        b.addEventListener(''click'', function() {
          lang = l.code;
          try { localStorage.setItem(''mh_lang'', lang); } catch(e) {}
          render();
        });
        el.appendChild(b);
      });
    }
    render();
  };

}());
</script>
'
$examJsBlock = $jsPre + $examJs + $jsPost
$app = $app.Replace('</body>', $examJsBlock + '</body>')

# ── Verification checks ───────────────────────────────────────────────────────
$checks = @(
    @{ label='EXAM_URL cleared';              pass=$app.Contains("window.EXAM_URL = '';") },
    @{ label='examStartLink calls examStart'; pass=$app.Contains('onclick="window.examStart()"') },
    @{ label='OAUTH_CLIENT_ID in JS';         pass=$app.Contains('OAUTH_CLIENT_ID') },
    @{ label='direct Google OAuth URL';       pass=$app.Contains('accounts.google.com/o/oauth2/v2/auth') },
    @{ label='checkSessionReturn on load';    pass=$app.Contains('checkSessionReturn') },
    @{ label='sign-in overlay injected';      pass=$app.Contains('id="examSignInOverlay"') },
    @{ label='examStart exported';            pass=$app.Contains('window.examStart') },
    @{ label='screenExamTake injected';       pass=$app.Contains('id="screenExamTake"') },
    @{ label='no signin card in examtake';    pass=(-not $app.Contains('id="signin"')) },
    @{ label='examInit exported';             pass=$app.Contains('window.examInit') },
    @{ label='exam CSS injected';             pass=$app.Contains('.hidden { display:none !important; }') }
)
$allOk = $true
foreach ($c in $checks) {
    $icon = if ($c.pass) { 'OK' } else { 'FAIL'; $allOk = $false }
    Write-Host "  [$icon] $($c.label)"
}

# ── Write output ──────────────────────────────────────────────────────────────
[System.IO.File]::WriteAllText($outFile, $app, $enc)
$kb = [math]::Round((Get-Item $outFile).Length / 1024, 1)
Write-Host ""
if ($allOk) {
    Write-Host "Built OK: $outFile  ($kb KB)"
} else {
    Write-Host "Built WITH WARNINGS: $outFile  ($kb KB) -- check FAIL items above"
}
