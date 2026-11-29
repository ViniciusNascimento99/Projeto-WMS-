
from sqlalchemy import Boolean, ForeignKey, Integer, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from src.infrastructure.database import Base


# ------------------------------------------------------------
# PRODUTOS
# ------------------------------------------------------------

class ProductModel(Base):
    __tablename__ = "products"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    sku: Mapped[str] = mapped_column(
        String(100), unique=True, nullable=False, index=True
    )
    description: Mapped[str] = mapped_column(String(255), nullable=False)
    unit: Mapped[str] = mapped_column(String(30), nullable=False)


# ------------------------------------------------------------
# ENDEREÇOS
# ------------------------------------------------------------

class AddressModel(Base):
    __tablename__ = "addresses"

    code: Mapped[str] = mapped_column(String(50), primary_key=True)
    capacity: Mapped[int] = mapped_column(Integer, nullable=False)
    aisle: Mapped[str | None] = mapped_column(String(50), nullable=True)
    shelf: Mapped[str | None] = mapped_column(String(50), nullable=True)
    level: Mapped[int | None] = mapped_column(Integer, nullable=True)
    active: Mapped[bool] = mapped_column(
        Boolean, default=True, nullable=False
    )


# ------------------------------------------------------------
# RECEBIMENTOS
# ------------------------------------------------------------

class ReceiptModel(Base):
    __tablename__ = "receipts"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    cargo_id: Mapped[str] = mapped_column(String(100), nullable=False)
    invoice_number: Mapped[str | None] = mapped_column(
        String(100), nullable=True
    )
    status: Mapped[str] = mapped_column(
        String(30), default="AGUARDANDO", nullable=False
    )

    items: Mapped[list["ReceiptItemModel"]] = relationship(
        back_populates="receipt",
        cascade="all, delete-orphan",
    )


class ReceiptItemModel(Base):
    __tablename__ = "receipt_items"

    receipt_id: Mapped[str] = mapped_column(
        ForeignKey("receipts.id"), primary_key=True
    )
    product_id: Mapped[str] = mapped_column(
        ForeignKey("products.id"), primary_key=True
    )
    expected_quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    counted_quantity: Mapped[int | None] = mapped_column(
        Integer, nullable=True
    )

    receipt: Mapped["ReceiptModel"] = relationship(
        back_populates="items"
    )


# ------------------------------------------------------------
# ESTOQUE
# ------------------------------------------------------------

class StockBalanceModel(Base):
    __tablename__ = "stock_balances"

    product_id: Mapped[str] = mapped_column(
        ForeignKey("products.id"), primary_key=True
    )
    address_code: Mapped[str] = mapped_column(
        ForeignKey("addresses.code"), primary_key=True
    )
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    reserved_quantity: Mapped[int] = mapped_column(
        Integer, default=0, nullable=False
    )


class AwaitingStorageModel(Base):
    __tablename__ = "awaiting_storage"

    product_id: Mapped[str] = mapped_column(
        ForeignKey("products.id"), primary_key=True
    )
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)


class InventoryMovementModel(Base):
    __tablename__ = "inventory_movements"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    product_id: Mapped[str] = mapped_column(
        ForeignKey("products.id"), nullable=False
    )
    type: Mapped[str] = mapped_column(String(20), nullable=False)
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    address_code: Mapped[str] = mapped_column(
        ForeignKey("addresses.code"), nullable=False
    )
    timestamp: Mapped[str] = mapped_column(String(40), nullable=False)


# ------------------------------------------------------------
# SEPARAÇÃO (PICKING)
# ------------------------------------------------------------

class PickingOrderModel(Base):
    __tablename__ = "picking_orders"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    order_id: Mapped[str] = mapped_column(
        String(100), nullable=False, index=True
    )
    status: Mapped[str] = mapped_column(
        String(30), default="CRIADA", nullable=False
    )

    items: Mapped[list["PickingItemModel"]] = relationship(
        back_populates="picking",
        cascade="all, delete-orphan",
    )


class PickingItemModel(Base):
    __tablename__ = "picking_items"

    picking_id: Mapped[str] = mapped_column(
        ForeignKey("picking_orders.id"), primary_key=True
    )
    product_id: Mapped[str] = mapped_column(
        ForeignKey("products.id"), primary_key=True
    )
    address_code: Mapped[str] = mapped_column(
        ForeignKey("addresses.code"), primary_key=True
    )
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    picked: Mapped[bool] = mapped_column(
        Boolean, default=False, nullable=False
    )

    picking: Mapped["PickingOrderModel"] = relationship(
        back_populates="items"
    )


# ------------------------------------------------------------
# EMBALAGEM (PACKING)
# ------------------------------------------------------------

class PackingOrderModel(Base):
    __tablename__ = "packing_orders"

    id: Mapped[str] = mapped_column(String(36), primary_key=True)
    order_id: Mapped[str] = mapped_column(
        String(100), unique=True, nullable=False
    )
    volumes: Mapped[int] = mapped_column(Integer, nullable=False)
    status: Mapped[str] = mapped_column(
        String(30), default="EMBALADA", nullable=False
    )
    shipped: Mapped[bool] = mapped_column(
        Boolean, default=False, nullable=False
    )


# ------------------------------------------------------------
# EXPEDIÇÃO (SHIPMENT)
# ------------------------------------------------------------

class ShipmentModel(Base):
    __tablename__ = "shipments"

    shipment_id: Mapped[str] = mapped_column(
        String(36), primary_key=True
    )
    destination: Mapped[str] = mapped_column(String(255), nullable=False)
    shipped_at: Mapped[str] = mapped_column(String(40), nullable=False)
    status: Mapped[str] = mapped_column(
        String(30), default="EXPEDIDA", nullable=False
    )

    orders: Mapped[list["ShipmentOrderModel"]] = relationship(
        back_populates="shipment",
        cascade="all, delete-orphan",
    )


class ShipmentOrderModel(Base):
    __tablename__ = "shipment_orders"

    shipment_id: Mapped[str] = mapped_column(
        ForeignKey("shipments.shipment_id"), primary_key=True
    )
    order_id: Mapped[str] = mapped_column(
        ForeignKey("packing_orders.order_id"), primary_key=True
    )

    shipment: Mapped["ShipmentModel"] = relationship(
        back_populates="orders"
    )
