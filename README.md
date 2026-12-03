# Average Price + StopOut (MT4 Indicator)

Indicador para **MetaTrader 4** (`.mq4`) que plota no gráfico:
- Linha de referência de preço/resultado líquido com rótulo informativo (`Avrg`, resultado acumulado, lotes líquidos, quantidade de ordens e preço estimado de *Stop Out* `SO=`).
- Linha vermelha tracejada indicando o nível estimado de *Stop Out* da corretora com base no *Capital Líquido* (*Equity*), margem utilizada e nível de *stop out* da conta.

## Como instalar e usar no MT4
1. Baixe ou copie o arquivo `AveragePrice_StopOut_FINAL.mq4`.
2. No MetaTrader 4, clique em **Arquivo > Abrir Pasta de Dados**.
3. Acesse `MQL4 > Indicators` e cole o arquivo `AveragePrice_StopOut_FINAL.mq4`.
4. Volte ao MT4, abra o **Navegador** (`Ctrl + N`), clique com o botão direito em **Indicadores** e selecione **Atualizar**.
5. Clique com o botão direito em `AveragePrice_StopOut_FINAL` e escolha **Modificar** para abrir no **MetaEditor**.
6. Pressione **F7** (ou clique em **Compilar**) e confira se não há erros.
7. Arraste o indicador para o gráfico desejado.

## Observações e aviso de risco
- Os cálculos usam dados em tempo real da conta e do ativo no MT4 (`MODE_TICKVALUE`, `MODE_TICKSIZE`, `AccountEquity()`, `AccountMargin()` e `AccountStopoutLevel()`).
- Pode haver variações conforme as regras de margem e especificações de contrato de cada corretora ou tipo de conta.
- **Aviso:** ferramenta visual de apoio ao gerenciamento de risco. Teste sempre em conta demo antes de utilizar em conta real.
