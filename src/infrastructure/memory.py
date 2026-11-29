
"""Persistência em memória para testes."""

from src.domain.models import Inventory


class InMemoryStore:
    def __init__(self):
        self.reset()

    def reset(self) -> None:
        self.products = {}
        self.addresses = {}
        self.receipts = {}
        self.pickings = {}
        self.packings = {}
        self.shipments = {}
        self.inventory = Inventory()

    def has_sku(self, sku: str) -> bool:
        """Verifica se já existe um produto com o SKU informado."""
        return any(p.sku == sku for p in self.products.values())

    def has_product_id(self, product_id: str) -> bool:
        """Verifica se existe um produto com o ID informado."""
        return product_id in self.products

    def save_product(self, product) -> None:
        self.products[product.id] = product

    def get_product(self, product_id: str):
        return self.products.get(product_id)

    def save_address(self, address) -> None:
        self.addresses[address.code] = address

    def get_address(self, code: str):
        return self.addresses.get(code)
