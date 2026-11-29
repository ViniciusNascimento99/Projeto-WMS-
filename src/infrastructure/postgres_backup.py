
"""Persistência PostgreSQL do SIG-Log WMS."""

from sqlalchemy import select
from sqlalchemy.orm import Session

from src.domain.models import Product, Address
from src.infrastructure.models import ProductModel, AddressModel


class PostgresStore:
    """Acesso aos dados persistidos no PostgreSQL."""

    def __init__(self, session: Session):
        self.session = session

    def has_sku(self, sku: str) -> bool:
        statement = select(ProductModel.id).where(
            ProductModel.sku == sku
        )
        return self.session.scalar(statement) is not None

    def save_product(self, product: Product) -> None:
        model = ProductModel(
            id=product.id,
            sku=product.sku,
            description=product.description,
            unit=product.unit,
        )
        self.session.add(model)

    def get_product(self, product_id: str):
        model = self.session.get(ProductModel, product_id)

        if model is None:
            return None

        return Product(
            id=model.id,
            sku=model.sku,
            description=model.description,
            unit=model.unit,
        )

    def save_address(self, address: Address) -> None:
        model = AddressModel(
            code=address.code,
            capacity=address.capacity,
            aisle=address.aisle,
            shelf=address.shelf,
            level=address.level,
            active=address.active,
        )
        self.session.add(model)

    def get_address(self, code: str):
        model = self.session.get(AddressModel, code)

        if model is None:
            return None

        return Address(
            code=model.code,
            capacity=model.capacity,
            aisle=model.aisle,
            shelf=model.shelf,
            level=model.level,
            active=model.active,
        )

    def has_address(self, code: str) -> bool:
        statement = select(AddressModel.code).where(
            AddressModel.code == code
        )
        return self.session.scalar(statement) is not None
