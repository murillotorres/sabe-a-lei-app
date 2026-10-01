#!/usr/bin/env python3
"""Lei do Trabalho Doméstico (Lei Complementar nº 150/2015) -> seed SQL.

Uso: python3 parse_domestico.py [--depurar] > seed_domestico.sql   (lê domestico_raw.html)
A lógica está em parse_planalto.py; ver api/database/CONTEUDO.md.
"""
from parse_planalto import Lei, executar

executar(Lei(
    entrada="domestico_raw.html",
    lei_id=17,
    slug="lei-trabalho-domestico-2015",
    titulo="Lei do Trabalho Doméstico (Lei Complementar nº 150, de 2015)",
    descricao="Dispõe sobre o contrato de trabalho doméstico, atualizada até a última alteração compilada pelo Planalto.",
    fonte_url="https://www.planalto.gov.br/ccivil_03/leis/lcp/lcp150.htm",
    artigo_id_inicial=8297,        # próximo id livre depois da Lei de Greve (19 artigos: 8278-8296)
    dispositivo_id_inicial=17005,  # idem (32 dispositivos: 16973-17004)
    categoria_id=3,
    categoria_slug="leis",
    categoria_nome="Leis",
    inicio="A PRESIDENTA DA REP",
))
