
$path = Join-Path $PSScriptRoot "frontend\app.js"

if (-not (Test-Path -LiteralPath $path)) {
    throw "Arquivo frontend\app.js nao encontrado."
}

$lines = @(Get-Content -LiteralPath $path)

if ($lines.Count -ne 36) {
    throw "O arquivo tem uma estrutura diferente da esperada. Nenhuma alteracao foi feita."
}

if (
    $lines[0] -notmatch '^const state=' -or
    $lines[3] -notmatch '^async function api' -or
    $lines[4] -notmatch '^function showLogin' -or
    $lines[6] -notmatch "login-form" -or
    $lines[7] -notmatch "logout" -or
    $lines[35] -notmatch '^if\(state\.token\)'
) {
    throw "Os trechos esperados nao foram encontrados. Nenhuma alteracao foi feita."
}

$lines[0] = @'
const state={token:localStorage.getItem('siglog_token')||'',base:localStorage.getItem('siglog_api')||'/api/v1',page:'overview',inventory:[],products:new Map(),receipts:[],pickings:[],lastShipment:null,user:(()=>{try{return JSON.parse(localStorage.getItem('siglog_user')||'null')}catch{return null}})()};
'@

$lines[3] = @'
async function api(path,options={}){const headers={...(state.token?{'Authorization':'Bearer '+state.token}:{}),...(options.body?{'Content-Type':'application/json'}:{}),...(options.headers||{})};const res=await fetch(state.base.replace(/\/$/,'')+path,{...options,headers});const raw=await res.text();let data=null;try{data=raw?JSON.parse(raw):null}catch{data=raw}if(!res.ok){const msg=data?.message||data?.detail||`HTTP ${res.status}`;throw new Error(msg)}return data}
'@

$lines[4] = @'
function showLogin(){$('#login-screen').classList.remove('hidden');$('#app').classList.add('hidden');$('#login-email').value='';$('#login-password').value='';$('#api-base').value=state.base;$('#login-error').textContent=''}
'@

$lines[5] = @'
function showApp(){$('#login-screen').classList.add('hidden');$('#app').classList.remove('hidden');const name=$('.user-chip b');const role=$('.user-chip small');if(name)name.textContent=state.user?.nome||'Operador';if(role)role.textContent=state.user?.perfil||'Usuario autenticado';navigate(state.page)}
'@

$lines[6] = @'
$('#login-form').addEventListener('submit',async e=>{e.preventDefault();const email=$('#login-email').value.trim().toLowerCase();const senha=$('#login-password').value;state.token='';state.base=$('#api-base').value.trim().replace(/\/$/,'');$('#login-error').textContent='';try{const result=await api('/auth/login',{method:'POST',body:JSON.stringify({email,senha})});if(!result?.access_token)throw new Error('A API nao retornou um token de acesso.');state.token=result.access_token;state.user=result.usuario||null;localStorage.setItem('siglog_token',state.token);localStorage.setItem('siglog_api',state.base);localStorage.setItem('siglog_user',JSON.stringify(state.user));$('#login-password').value='';await api('/inventory?page=1&size=1');showApp();toast('Acesso validado com sucesso.')}catch(err){state.token='';state.user=null;localStorage.removeItem('siglog_token');localStorage.removeItem('siglog_user');$('#login-error').textContent='Nao foi possivel entrar: '+err.message}});
'@

$lines[7] = @'
$('#logout').addEventListener('click',()=>{state.token='';state.user=null;localStorage.removeItem('siglog_token');localStorage.removeItem('siglog_user');showLogin()});$('#nav').addEventListener('click',e=>{const b=e.target.closest('[data-page]');if(b)navigate(b.dataset.page)});
'@

$lines[35] = @'
if(state.token){(async()=>{try{await api('/inventory?page=1&size=1');showApp()}catch{state.token='';state.user=null;localStorage.removeItem('siglog_token');localStorage.removeItem('siglog_user');showLogin()}})()}else showLogin();
'@

Set-Content -LiteralPath $path -Value $lines -Encoding UTF8

Write-Host "Autenticacao do frontend atualizada com sucesso."
Write-Host "As demais funcoes do app.js foram preservadas."
