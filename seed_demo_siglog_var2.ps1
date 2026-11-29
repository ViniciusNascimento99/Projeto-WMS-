$ErrorActionPreference = "Stop"
$BaseUrl = "http://localhost:8001"
$Api = "$BaseUrl/api/v1"
$ManifestPath = Join-Path $env:TEMP "siglog-wms-seed-demo-var2-manifest.json"

function SqlQuote([string]$Value) {
    return "'" + $Value.Replace("'", "''") + "'"
}

function Get-DbValue([string]$Sql) {
    $result = & docker compose exec -T postgres psql -U wms -d wms -At -c $Sql
    if ($LASTEXITCODE -ne 0) { throw "Falha ao consultar PostgreSQL." }
    return (($result | Out-String).Trim())
}

function Save-Manifest {
    $Manifest | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $ManifestPath -Encoding UTF8
}

function Invoke-Wms([string]$Method, [string]$Path, $Body = $null) {
    $params = @{
        Method = $Method
        Uri = "$Api$Path"
        Headers = @{ Authorization = "Bearer $Token" }
        ContentType = "application/json"
    }
    if ($null -ne $Body) {
        $params.Body = ($Body | ConvertTo-Json -Depth 10 -Compress)
    }
    return Invoke-RestMethod @params
}

Write-Host "`n=== SIG-Log WMS - Carga demonstrativa variada 2 ===" -ForegroundColor Cyan
Write-Host "Esta carga adiciona novos registros e preserva os dados existentes."
Write-Host "Nao execute docker compose down -v durante este processo.`n"

try {
    $health = Invoke-RestMethod -Method Get -Uri "$BaseUrl/health"
} catch {
    throw "API indisponivel em $BaseUrl. Confira se os containers estao ativos."
}

