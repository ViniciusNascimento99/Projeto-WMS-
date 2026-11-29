# SIG-Log WMS - carga de dados demonstrativos
# Execute na pasta raiz do projeto WMS-GitHub.
# O script usa a API local e nao altera nem apaga registros existentes.

$ErrorActionPreference = "Stop"
$BaseUrl = "http://localhost:8001/api/v1"
$ManifestPath = Join-Path $env:TEMP "siglog-wms-seed-demo-manifest.json"

function Save-Manifest {
    $script:Manifest | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $ManifestPath -Encoding UTF8
}

function Invoke-Wms {
    param(
        [Parameter(Mandatory=$true)][string]$Method,
        [Parameter(Mandatory=$true)][string]$Path,
        $Body = $null
    )
    $params = @{
        Method = $Method
        Uri = "$BaseUrl$Path"
        Headers = @{ Authorization = "Bearer $script:Token" }
        TimeoutSec = 45
    }
    if ($null -ne $Body) {
        $params.ContentType = "application/json"
        $params.Body = ($Body | ConvertTo-Json -Depth 10 -Compress)
    }
    return Invoke-RestMethod @params
}

function Get-DbValue {
    param([string]$Sql)
    $output = & docker compose exec -T postgres psql -U wms -d wms -At -c $Sql 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao consultar o PostgreSQL: $($output -join ' ')"
    }
    return (($output | Out-String).Trim())
}

function Save-Step {
    param([string]$Key, $Value)
    $script:Manifest.$Key = $Value
    Save-Manifest
}

Write-Host ""
Write-Host "SIG-Log WMS - carga demonstrativa" -ForegroundColor Cyan
Write-Host "API: $BaseUrl"
Write-Host "Manifesto local: $ManifestPath"
Write-Host ""

# Confere se a API e o PostgreSQL estao acessiveis.
try {
    $health = Invoke-RestMethod -Method Get -Uri "http://localhost:8001/health" -TimeoutSec 10
    if ($health.status -ne "healthy") { throw "API nao confirmou status healthy." }
    $null = Get-DbValue "SELECT 1;"
} catch {
    throw "Verifique se os containers API e PostgreSQL estao ativos. Detalhe: $($_.Exception.Message)"
}

