const esc = (s: unknown) => String(s ?? '').replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`)

/** Where the page sends the phone back to once Google is done: the GoMingle app. */
export const APP_RETURN_URL = 'gomingle://signed-in'

type PageState = { kind: 'ready'; clientId: string; state: string } | { kind: 'off' } | { kind: 'invalid' }

function shell(body: string, script = '') {
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex"><title>Continue with Google · GoMingle</title>
<style>
*{box-sizing:border-box}body{margin:0;font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;background:#14102A;color:#F4F2FA;min-height:100vh;display:grid;place-items:center;padding:24px}
.card{width:100%;max-width:380px;text-align:center}
.brand{font-size:22px;font-weight:700;letter-spacing:-.01em;margin:0 0 28px}.brand span{color:#FF6F5A}
h1{font-size:20px;font-weight:600;margin:0 0 8px}p{color:#B7B1CC;font-size:15px;line-height:1.5;margin:0 0 24px}
#g{display:flex;justify-content:center;min-height:44px}
.msg{display:none;border-radius:12px;padding:12px 14px;font-size:14px;line-height:1.45;margin:16px 0 0;text-align:left}
.err{background:rgba(255,111,90,.12);color:#FFB4A8}.ok{background:rgba(20,239,222,.10);color:#9FF7EF}
a.btn{display:inline-block;margin-top:20px;background:#FF6F5A;color:#14102A;font-weight:600;text-decoration:none;border-radius:999px;padding:12px 24px}
</style></head><body><main class="card"><div class="brand">Go<span>Mingle</span></div>${body}</main>${script}</body></html>`
}

/** The page the Mingler app opens in the phone's browser for "Continue with Google". */
export function googlePage(page: PageState): string {
  if (page.kind === 'invalid') {
    return shell('<h1>This link has expired</h1><p>Go back to the GoMingle app and tap Continue with Google again.</p>')
  }
  if (page.kind === 'off') {
    return shell('<h1>Not available right now</h1><p>Continue with Google is not available at the moment. Go back to the app and use your mobile number or email.</p>')
  }
  const data = JSON.stringify({ clientId: page.clientId, state: page.state, back: APP_RETURN_URL }).replace(/</g, '\\u003c')
  return shell(
    `<h1>Continue with Google</h1><p>Choose your Google account. You'll go straight back to the app.</p>
<div id="g"></div><div id="err" class="msg err" role="alert"></div>
<div id="ok" class="msg ok" role="status">You're signed in. Returning to the GoMingle app…</div>
<a id="back" class="btn" href="${esc(APP_RETURN_URL)}" style="display:none">Open GoMingle</a>`,
    `<script>window.__gm=${data}</script>
<script>
function gmDone(r){var c=window.__gm,e=document.getElementById('err');e.style.display='none';
fetch(location.pathname.replace(/\\/google$/,'/google/complete'),{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({state:c.state,credential:r.credential})})
.then(function(x){return x.json().then(function(b){return{ok:x.ok,b:b}})})
.then(function(x){if(!x.ok){throw new Error((x.b&&x.b.error&&x.b.error.message)||'Something went wrong. Try again.')}
document.getElementById('g').style.display='none';document.getElementById('ok').style.display='block';document.getElementById('back').style.display='inline-block';location.href=c.back})
.catch(function(err){e.textContent=err.message||'Something went wrong. Try again.';e.style.display='block'})}
function gmInit(){var c=window.__gm;google.accounts.id.initialize({client_id:c.clientId,callback:gmDone,ux_mode:'popup',auto_select:false});
google.accounts.id.renderButton(document.getElementById('g'),{theme:'filled_black',size:'large',shape:'pill',text:'continue_with',width:300})}
</script>
<script src="https://accounts.google.com/gsi/client" async defer onload="gmInit()"></script>`,
  )
}