$email = Read-Host "E-mail do administrador"
$securePassword = Read-Host "Senha do administrador" -AsSecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
try {
    $plainPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    $loginBody = @{ email = $email; senha = $plainPassword } | ConvertTo-Json -Compress
    $login = Invoke-RestMethod -Method Post -Uri "$Api/auth/login" -ContentType "application/json" -Body $loginBody
    $Token = $login.access_token
} finally {
    if ($bstr -ne [IntPtr]::Zero) {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
    $plainPassword = $null
    $loginBody = $null
    $securePassword = $null
}
if (-not $Token) { throw "Login nao retornou token de acesso." }

if (Test-Path -LiteralPath $ManifestPath) {
    $Manifest = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
} else {
    $Manifest = [pscustomobject]@{
        Products = [pscustomobject]@{}
        Addresses = [pscustomobject]@{}
        Receipts = [pscustomobject]@{}
        Pickings = [pscustomobject]@{}
        Packings = [pscustomobject]@{}
        Shipments = [pscustomobject]@{}
    }
    Save-Manifest
}

# Quantidades intencionalmente diferentes para gerar saldos variados.
$items = @(
    @{ Sku="DEMO-ALM-101"; Description="Cafe torrado 500 g"; Unit="UN"; Qty=65; Pick=5; Volumes=2; Destination="Loja Centro - Recife/PE" },
    @{ Sku="DEMO-ALM-102"; Description="Arroz tipo 1 5 kg"; Unit="PCT"; Qty=48; Pick=8; Volumes=3; Destination="Unidade Boa Viagem - Recife/PE" },
    @{ Sku="DEMO-LIM-103"; Description="Detergente neutro 500 ml"; Unit="UN"; Qty=90; Pick=12; Volumes=2; Destination="Filial Olinda - PE" },
    @{ Sku="DEMO-LIM-104"; Description="Sabao em po 1 kg"; Unit="PCT"; Qty=32; Pick=3; Volumes=1; Destination="Unidade Jaboatao - PE" },
    @{ Sku="DEMO-ESC-105"; Description="Papel A4 pacote 500 folhas"; Unit="PCT"; Qty=75; Pick=9; Volumes=4; Destination="Escritorio Recife - PE" },
    @{ Sku="DEMO-ESC-106"; Description="Caneta azul caixa com 50"; Unit="CX"; Qty=54; Pick=6; Volumes=2; Destination="Loja Centro - Recife/PE" },
    @{ Sku="DEMO-UTL-107"; Description="Garrafa termica 1 litro"; Unit="UN"; Qty=110; Pick=15; Volumes=5; Destination="Filial Paulista - PE" },
    @{ Sku="DEMO-UTL-108"; Description="Pilha alcalina pacote com 4"; Unit="PCT"; Qty=43; Pick=4; Volumes=2; Destination="Unidade Camaragibe - PE" }
)

for ($i = 0; $i -lt $items.Count; $i++) {
    $item = $items[$i]
    $sku = $item.Sku
    $address = "DEMO-B{0:D2}" -f ($i + 1)
    $cargo = "CARGA-VAR2-20261128-{0:D3}" -f ($i + 1)
    $invoice = "NF-VAR2-{0:D3}" -f ($i + 1)
    $order = "PED-VAR2-{0:D3}" -f ($i + 1)
    $shipment = "EXP-VAR2-{0:D3}" -f ($i + 1)

    Write-Host "`n[$($i+1)/8] $($item.Description) - recebimento $($item.Qty), separacao $($item.Pick)" -ForegroundColor Yellow

    # Produto: localizar pelo SKU antes de criar, para permitir retomada segura.
    $productId = Get-DbValue "SELECT id FROM public.products WHERE sku=$(SqlQuote $sku) LIMIT 1;"
    if (-not $productId) {
        $null = Invoke-Wms "Post" "/products" @{
            sku = $sku; description = $item.Description; unit = $item.Unit
        }
        $productId = Get-DbValue "SELECT id FROM public.products WHERE sku=$(SqlQuote $sku) LIMIT 1;"
    }
    if (-not $productId) { throw "Nao foi possivel localizar/criar produto $sku." }

    # Endereco: criar somente se ainda nao existir.
    $addressExists = Get-DbValue "SELECT COUNT(*) FROM public.addresses WHERE code=$(SqlQuote $address);"
    if ([int]$addressExists -eq 0) {
        $null = Invoke-Wms "Post" "/addresses" @{
            code = $address; capacity = 500; aisle = ("B{0:D2}" -f ($i+1)); shelf = "02"; level = 1
        }
    }

    # Recebimento e conferencia.
    $receiptId = Get-DbValue "SELECT id FROM public.receipts WHERE cargo_id=$(SqlQuote $cargo) LIMIT 1;"
    if (-not $receiptId) {
        $receipt = Invoke-Wms "Post" "/receipts" @{
            cargoId = $cargo
            invoiceNumber = $invoice
            items = @(@{ productId = $productId; expectedQuantity = $item.Qty })
        }
        $receiptId = [string]$receipt.id
    }
    if (-not $receiptId) { throw "Recebimento $cargo sem ID retornado." }

    $receiptStatus = Get-DbValue "SELECT status FROM public.receipts WHERE id=$(SqlQuote $receiptId);"
    if ($receiptStatus -eq "AGUARDANDO") {
        $null = Invoke-Wms "Post" "/receipts/$receiptId/conference" @{
            items = @(@{ productId = $productId; countedQuantity = $item.Qty })
        }
    }
    $receiptStatus = Get-DbValue "SELECT status FROM public.receipts WHERE id=$(SqlQuote $receiptId);"
    if ($receiptStatus -notin @("CONFERIDA","ARMAZENADA")) {
        throw "Recebimento $cargo ficou com status inesperado: $receiptStatus."
    }

    # Armazenagem: verifica saldo e mercadoria aguardando antes de alocar.
    $balance = Get-DbValue "SELECT COALESCE(quantity,0) FROM public.stock_balances WHERE product_id=$(SqlQuote $productId) AND address_code=$(SqlQuote $address);"
    if (-not $balance) { $balance = "0" }
    if ([int]$balance -eq 0) {
        $awaiting = Get-DbValue "SELECT COALESCE(quantity,0) FROM public.awaiting_storage WHERE product_id=$(SqlQuote $productId);"
        if ([int]$awaiting -lt $item.Qty) {
            throw "Quantidade aguardando armazenagem insuficiente para $sku. Encontrado: $awaiting."
        }
        $null = Invoke-Wms "Post" "/allocations" @{
            productId = $productId; addressCode = $address; quantity = $item.Qty
        }
    } elseif ([int]$balance -ne $item.Qty) {
        throw "Saldo parcial inesperado em $address para $sku ($balance). Interrompendo para evitar duplicidade."
    }

    # Pedido, separacao e confirmacao.
    $pickingId = Get-DbValue "SELECT id FROM public.picking_orders WHERE order_id=$(SqlQuote $order) LIMIT 1;"
    if (-not $pickingId) {
        $picking = Invoke-Wms "Post" "/picking" @{
            orderId = $order
            items = @(@{ productId = $productId; quantity = $item.Pick })
        }
        $pickingId = [string]$picking.id
    }
    if (-not $pickingId) { throw "Picking $order sem ID." }

    $pickedCount = Get-DbValue "SELECT COUNT(*) FROM public.picking_items WHERE picking_id=$(SqlQuote $pickingId) AND picked=true;"
    if ([int]$pickedCount -eq 0) {
        $null = Invoke-Wms "Post" "/picking/$pickingId/pick" @{
            productId = $productId; quantity = $item.Pick
        }
    } elseif ([int]$pickedCount -ne 1) {
        throw "Picking $order tem estado inesperado; interrompendo com seguranca."
    }

    # Embalagem.
    $packingExists = Get-DbValue "SELECT COUNT(*) FROM public.packing_orders WHERE order_id=$(SqlQuote $order);"
    if ([int]$packingExists -eq 0) {
        $null = Invoke-Wms "Post" "/packing" @{ orderId = $order; volumes = $item.Volumes }
    }

    # Expedicao.
    $shipmentExists = Get-DbValue "SELECT COUNT(*) FROM public.shipment_orders so JOIN public.shipments s ON s.shipment_id=so.shipment_id WHERE so.order_id=$(SqlQuote $order);"
    if ([int]$shipmentExists -eq 0) {
        $null = Invoke-Wms "Post" "/shipments" @{
            orderIds = @($order); destination = $item.Destination
        }
    }

    foreach ($key in @("Products","Addresses","Receipts","Pickings","Packings","Shipments")) {
        if ($null -eq $Manifest.$key) {
            $Manifest | Add-Member -NotePropertyName $key -NotePropertyValue ([pscustomobject]@{}) -Force
        }
    }
    $Manifest.Products | Add-Member -NotePropertyName $sku -NotePropertyValue $productId -Force
    $Manifest.Addresses | Add-Member -NotePropertyName $address -NotePropertyValue $address -Force
    $Manifest.Receipts | Add-Member -NotePropertyName $cargo -NotePropertyValue $receiptId -Force
    $Manifest.Pickings | Add-Member -NotePropertyName $order -NotePropertyValue $pickingId -Force
    $Manifest.Packings | Add-Member -NotePropertyName $order -NotePropertyValue $order -Force
    $Manifest.Shipments | Add-Member -NotePropertyName $order -NotePropertyValue $shipment -Force
    Save-Manifest

    $remaining = $item.Qty - $item.Pick
    Write-Host "OK: $sku | saldo esperado apos separacao: $remaining | endereco: $address" -ForegroundColor Green
}

$Token = $null
Write-Host "`nCarga demonstrativa variada concluida!" -ForegroundColor Green
Write-Host "8 novos produtos, 8 enderecos, 8 recebimentos, 8 armazenagens,"
Write-Host "8 pedidos separados, 8 embalagens e 8 expedicoes."
Write-Host "Manifesto: $ManifestPath"
Write-Host "`nAtualize o navegador com Ctrl+F5 para conferir os dados."
