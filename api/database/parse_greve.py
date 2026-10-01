#!/usr/bin/env python3
"""Lei de Greve (Lei nº 7.783/1989) -> seed SQL.

Uso: python3 parse_greve.py [--depurar] > seed_greve.sql   (lê greve_raw.html)
A lógica está em parse_planalto.py; ver api/database/CONTEUDO.md.
"""
from parse_planalto import Lei, executar

executar(Lei(
    entrada="greve_raw.html",
    lei_id=16,
    slug="lei-greve-1989",
    titulo="Lei de Greve (Lei nº 7.783, de 1989)",
    descricao="Dispõe sobre o exercício do direito de greve e define as atividades essenciais, atualizada até a última alteração compilada pelo Planalto.",
    fonte_url="https://www.planalto.gov.br/ccivil_03/leis/l7783.htm",
    artigo_id_inicial=8278,        # próximo id livre depois da Lei do Estágio (22 artigos: 8256-8277)
    dispositivo_id_inicial=16973,  # idem (57 dispositivos: 16916-16972)
    categoria_id=3,
    categoria_slug="leis",
    categoria_nome="Leis",
))
