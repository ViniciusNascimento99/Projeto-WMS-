
$ErrorActionPreference = "Stop"

$root = "C:\Users\Vinicius\Downloads\WMS-GitHub"
Set-Location $root

$servicePath = "src\application\services.py"
$apiPath = "src\api\products.py"
$frontendPath = "frontend\app.js"

# Verifica se os arquivos existem
foreach ($path in @($servicePath, $apiPath, $frontendPath)) {
    if (-not (Test-Path $path)) {
        throw "Arquivo não encontrado: $path"
    }
}

# Cria cópias de segurança
$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
Copy-Item $servicePath "$servicePath.$stamp.bak"
Copy-Item $apiPath "$apiPath.$stamp.bak"
Copy-Item $frontendPath "$frontendPath.$stamp.bak"

# Atualiza o serviço
$service = [System.IO.File]::ReadAllText(
    (Join-Path $root $servicePath),
    [System.Text.Encoding]::UTF8
)

$anchor = "    def get_product(self, product_id: str) -> dict:"
$addition = @'
    def list_products(self) -> list[dict]:
        """Retorna todos os produtos cadastrados."""
        return [
            asdict(product)
            for product in sorted(
                self.store.products.values(),
                key=lambda item: (item.description.lower(), item.sku.lower()),
            )
        ]

'@

if ($service.Contains("    def list_products(")) {
    Write-Host "A listagem ja existe no servico."
}
elseif ($service.Contains($anchor)) {
    $service = $service.Replace($anchor, $addition + $anchor)
    [System.IO.File]::WriteAllText(
        (Join-Path $root $servicePath),
        $service,
        [System.Text.UTF8Encoding]::new($false)
    )
}
else {
    throw "Nao foi encontrado o ponto de insercao em services.py."
}

# Atualiza a rota da API
$api = @'
from fastapi import APIRouter, Depends

from src.api import schemas
from src.application.services import WmsService
from src.config.container import get_service

router = APIRouter(prefix="/products", tags=["Products"])


@router.post("", status_code=201, response_model=schemas.Product)
def create_product(body: schemas.ProductCreate, svc: WmsService = Depends(get_service)):
    return svc.create_product(body.sku, body.description, body.unit)


@router.get("", response_model=list[schemas.Product])
def list_products(svc: WmsService = Depends(get_service)):
    return svc.list_products()


@router.get("/{id}", response_model=schemas.Product)
def get_product(id: str, svc: WmsService = Depends(get_service)):
    return svc.get_product(id)
'@

[System.IO.File]::WriteAllText(
    (Join-Path $root $apiPath),
    $api,
    [System.Text.UTF8Encoding]::new($false)
)

# Atualiza a pagina de produtos no frontend
$frontend = [System.IO.File]::ReadAllText(
    (Join-Path $root $frontendPath),
    [System.Text.Encoding]::UTF8
)

$pattern = 'async function productsPage\(\)\{.*?\}(?=\r?\n|$)'

$newFunction = @'
async function productsPage(){try{const products=await api('/products');state.products=new Map(products.map(p=>[p.id,p]));const ids=products.map(p=>p.id);$('#page-content').innerHTML=pageHead('products',`<button class="btn primary" onclick="productForm()">+ Cadastrar produto</button>`)+`<div class="panel"><div class="panel-head"><h3>Catálogo de produtos</h3><span>${products.length} produto(s) cadastrado(s)</span></div>${ids.length?ids.map(id=>{const p=state.products.get(id);return `<div class="product-card"><b>${esc(p.description)}</b><small>SKU: ${esc(p.sku)} · Unidade: ${esc(p.unit)}</small><button class="small-btn" onclick="productDetail('${esc(id)}')">Consultar detalhes</button></div>`}).join(''):'<div class="empty">Nenhum produto cadastrado. Você pode cadastrar o primeiro produto.</div>'}</div>`}catch(error){toast(error.message||'Não foi possível carregar os produtos','error')}}
'@

if ($frontend -notmatch $pattern) {
    throw "Nao foi possivel localizar a funcao productsPage no app.js. Nenhuma alteracao foi feita nesse arquivo."
}

$frontend = [regex]::Replace(
    $frontend,
    $pattern,
    [System.Text.RegularExpressions.MatchEvaluator]{
        param($match)
        $newFunction
    },
    [System.Text.RegularExpressions.RegexOptions]::Singleline
)

[System.IO.File]::WriteAllText(
    (Join-Path $root $frontendPath),
    $frontend,
    [System.Text.UTF8Encoding]::new($false)
)

Write-Host ""
Write-Host "Atualizacao concluida."
Write-Host "Arquivos atualizados: services.py, products.py e app.js"
Write-Host "Copias de seguranca criadas com a extensao .bak"
