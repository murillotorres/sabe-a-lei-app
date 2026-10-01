#!/usr/bin/env python3
"""Lei do FGTS (Lei nº 8.036/1990) -> seed SQL.

Uso: python3 parse_fgts.py [--depurar] > seed_fgts.sql   (lê fgts_raw.html)
A lógica está em parse_planalto.py; ver api/database/CONTEUDO.md.
"""
from parse_planalto import Lei, executar

executar(Lei(
    entrada="fgts_raw.html",
    lei_id=13,
    slug="lei-fgts-1990",
    titulo="Lei do FGTS (Lei nº 8.036, de 1990)",
    descricao="Dispõe sobre o Fundo de Garantia do Tempo de Serviço, atualizada até a última alteração compilada pelo Planalto.",
    fonte_url="https://www.planalto.gov.br/ccivil_03/leis/l8036consol.htm",
    artigo_id_inicial=8177,        # próximo id livre depois da CLT (1027 artigos: 7150-8176)
    dispositivo_id_inicial=16535,  # idem (2047 dispositivos: 14488-16534)
    categoria_id=3,
    categoria_slug="leis",
    categoria_nome="Leis",
))
