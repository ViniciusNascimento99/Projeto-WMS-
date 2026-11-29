
"""Persistência PostgreSQL do SIG-Log WMS.

Carrega os dados do PostgreSQL para as entidades de domínio e sincroniza
as alterações ao final da requisição.

Os produtos são sincronizados temporariamente nas tabelas legada
(public.products) e nova (wms.produto).
"""

from sqlalchemy import select
from sqlalchemy.orm import Session

from src.domain.models import (
    Address,
    Inventory,
    Movement,
    PackingOrder,
    PickingItem,
    PickingOrder,
    Product,
    Receipt,
    ReceiptItem,
    Shipment,
)
from src.infrastructure.models import (
    AddressModel,
    AwaitingStorageModel,
    InventoryMovementModel,
    PackingOrderModel,
    PickingItemModel,
    PickingOrderModel,
    ProductModel,
    ReceiptItemModel,
    ReceiptModel,
    ShipmentModel,
    ShipmentOrderModel,
    StockBalanceModel,
    WmsProductModel,
)


class PostgresStore:
    """Armazenamento PostgreSQL compatível com o WmsService."""

    def __init__(self, session: Session, empresa_id: str):
        self.session = session
        self.empresa_id = str(empresa_id)

        self.products = {}
        self.product_company_ids = {}
        self.addresses = {}
        self.receipts = {}
        self.pickings = {}
        self.packings = {}
        self.shipments = {}
        self.inventory = Inventory()

        self._load()

    def _load(self) -> None:
        """Carrega os registros existentes para as entidades de domínio."""

        # Carrega somente produtos da empresa autenticada.
        company_products = self.session.scalars(
            select(WmsProductModel).where(
                WmsProductModel.company_id == self.empresa_id
            )
        )

        for model in company_products:
            product_id = str(model.id)

            self.product_company_ids[product_id] = self.empresa_id

            self.products[product_id] = Product(
                id=product_id,
                sku=model.sku,
                description=model.description,
                unit=model.unit,
            )

        # Endereços.
        for model in self.session.scalars(select(AddressModel)):
            self.addresses[model.code] = Address(
                code=model.code,
                capacity=model.capacity,
                aisle=model.aisle,
                shelf=model.shelf,
                level=model.level,
                active=model.active,
            )

        # Recebimentos.
        for model in self.session.scalars(select(ReceiptModel)):
            self.receipts[model.id] = Receipt(
                id=model.id,
                cargo_id=model.cargo_id,
                invoice_number=model.invoice_number,
                status=model.status,
                items=[
                    ReceiptItem(
                        product_id=item.product_id,
                        expected_quantity=item.expected_quantity,
                        counted_quantity=item.counted_quantity,
                    )
                    for item in model.items
                ],
            )

        # Saldos de estoque.
        for model in self.session.scalars(select(StockBalanceModel)):
            key = (model.product_id, model.address_code)
            self.inventory._balance[key] = model.quantity
            self.inventory._reserved[key] = model.reserved_quantity

        # Produtos aguardando armazenagem.
        for model in self.session.scalars(select(AwaitingStorageModel)):
            self.inventory._awaiting[model.product_id] = model.quantity

        # Movimentações.
        for model in self.session.scalars(select(InventoryMovementModel)):
            self.inventory.movements.append(
                Movement(
                    id=model.id,
                    product_id=model.product_id,
                    type=model.type,
                    quantity=model.quantity,
                    address_code=model.address_code,
                    timestamp=model.timestamp,
                )
            )

        # Separações.
        for model in self.session.scalars(select(PickingOrderModel)):
            self.pickings[model.id] = PickingOrder(
                id=model.id,
                order_id=model.order_id,
                status=model.status,
                items=[
                    PickingItem(
                        product_id=item.product_id,
                        address_code=item.address_code,
                        quantity=item.quantity,
                        picked=item.picked,
                    )
                    for item in model.items
                ],
            )

        # Embalagens.
        for model in self.session.scalars(select(PackingOrderModel)):
            self.packings[model.order_id] = PackingOrder(
                id=model.id,
                order_id=model.order_id,
                volumes=model.volumes,
                status=model.status,
                shipped=model.shipped,
            )

        # Expedições.
        for model in self.session.scalars(select(ShipmentModel)):
            self.shipments[model.shipment_id] = Shipment(
                shipment_id=model.shipment_id,
                order_ids=[order.order_id for order in model.orders],
                destination=model.destination,
                shipped_at=model.shipped_at,
                status=model.status,
            )

    # ---------------------------------------------------------
    # Empresa e produtos
    # ---------------------------------------------------------

    def _belongs_to_company(self, product_id: str) -> bool:
        """Verifica se o produto pertence à empresa da requisição."""

        return (
            self.product_company_ids.get(str(product_id))
            == self.empresa_id
        )

    def has_sku(self, sku: str) -> bool:
        """Verifica SKU na tabela legada, que possui unicidade global."""

        return self.session.scalar(
            select(ProductModel.id)
            .where(ProductModel.sku == sku)
            .limit(1)
        ) is not None

    def has_product_id(self, product_id: str) -> bool:
        """Verifica se existe produto da empresa atual."""

        return (
            str(product_id) in self.products
            and self._belongs_to_company(product_id)
        )

    def save_product(self, product: Product) -> None:
        """Salva produto associado à empresa autenticada."""

        product_id = str(product.id)

        existing_company_id = self.product_company_ids.get(product_id)

        if (
            existing_company_id is not None
            and existing_company_id != self.empresa_id
        ):
            raise ValueError(
                "Não é permitido alterar produto de outra empresa."
            )

        self.products[product_id] = product
        self.product_company_ids[product_id] = self.empresa_id

    def get_product(self, product_id: str):
        """Retorna somente produtos pertencentes à empresa atual."""

        product_id = str(product_id)

        if not self._belongs_to_company(product_id):
            return None

        return self.products.get(product_id)

    def list_products(self):
        """Lista somente os produtos da empresa atual."""

        return [
            product
            for product in self.products.values()
            if self._belongs_to_company(product.id)
        ]

    # ---------------------------------------------------------
    # Endereços
    # ---------------------------------------------------------

    def save_address(self, address: Address) -> None:
        self.addresses[address.code] = address

    def get_address(self, code: str):
        return self.addresses.get(code)

    def has_address(self, code: str) -> bool:
        return code in self.addresses

    # ---------------------------------------------------------
    # Sincronização com PostgreSQL
    # ---------------------------------------------------------

    def flush(self) -> None:
        """Sincroniza as entidades de domínio com as tabelas SQL."""

        # Produtos: somente da empresa autenticada.
        for product in self.products.values():
            product_id = str(product.id)
            company_id = self.product_company_ids.get(product_id)

            if company_id != self.empresa_id:
                raise ValueError(
                    f"Produto {product_id} não pertence à empresa "
                    "autenticada nesta requisição."
                )

            # Mantém compatibilidade com a tabela legada.
            self.session.merge(
                ProductModel(
                    id=product_id,
                    sku=product.sku,
                    description=product.description,
                    unit=product.unit,
                )
            )

            # Persiste na estrutura WMS com a empresa autenticada.
            self.session.merge(
                WmsProductModel(
                    id=product_id,
                    sku=product.sku,
                    description=product.description,
                    unit=product.unit,
                    company_id=self.empresa_id,
                )
            )

        # Endereços.
        for address in self.addresses.values():
            self.session.merge(
                AddressModel(
                    code=address.code,
                    capacity=address.capacity,
                    aisle=address.aisle,
                    shelf=address.shelf,
                    level=address.level,
                    active=address.active,
                )
            )

        # Recebimentos.
        for receipt in self.receipts.values():
            self.session.merge(
                ReceiptModel(
                    id=receipt.id,
                    cargo_id=receipt.cargo_id,
                    invoice_number=receipt.invoice_number,
                    status=receipt.status,
                    items=[
                        ReceiptItemModel(
                            receipt_id=receipt.id,
                            product_id=item.product_id,
                            expected_quantity=item.expected_quantity,
                            counted_quantity=item.counted_quantity,
                        )
                        for item in receipt.items
                    ],
                )
            )

        # Saldos de estoque.
        for (product_id, address_code), quantity in (
            self.inventory._balance.items()
        ):
            self.session.merge(
                StockBalanceModel(
                    product_id=product_id,
                    address_code=address_code,
                    quantity=quantity,
                    reserved_quantity=self.inventory._reserved.get(
                        (product_id, address_code), 0
                    ),
                )
            )

        # Produtos aguardando armazenagem.
        for product_id, quantity in self.inventory._awaiting.items():
            self.session.merge(
                AwaitingStorageModel(
                    product_id=product_id,
                    quantity=quantity,
                )
            )

        # Movimentações.
        for movement in self.inventory.movements:
            self.session.merge(
                InventoryMovementModel(
                    id=movement.id,
                    product_id=movement.product_id,
                    type=movement.type,
                    quantity=movement.quantity,
                    address_code=movement.address_code,
                    timestamp=movement.timestamp,
                )
            )

        # Separações.
        for picking in self.pickings.values():
            self.session.merge(
                PickingOrderModel(
                    id=picking.id,
                    order_id=picking.order_id,
                    status=picking.status,
                    items=[
                        PickingItemModel(
                            picking_id=picking.id,
                            product_id=item.product_id,
                            address_code=item.address_code,
                            quantity=item.quantity,
                            picked=item.picked,
                        )
                        for item in picking.items
                    ],
                )
            )

        # Embalagens.
        for packing in self.packings.values():
            self.session.merge(
                PackingOrderModel(
                    id=packing.id,
                    order_id=packing.order_id,
                    volumes=packing.volumes,
                    status=packing.status,
                    shipped=packing.shipped,
                )
            )

        # Expedições.
        for shipment in self.shipments.values():
            self.session.merge(
                ShipmentModel(
                    shipment_id=shipment.shipment_id,
                    destination=shipment.destination,
                    shipped_at=shipment.shipped_at,
                    status=shipment.status,
                    orders=[
                        ShipmentOrderModel(
                            shipment_id=shipment.shipment_id,
                            order_id=order_id,
                        )
                        for order_id in shipment.order_ids
                    ],
                )
            )

        self.session.flush()
