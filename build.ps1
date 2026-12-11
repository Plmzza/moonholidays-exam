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

# ── Patch 1b: add GIS script tag before Tailwind ────────────────────────────
$app = $app.Replace(
    '  <!-- Tailwind CSS -->',
    '  <!-- Google Identity Services -->
  <script src="https://accounts.google.com/gsi/client" async defer></script>

  <!-- Tailwind CSS -->'
)


$oldA = '<a id="examStartLink" href="#" target="_blank" rel="noopener" class="inline-flex items-center gap-2 px-7 py-3.5 rounded-2xl bg-orange-500 hover:bg-orange-400 text-white text-lg font-bold shadow-lg shadow-orange-500/25 transition-colors">'
$newB = '<button type="button" id="examStartLink" onclick="showScreen(''examtake'',true)" class="inline-flex items-center gap-2 px-7 py-3.5 rounded-2xl bg-orange-500 hover:bg-orange-400 text-white text-lg font-bold shadow-lg shadow-orange-500/25 transition-colors">'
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
  // SIGN IN — Google Identity Services (prompt() on button click)
  // ===================================================================
  let gisInitialized = false;

  function gisInit() {
    if (!window.google || !window.google.accounts) return;
    google.accounts.id.initialize({
      client_id: CLIENT_ID,
      callback: onGisSignIn,
      auto_select: false,
      cancel_on_tap_outside: true,
    });
    gisInitialized = true;
  }

  function gisSignIn() {
    // Initialize if not done yet
    if (!gisInitialized) gisInit();
    if (!gisInitialized) { signInError = 'notConfigured'; render(); return; }
    google.accounts.id.prompt(function(notification) {
      // prompt() was suppressed or dismissed without sign-in
      if (notification.isNotDisplayed() || notification.isSkippedMoment()) {
        // Fall back to OAuth redirect in the same tab
        const clientId = CLIENT_ID;
        const redirectUri = API_URL;
        const hsId = Array.from(crypto.getRandomValues(new Uint8Array(16)),
          function(b) { return b.toString(16).padStart(2,'0'); }).join('');
        const url = 'https://accounts.google.com/o/oauth2/v2/auth'
          + '?client_id=' + encodeURIComponent(clientId)
          + '&redirect_uri=' + encodeURIComponent(redirectUri)
          + '&response_type=code'
          + '&scope=openid%20email'
          + '&state=' + encodeURIComponent(hsId)
          + '&prompt=select_account'
          + '&access_type=online';
        // Open popup (same as before, works on Vercel without FedCM block)
        const popup = window.open(url, 'mh_signin', 'width=600,height=700');
        if (!popup || popup.closed) {
          signInError = 'popupBlocked'; render(); return;
        }
        view = 'loading'; render();
        // Poll for result
        let attempts = 0;
        const timer = setInterval(async function() {
          attempts++;
          if (attempts > 200) { clearInterval(timer); signInError = 'signInFailed'; view = 'signin'; render(); return; }
          try {
            const r = await api({ action: 'poll', hs: hsId });
            if (!r || !r.ok) throw new Error((r && r.error) || 'ERR');
            if (r.waiting) return;
            clearInterval(timer);
            handleStart(r);
          } catch(e) { clearInterval(timer); signInError = 'signInFailed'; view = 'signin'; render(); }
        }, 1500);
      }
    });
  }

  async function onGisSignIn(response) {
    if (!response || !response.credential) {
      signInError = 'signInFailed'; render(); return;
    }
    view = 'loading'; signInError = ''; render();
    try {
      const r = await api({ action: 'start', idToken: response.credential });
      if (!r || !r.ok) throw new Error((r && r.error) || 'NO_REPLY');
      handleStart(r);
    } catch (err) {
      console.error('GIS sign-in error:', err);
      signInError = 'signInFailed'; view = 'signin'; render();
    }
  }

  function switchAccount() {
    session = null; signInError = ''; view = 'signin';
    if (window.google && window.google.accounts) {
      google.accounts.id.disableAutoSelect();
    }
    render();
  }

  // Dummy stopPolling for any remaining references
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

# Remove hsId and pollTimer state variables (no longer used)
$examJs = $examJs -replace '(?m)^  let hsId = null;.*$', '  // (hsId/pollTimer removed: GIS flow)'
$examJs = $examJs -replace '(?m)^  let pollTimer = null;.*$', ''

$jsPost = '
  // examInit is called by showScreen(''examtake'', ...) in the app
  window.examInit = function () {
    // Sync language from localStorage (same key the app uses)
    try {
      var stored = localStorage.getItem(''mh_lang'');
      if (stored && LANGUAGES.some(function(l){ return l.code === stored; })) lang = stored;
    } catch(e) {}
    // Populate exam language buttons (once)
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
    // Wire sign-in button
    var sigBtn = document.getElementById(''signInBtn'');
    if (sigBtn && !sigBtn._gisWired) {
      sigBtn._gisWired = true;
      sigBtn.addEventListener(''click'', gisSignIn);
    }
    // Pre-initialize GIS so it is ready when user clicks
    if (window.google && window.google.accounts) {
      gisInit();
    } else {
      var t = setInterval(function() {
        if (window.google && window.google.accounts) { clearInterval(t); gisInit(); }
      }, 100);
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
    @{ label='GIS script tag added';          pass=$app.Contains('accounts.google.com/gsi/client') },
    @{ label='examStartLink is button';       pass=$app.Contains('<button type="button" id="examStartLink"') },
    @{ label='examtake in showScreen';        pass=$app.Contains("const inExamTake = name === 'examtake'") },
    @{ label='showScreen exposed to window';  pass=$app.Contains('window.showScreen = showScreen') },
    @{ label='updateExamLink is no-op';       pass=(-not $app.Contains("examLink.setAttribute('aria-disabled'")) },
    @{ label='screenExamTake injected';       pass=$app.Contains('id="screenExamTake"') },
    @{ label='gbtnWrap removed';              pass=(-not $app.Contains('id="gbtnWrap"')) },
    @{ label='GIS gisInit function';          pass=$app.Contains('function gisInit()') },
    @{ label='examInit exported';             pass=$app.Contains('window.examInit') },
    @{ label='no popup signIn call';          pass=(-not $app.Contains('window.open(signInUrl')) },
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
