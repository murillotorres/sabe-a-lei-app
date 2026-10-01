#!/usr/bin/env python3
"""Lei do Estágio (Lei nº 11.788/2008) -> seed SQL.

Uso: python3 parse_estagio.py [--depurar] > seed_estagio.sql   (lê estagio_raw.html)
A lógica está em parse_planalto.py; ver api/database/CONTEUDO.md.
"""
from parse_planalto import Lei, executar

executar(Lei(
    entrada="estagio_raw.html",
    lei_id=15,
    slug="lei-estagio-2008",
    titulo="Lei do Estágio (Lei nº 11.788, de 2008)",
    descricao="Dispõe sobre o estágio de estudantes, atualizada até a última alteração compilada pelo Planalto.",
    fonte_url="https://www.planalto.gov.br/ccivil_03/_ato2007-2010/2008/lei/l11788.htm",
    artigo_id_inicial=8256,        # próximo id livre depois da Lei do Trabalho Temporário (30 artigos: 8226-8255)
    dispositivo_id_inicial=16916,  # idem (68 dispositivos: 16848-16915)
    categoria_id=3,
    categoria_slug="leis",
    categoria_nome="Leis",
))
