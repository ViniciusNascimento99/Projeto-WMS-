
"""Persistência PostgreSQL do SIG-Log WMS.

Carrega os dados do PostgreSQL para as entidades de domínio e sincroniza
as alterações ao final da requisição.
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
)


class PostgresStore:
    """Armazenamento PostgreSQL compatível com o WmsService."""

    def __init__(self, session: Session):
        self.session = session

        self.products = {}
        self.addresses = {}
        self.receipts = {}
        self.pickings = {}
        self.packings = {}
        self.shipments = {}
        self.inventory = Inventory()

        self._load()

    def _load(self) -> None:
        """Carrega os registros existentes para as entidades de domínio."""

        for model in self.session.scalars(select(ProductModel)):
            self.products[model.id] = Product(
                id=model.id,
                sku=model.sku,
                description=model.description,
                unit=model.unit,
            )

        for model in self.session.scalars(select(AddressModel)):
            self.addresses[model.code] = Address(
                code=model.code,
                capacity=model.capacity,
                aisle=model.aisle,
                shelf=model.shelf,
                level=model.level,
                active=model.active,
            )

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

        for model in self.session.scalars(select(StockBalanceModel)):
            key = (model.product_id, model.address_code)
            self.inventory._balance[key] = model.quantity
            self.inventory._reserved[key] = model.reserved_quantity

        for model in self.session.scalars(select(AwaitingStorageModel)):
            self.inventory._awaiting[model.product_id] = model.quantity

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

        for model in self.session.scalars(select(PackingOrderModel)):
            self.packings[model.order_id] = PackingOrder(
                id=model.id,
                order_id=model.order_id,
                volumes=model.volumes,
                status=model.status,
                shipped=model.shipped,
            )

        for model in self.session.scalars(select(ShipmentModel)):
            self.shipments[model.shipment_id] = Shipment(
                shipment_id=model.shipment_id,
                order_ids=[order.order_id for order in model.orders],
                destination=model.destination,
                shipped_at=model.shipped_at,
                status=model.status,
            )

    # ---------------------------------------------------------
    # Produtos e endereços
    # ---------------------------------------------------------

    def has_sku(self, sku: str) -> bool:
        """Verifica se já existe um produto com o SKU informado."""
        return any(
            product.sku == sku
            for product in self.products.values()
        )

    def has_product_id(self, product_id: str) -> bool:
        """Verifica se existe um produto com o ID informado."""
        return product_id in self.products

    def save_product(self, product: Product) -> None:
        self.products[product.id] = product

    def get_product(self, product_id: str):
        return self.products.get(product_id)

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

        for product in self.products.values():
            self.session.merge(
                ProductModel(
                    id=product.id,
                    sku=product.sku,
                    description=product.description,
                    unit=product.unit,
                )
            )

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

        for product_id, quantity in self.inventory._awaiting.items():
            self.session.merge(
                AwaitingStorageModel(
                    product_id=product_id,
                    quantity=quantity,
                )
            )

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
