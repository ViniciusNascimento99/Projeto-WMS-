
import ast
from pathlib import Path

backup = Path("services_original.txt")
destino = Path("src/application/services.py")

codigo = backup.read_text(encoding="utf-8")
arvore = ast.parse(codigo)

metodos = {
    "create_product": '''    def create_product(self, sku: str, description: str, unit: str) -> dict:
        if self.store.has_sku(sku):
            raise DomainError("SKU_ALREADY_EXISTS", f"Product SKU {sku} already exists")

        product = Product(
            id=str(uuid4()),
            sku=sku,
            description=description,
            unit=unit
        )

        self.store.save_product(product)
        return asdict(product)
''',
    "get_product": '''    def get_product(self, product_id: str) -> dict:
        product = self.store.get_product(product_id)

        if product is None:
            raise not_found("PRODUCT_NOT_FOUND", "Product not found")

        return asdict(product)
''',
    "create_address": '''    def create_address(self, code, capacity, aisle, shelf, level) -> dict:
        if self.store.get_address(code) is not None:
            raise DomainError("ADDRESS_ALREADY_EXISTS", f"Address {code} already exists")

        address = Address(code, capacity, aisle, shelf, level)

        self.store.save_address(address)
        return asdict(address)
'''
}

classe = next(
    (n for n in arvore.body
     if isinstance(n, ast.ClassDef) and n.name == "WmsService"),
    None
)

if classe is None:
    raise RuntimeError("Classe WmsService não encontrada.")

linhas = codigo.splitlines(keepends=True)
substituicoes = []

for nome, novo_codigo in metodos.items():
    metodo = next(
        (n for n in classe.body
         if isinstance(n, ast.FunctionDef) and n.name == nome),
        None
    )

    if metodo is None:
        raise RuntimeError(f"Método {nome} não encontrado.")

    substituicoes.append((
        metodo.lineno - 1,
        metodo.end_lineno,
        novo_codigo.splitlines(keepends=True)
    ))

for inicio, fim, novo_conteudo in sorted(
    substituicoes, key=lambda item: item[0], reverse=True
):
    linhas[inicio:fim] = novo_conteudo

resultado = "".join(linhas)
ast.parse(resultado)
destino.write_text(resultado, encoding="utf-8")

print("services.py atualizado com sucesso!")
