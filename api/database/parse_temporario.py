#!/usr/bin/env python3
"""Lei do Trabalho Temporário (Lei nº 6.019/1974) -> seed SQL.

Uso: python3 parse_temporario.py [--depurar] > seed_temporario.sql   (lê temporario_raw.html)
A lógica está em parse_planalto.py; ver api/database/CONTEUDO.md.
"""
from parse_planalto import Lei, executar

executar(Lei(
    entrada="temporario_raw.html",
    lei_id=14,
    slug="lei-trabalho-temporario-1974",
    titulo="Lei do Trabalho Temporário (Lei nº 6.019, de 1974)",
    descricao="Dispõe sobre o trabalho temporário nas empresas urbanas, atualizada até a última alteração compilada pelo Planalto.",
    fonte_url="https://www.planalto.gov.br/ccivil_03/leis/l6019.htm",
    artigo_id_inicial=8226,        # próximo id livre depois da Lei do FGTS (49 artigos: 8177-8225)
    dispositivo_id_inicial=16848,  # idem (313 dispositivos: 16535-16847)
    categoria_id=3,
    categoria_slug="leis",
    categoria_nome="Leis",
))
