#!/usr/bin/env python3
"""Consolidação das Leis do Trabalho (Decreto-Lei nº 5.452/1943) -> seed SQL.

Uso: python3 parse_clt.py [--depurar] > seed_clt.sql   (lê clt_raw.html)
A lógica está em parse_planalto.py; ver api/database/CONTEUDO.md.
"""
from parse_planalto import Lei, executar

executar(Lei(
    entrada="clt_raw.html",
    lei_id=12,
    slug="consolidacao-leis-trabalho-1943",
    titulo="Consolidação das Leis do Trabalho (Decreto-Lei nº 5.452, de 1943)",
    descricao="Aprova a Consolidação das Leis do Trabalho, atualizada até a última alteração compilada pelo Planalto.",
    fonte_url="https://www.planalto.gov.br/ccivil_03/decreto-lei/del5452.htm",
    artigo_id_inicial=7150,        # próximo id livre depois do CPM (411 artigos: 6739-7149)
    dispositivo_id_inicial=14488,  # idem (638 dispositivos: 13848-14485; 14486-14487 ficaram livres)
    # O texto da CLT vem depois do decreto-lei de aprovação (2 artigos e assinaturas).
    inicio="CONSOLIDAÇÃO DAS LEIS DO TRABALHO",
    # Depois do Art. 922 vem o quadro de categorias do art. 577 (anexo, não é artigo).
    fim=r"^ANEXO$",
))
