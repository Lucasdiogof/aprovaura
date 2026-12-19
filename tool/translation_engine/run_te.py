"""Ponto de entrada independente do diretorio atual: python run_te.py <comando>  (ex.: mcp, status, run ...)"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from te.cli import main  # noqa: E402

sys.exit(main())