# Login: senha solicitada de forma protegida e nunca gravada no manifesto.
$email = Read-Host "E-mail do usuario cadastrado no SIG-Log"
$securePassword = Read-Host "Senha do usuario" -AsSecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
try {
    $plainPassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    $loginBody = @{ email = $email.Trim().ToLower(); senha = $plainPassword }
    $login = Invoke-RestMethod -Method Post -Uri "$BaseUrl/auth/login" `
        -ContentType "application/json" `
        -Body ($loginBody | ConvertTo-Json -Compress) -TimeoutSec 30
    $script:Token = $login.access_token
    if ([string]::IsNullOrWhiteSpace($script:Token)) { throw "A API nao retornou token." }
} finally {
    if ($bstr -ne [IntPtr]::Zero) {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
    $plainPassword = $null
    $loginBody = $null
    $securePassword = $null
}
Write-Host "Autenticacao concluida." -ForegroundColor Green

if (Test-Path -LiteralPath $ManifestPath) {
    try {
        $script:Manifest = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
        Write-Host "Manifesto anterior encontrado. Vou continuar/reutilizar os registros registrados."
    } catch {
        throw "O manifesto existente nao pode ser lido. Nao o apague; envie esta mensagem para analisarmos: $ManifestPath"
    }
} else {
    $script:Manifest = [pscustomobject]@{
        Products = @{}
        Addresses = @{}
        Receipts = @{}
        Allocations = @{}
        Pickings = @{}
        Packings = @{}
        Shipments = @{}
    }
    Save-Manifest
}

# Catalogo: oito novos produtos de demonstracao.
$catalog = @(
    @{ sku="DEMO-ELE-001"; description="Mouse sem fio"; unit="UN" },
    @{ sku="DEMO-ELE-002"; description="Teclado USB"; unit="UN" },
    @{ sku="DEMO-ELE-003"; description="Monitor 24 polegadas"; unit="UN" },
    @{ sku="DEMO-ELE-004"; description="Cabo HDMI 2 metros"; unit="UN" },
    @{ sku="DEMO-ELE-005"; description="Headset USB"; unit="UN" },
    @{ sku="DEMO-ELE-006"; description="Suporte para notebook"; unit="UN" },
    @{ sku="DEMO-ELE-007"; description="Hub USB 4 portas"; unit="UN" },
    @{ sku="DEMO-ELE-008"; description="Webcam Full HD"; unit="UN" }
)

$existingProducts = Invoke-Wms -Method GET -Path "/products"
foreach ($item in $catalog) {
    $product = $existingProducts | Where-Object { $_.sku -eq $item.sku } | Select-Object -First 1
    if (-not $product) {
        $product = Invoke-Wms -Method POST -Path "/products" -Body $item
        $existingProducts += $product
        Write-Host "Produto criado: $($item.sku)"
    } else {
        Write-Host "Produto ja existe: $($item.sku)"
    }
    Save-Step -Key "Products" -Value $script:Manifest.Products
    $script:Manifest.Products | Add-Member -NotePropertyName $item.sku -NotePropertyValue $product.id -Force
    Save-Manifest
}

# Enderecos: consulta no banco para evitar repetir POST em execucoes futuras.
for ($i = 1; $i -le 8; $i++) {
    $code = "DEMO-A{0:D2}" -f $i
    $known = $script:Manifest.Addresses.PSObject.Properties[$code]
    if ($known) { continue }

    $escapedCode = $code.Replace("'", "''")
    $exists = Get-DbValue "SELECT COUNT(*) FROM public.addresses WHERE code='$escapedCode';"
    if ([int]$exists -eq 0) {
        $body = @{
            code = $code
            capacity = 500
            aisle = ("A{0:D2}" -f $i)
            shelf = "01"
            level = 1
        }
        $null = Invoke-Wms -Method POST -Path "/addresses" -Body $body
        Write-Host "Endereco criado: $code"
    } else {
        Write-Host "Endereco ja existe: $code"
    }
    $script:Manifest.Addresses | Add-Member -NotePropertyName $code -NotePropertyValue $true -Force
    Save-Manifest
}

# Recebimento, conferencia, armazenagem e movimento de entrada.
for ($i = 1; $i -le 8; $i++) {
    $sku = "DEMO-ELE-{0:D3}" -f $i
    $orderNo = "{0:D3}" -f $i
    $productId = $script:Manifest.Products.$sku
    if ([string]::IsNullOrWhiteSpace($productId)) { throw "ID nao encontrado para $sku." }

    $cargo = "CARGA-DEMO-20261128-$orderNo"
    $receiptId = $script:Manifest.Receipts.PSObject.Properties[$sku].Value
    if ([string]::IsNullOrWhiteSpace($receiptId)) {
        $escapedCargo = $cargo.Replace("'", "''")
        $receiptId = Get-DbValue "SELECT id FROM public.receipts WHERE cargo_id='$escapedCargo' LIMIT 1;"
        if ([string]::IsNullOrWhiteSpace($receiptId)) {
            $receipt = Invoke-Wms -Method POST -Path "/receipts" -Body @{
                cargoId = $cargo
                invoiceNumber = "NF-DEMO-$orderNo"
                items = @(@{ productId=$sku; expectedQuantity=40 })
            }
            $receiptId = $receipt.id
        }
        $script:Manifest.Receipts | Add-Member -NotePropertyName $sku -NotePropertyValue $receiptId -Force
        Save-Manifest
    }

    $receiptStatus = Get-DbValue "SELECT status FROM public.receipts WHERE id='$receiptId';"
    if ($receiptStatus -eq "AGUARDANDO") {
        $null = Invoke-Wms -Method POST -Path "/receipts/$receiptId/conference" -Body @{
            items = @(@{ productId=$sku; countedQuantity=40 })
        }
        Write-Host "Recebimento conferido: $sku"
    } elseif ($receiptStatus -notin @("CONFERIDA","ARMAZENADA")) {
        throw "Recebimento $receiptId esta com status inesperado: $receiptStatus"
    }

    $addressCode = "DEMO-A{0:D2}" -f $i
    $stock = Invoke-Wms -Method GET -Path "/inventory/$productId"
    $line = $stock | Where-Object { $_.addressCode -eq $addressCode } | Select-Object -First 1
    if (-not $line -or [int]$line.quantity -lt 40) {
        $waiting = Get-DbValue "SELECT COALESCE(quantity,0) FROM public.awaiting_storage WHERE product_id='$productId';"
        if ([int]$waiting -ge 40) {
            $null = Invoke-Wms -Method POST -Path "/allocations" -Body @{
                productId = $sku
                addressCode = $addressCode
                quantity = 40
            }
            Write-Host "Armazenagem concluida: $sku -> $addressCode"
        } else {
            throw "Nao ha 40 unidades aguardando armazenagem para $sku. Saldo aguardando: $waiting"
        }
    }
    Save-Step -Key "Allocations" -Value $script:Manifest.Allocations
}

# Picking, confirmacao, embalagem e expedicao.
for ($i = 1; $i -le 8; $i++) {
    $sku = "DEMO-ELE-{0:D3}" -f $i
    $orderNo = "{0:D3}" -f $i
    $orderId = "PED-DEMO-$orderNo"
    $productId = $script:Manifest.Products.$sku

    $pickingId = $script:Manifest.Pickings.PSObject.Properties[$orderId].Value
    if ([string]::IsNullOrWhiteSpace($pickingId)) {
        $pickingId = Get-DbValue "SELECT id FROM public.picking_orders WHERE order_id='$orderId' ORDER BY id LIMIT 1;"
        if ([string]::IsNullOrWhiteSpace($pickingId)) {
            $picking = Invoke-Wms -Method POST -Path "/picking" -Body @{
                orderId = $orderId
                items = @(@{ productId=$sku; quantity=3 })
            }
            $pickingId = $picking.id
        }
        $script:Manifest.Pickings | Add-Member -NotePropertyName $orderId -NotePropertyValue $pickingId -Force
        Save-Manifest
    }

    $pickStatus = Get-DbValue "SELECT status FROM public.picking_orders WHERE id='$pickingId';"
    if ($pickStatus -ne "SEPARADA") {
        $pickedCount = Get-DbValue "SELECT COUNT(*) FROM public.picking_items WHERE picking_id='$pickingId' AND picked=true;"
        if ([int]$pickedCount -eq 0) {
            $null = Invoke-Wms -Method POST -Path "/picking/$pickingId/pick" -Body @{
                productId = $sku
                quantity = 3
            }
        } else {
            throw "Picking $orderId parcialmente processado. Parei para evitar baixa duplicada."
        }
    }

    $packingId = Get-DbValue "SELECT id FROM public.packing_orders WHERE order_id='$orderId' LIMIT 1;"
    if ([string]::IsNullOrWhiteSpace($packingId)) {
        $null = Invoke-Wms -Method POST -Path "/packing" -Body @{
            orderId = $orderId
            volumes = 1
        }
        Write-Host "Pedido embalado: $orderId"
    }

    $shipmentId = Get-DbValue "SELECT so.shipment_id FROM public.shipment_orders so WHERE so.order_id='$orderId' LIMIT 1;"
    if ([string]::IsNullOrWhiteSpace($shipmentId)) {
        $shipment = Invoke-Wms -Method POST -Path "/shipments" -Body @{
            orderIds = @($orderId)
            destination = "Centro de Distribuicao - Recife/PE"
        }
        $shipmentId = $shipment.shipmentId
        Write-Host "Expedicao criada: $orderId"
    }
    $script:Manifest.Shipments | Add-Member -NotePropertyName $orderId -NotePropertyValue $shipmentId -Force
    Save-Manifest
}

Write-Host ""
Write-Host "Carga demonstrativa concluida." -ForegroundColor Green
Write-Host "Foram processados 8 produtos, 8 enderecos, 8 recebimentos, 8 armazenagens,"
Write-Host "8 pedidos separados, 8 embalagens e 8 expedicoes."
Write-Host "O manifesto com os IDs ficou em: $ManifestPath"
Write-Host "Consulte o SIG-Log no navegador e atualize as telas."
