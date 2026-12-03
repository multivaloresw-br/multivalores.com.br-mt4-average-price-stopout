
//+------------------------------------------------------------------+
//|                  Average Price + StopOut                         |
//|                  www.multivalores.com.br                                |
//+------------------------------------------------------------------+
#property copyright "Joca + ChatGPT"
#property indicator_chart_window
#property strict

extern color font_color = White;
extern int font_size = 12;

int NrOfDigits;

double point;

// Nomes dos objetos
string AverageLineName;
string InformationName;
string StopOutLineName;

//+------------------------------------------------------------------+
//| Inicializacao                                                    |
//+------------------------------------------------------------------+
int OnInit()
{
   NrOfDigits = Digits;
   point = Point;

   AverageLineName = "Average_Price_Line_" + Symbol();
   InformationName = "Information_" + Symbol();
   StopOutLineName = "StopOut_Line_" + Symbol();

   ObjectDelete(0, AverageLineName);
   ObjectDelete(0, InformationName);
   ObjectDelete(0, StopOutLineName);

   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Finalizacao                                                      |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   ObjectDelete(0, AverageLineName);
   ObjectDelete(0, InformationName);
   ObjectDelete(0, StopOutLineName);
}

//+------------------------------------------------------------------+
//| Calculo                                                          |
//+------------------------------------------------------------------+
int OnCalculate(
   const int rates_total,
   const int prev_calculated,
   const datetime &time[],
   const double &open[],
   const double &high[],
   const double &low[],
   const double &close[],
   const long &tick_volume[],
   const long &volume[],
   const int &spread[]
)
{
   // ---------------------------------------------------------------
   // Variaveis das operacoes
   // ---------------------------------------------------------------

   int Total_Buy_Trades = 0;
   double Total_Buy_Size = 0;
   double Total_Buy_Price = 0;
   double Buy_Profit = 0;

   int Total_Sell_Trades = 0;
   double Total_Sell_Size = 0;
   double Total_Sell_Price = 0;
   double Sell_Profit = 0;

   int Net_Trades = 0;
   double Net_Lots = 0;
   double Net_Result = 0;

   double Average_Price = 0;
   double distance = 0;

   double epsilon = 0.0000001;

   // ---------------------------------------------------------------
   // Leitura das ordens abertas no ativo atual
   // ---------------------------------------------------------------

   int total = OrdersTotal();

   for(int i = 0; i < total; i++)
   {
      if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
      {
         if(OrderSymbol() == Symbol())
         {
            if(OrderType() == OP_BUY)
            {
               Total_Buy_Trades++;

               Total_Buy_Price +=
                  OrderOpenPrice() * OrderLots();

               Total_Buy_Size += OrderLots();

               Buy_Profit +=
                  OrderProfit() +
                  OrderSwap() +
                  OrderCommission();
            }

            else if(OrderType() == OP_SELL)
            {
               Total_Sell_Trades++;

               Total_Sell_Price +=
                  OrderOpenPrice() * OrderLots();

               Total_Sell_Size += OrderLots();

               Sell_Profit +=
                  OrderProfit() +
                  OrderSwap() +
                  OrderCommission();
            }
         }
      }
   }

   // ---------------------------------------------------------------
   // Precos medios individuais
   // ---------------------------------------------------------------

   if(Total_Buy_Size > 0)
      Total_Buy_Price /= Total_Buy_Size;

   if(Total_Sell_Size > 0)
      Total_Sell_Price /= Total_Sell_Size;

   // ---------------------------------------------------------------
   // Exposicao liquida
   // ---------------------------------------------------------------

   Net_Trades = Total_Buy_Trades + Total_Sell_Trades;

   Net_Lots = Total_Buy_Size - Total_Sell_Size;

   Net_Result = Buy_Profit + Sell_Profit;

   // ---------------------------------------------------------------
   // Limpeza dos objetos anteriores
   // ---------------------------------------------------------------

   ObjectDelete(0, AverageLineName);
   ObjectDelete(0, InformationName);
   ObjectDelete(0, StopOutLineName);

   // ---------------------------------------------------------------
   // Informacoes do ativo
   // ---------------------------------------------------------------

   double tickValue =
      MarketInfo(Symbol(), MODE_TICKVALUE);

   double tickSize =
      MarketInfo(Symbol(), MODE_TICKSIZE);

   int digits =
      (int)MarketInfo(Symbol(), MODE_DIGITS);

   // MODE_TICKSIZE e informado em pontos.
   // Multiplicamos por Point para obter o tamanho em preco.

   double tickPrice = tickSize * Point;

   // ---------------------------------------------------------------
   // Calculo do preco medio de equilibrio
   // ---------------------------------------------------------------

   bool averageValid = false;

   if(Net_Trades > 0 &&
      MathAbs(Net_Lots) > epsilon &&
      tickValue > 0 &&
      tickPrice > 0)
   {
      distance =
         (Net_Result /
         (MathAbs(Net_Lots) * tickValue)) *
         tickPrice;

      if(Net_Lots > 0)
      {
         // Exposicao liquida comprada
         Average_Price = Bid - distance;
      }
      else
      {
         // Exposicao liquida vendida
         Average_Price = Ask + distance;
      }

      Average_Price =
         NormalizeDouble(Average_Price, digits);

      averageValid = (Average_Price > 0);

      if(averageValid)
      {
         ObjectCreate(
            0,
            AverageLineName,
            OBJ_HLINE,
            0,
            0,
            Average_Price
         );

         color cl = Yellow;

         if(Net_Lots < 0)
            cl = Magenta;

         ObjectSetInteger(
            0,
            AverageLineName,
            OBJPROP_COLOR,
            cl
         );

         ObjectSetInteger(
            0,
            AverageLineName,
            OBJPROP_WIDTH,
            1
         );
      }
   }

   // ---------------------------------------------------------------
   // Calculo do Stop Out
   // ---------------------------------------------------------------

   double precoStopOut = 0;

   double stopOutLevel = AccountStopoutLevel();

   double equity = AccountEquity();

   double margin = AccountMargin();

   int stopOutMode = AccountStopoutMode();

   bool stopOutValid = false;

   bool stopOutReached = false;

   if(Net_Trades > 0 &&
      MathAbs(Net_Lots) > epsilon &&
      tickValue > 0 &&
      tickPrice > 0 &&
      stopOutLevel > 0)
   {
      double minEquity = 0;

      bool modeValid = true;

      // ------------------------------------------------------------
      // Modo 0: Stop Out por percentual
      // Modo 1: Stop Out por valor monetario
      // ------------------------------------------------------------

      if(stopOutMode == 0)
      {
         if(margin > 0)
         {
            minEquity =
               margin * (stopOutLevel / 100.0);
         }
         else
         {
            modeValid = false;
         }
      }
      else if(stopOutMode == 1)
      {
         minEquity = stopOutLevel;
      }
      else
      {
         modeValid = false;
      }

      if(modeValid)
      {
         // Quanto a conta ainda pode perder

         double perdaPermitida =
            equity - minEquity;

         if(perdaPermitida > 0)
         {
            // -----------------------------------------------------
            // Exposicao comprada: Stop Out com queda do preco
            // Exposicao vendida: Stop Out com alta do preco
            // -----------------------------------------------------

            double deltaPrice =
               (perdaPermitida / MathAbs(Net_Lots)) *
               (tickPrice / tickValue);

            double basePrice =
               (Net_Lots > 0) ? Bid : Ask;

            double direction =
               (Net_Lots > 0) ? -1.0 : 1.0;

            precoStopOut =
               basePrice + (direction * deltaPrice);

            precoStopOut =
               NormalizeDouble(precoStopOut, digits);

            if(precoStopOut > 0)
            {
               stopOutValid = true;

               ObjectCreate(
                  0,
                  StopOutLineName,
                  OBJ_HLINE,
                  0,
                  0,
                  precoStopOut
               );

               ObjectSetInteger(
                  0,
                  StopOutLineName,
                  OBJPROP_COLOR,
                  clrRed
               );

               ObjectSetInteger(
                  0,
                  StopOutLineName,
                  OBJPROP_WIDTH,
                  2
               );

               ObjectSetInteger(
                  0,
                  StopOutLineName,
                  OBJPROP_STYLE,
                  STYLE_DASH
               );
            }
         }
         else
         {
            // A conta ja atingiu ou ultrapassou
            // o limite de equity calculado.

            stopOutReached = true;
         }
      }
   }

   // ---------------------------------------------------------------
   // Posicionamento das informacoes no grafico
   // ---------------------------------------------------------------

   int x = 0;
   int y = 20;

   if(averageValid)
   {
      if(!ChartTimePriceToXY(
         0,
         0,
         time[0],
         Average_Price,
         x,
         y
      ))
      {
         y = 20;
      }
   }

   if(y < 10)
      y = 10;

   // ---------------------------------------------------------------
   // Texto do Stop Out
   // ---------------------------------------------------------------

   string soText = "";

   if(stopOutValid)
   {
      soText =
         " | SO= " +
         DoubleToStr(precoStopOut, digits);
   }
   else if(stopOutReached)
   {
      soText = " | SO= ATINGIDO";
   }
   else
   {
      soText = " | SO= N/D";
   }

   // ---------------------------------------------------------------
   // Texto informativo
   // ---------------------------------------------------------------

   string averageText = "N/D";

   if(averageValid)
   {
      averageText =
         DoubleToStr(Average_Price, digits);
   }

   string infoText =
      "Avrg= " + averageText +
      " (" + DoubleToStr(Net_Result, 2) + ")" +
      " | L= " + DoubleToStr(Net_Lots, 2) +
      " | Ord= " + IntegerToString(Net_Trades) +
      soText;

   // ---------------------------------------------------------------
   // Criacao do label
   // ---------------------------------------------------------------

   ObjectCreate(
      0,
      InformationName,
      OBJ_LABEL,
      0,
      0,
      0
   );

   ObjectSetInteger(
      0,
      InformationName,
      OBJPROP_CORNER,
      CORNER_LEFT_UPPER
   );

   ObjectSetInteger(
      0,
      InformationName,
      OBJPROP_XDISTANCE,
      180
   );

   ObjectSetInteger(
      0,
      InformationName,
      OBJPROP_YDISTANCE,
      y
   );

   ObjectSetText(
      InformationName,
      infoText,
      font_size,
      "Arial",
      font_color
   );

   // ---------------------------------------------------------------
   // Finalizacao
   // ---------------------------------------------------------------

   return(rates_total);
}

//+------------------------------------------------------------------+
