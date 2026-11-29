
$ErrorActionPreference = 'Stop'

$path = Join-Path $PSScriptRoot 'app.js'
$content = [System.IO.File]::ReadAllText($path)

$productsPattern = '(?s)async function productsPage\(\)\{.*?\}(?=\r?\nfunction productForm)'
$tailPattern = '(?s)if\(state\.token\)\{\(async\(\)=>\{.*?\}\)\(\)\}else showLogin\(\);\s*$'

if ([regex]::Matches($content, $productsPattern).Count -ne 1) {
    throw 'Não foi possível localizar productsPage com segurança. Arquivo não alterado.'
}

if ([regex]::Matches($content, $tailPattern).Count -ne 1) {
    throw 'Não foi possível localizar o bloco de inicialização com segurança. Arquivo não alterado.'
}

$productsReplacement = @'
async function productsPage(){const inv=await loadInventory();const ids=[...new Set(inv.map(x=>x.productId))];$('#page-content').innerHTML=pageHead('products',`<button class="btn primary" onclick="productForm()">+ Cadastrar produto</button>`)+`<div class="notice warning">A API ainda não disponibiliza uma listagem GET /products. Esta relação mostra os produtos encontrados no estoque. O cadastro e a consulta individual usam os endpoints existentes.</div><div class="panel"><div class="panel-head"><h3>Produtos identificados no estoque</h3></div>${ids.length?ids.map(id=>{const p=state.products.get(id);return `<div class="product-card"><b>${esc(p?.description||id)}</b><small>SKU/ID: ${esc(p?.sku||id)} · Unidade: ${esc(p?.unit||'—')}</small><button class="small-btn" onclick="productDetail('${esc(id)}')">Consultar detalhes</button></div>`}).join(''):'<div class="empty">Nenhum produto foi localizado no saldo atual. Você pode cadastrar o primeiro produto.</div>'}</div>`}
'@

$tailReplacement = @'
async function checkSetup(){try{const res=await fetch((state.base||'/api/v1')+'/auth/status');const d=await res.json();const need=!!d.precisa_cadastro;$('#register-box').classList.toggle('hidden',!need);$('#login-box').classList.toggle('hidden',need)}catch(e){$('#register-box').classList.add('hidden');$('#login-box').classList.remove('hidden')}}
$('#register-form').addEventListener('submit',async e=>{e.preventDefault();$('#register-error').textContent='';$('#register-notice').textContent='';const payload={razao_social:$('#reg-razao').value.trim(),cnpj:$('#reg-cnpj').value.trim(),nome:$('#reg-nome').value.trim(),email:$('#reg-email').value.trim().toLowerCase(),senha:$('#reg-senha').value};try{const res=await fetch((state.base||'/api/v1')+'/auth/registrar',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(payload)});const d=await res.json().catch(()=>null);if(!res.ok)throw new Error(d?.message||d?.detail||'HTTP '+res.status);$('#register-form').classList.add('hidden');$('#register-notice').textContent=d?.message||'Cadastro recebido. A empresa aguarda aprovação do administrador da plataforma.';toast('Cadastro recebido. Aguarde a aprovação.')}catch(err){$('#register-error').textContent='Falha no cadastro: '+err.message}});
(async()=>{await checkSetup();if(state.token){try{await api('/inventory?page=1&size=1');showApp()}catch{state.token='';state.user=null;localStorage.removeItem('siglog_token');localStorage.removeItem('siglog_user');showLogin()}}else showLogin()})();
'@

$content = [regex]::Replace(
    $content,
    $productsPattern,
    [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $productsReplacement },
    1
)

$content = [regex]::Replace(
    $content,
    $tailPattern,
    [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $tailReplacement },
    1
)

[System.IO.File]::WriteAllText($path, $content, [System.Text.UTF8Encoding]::new($false))

Write-Host 'app.js atualizado com sucesso.'
