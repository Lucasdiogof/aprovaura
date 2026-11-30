"""Convenção única de arredondamento das questões: meio para cima (ROUND_HALF_UP) sobre o decimal exato do float. round() do Python é meio-par (73,125 -> 73,12)."""
from decimal import Decimal, ROUND_HALF_UP


def ru(x, n=0):
    """ru(73.125, 2) == 73.13; ru(2.5) == 3.0; devolve float (int se n == 0 e x inteiro-like não é necessário)."""
    q = Decimal(repr(float(x))).quantize(Decimal(1).scaleb(-n), rounding=ROUND_HALF_UP)
    return float(q) if n else int(q)
