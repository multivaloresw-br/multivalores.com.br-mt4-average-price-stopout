
//+------------------------------------------------------------------+
//|                  Average Price + StopOut                         |
//|                  www.multivalores.com.br                                |
//+------------------------------------------------------------------+
#property copyright "Joca + ChatGPT"
#property indicator_chart_window
#property strict

extern color font_color = White;
extern int font_size = 12;

int PipAdjust, NrOfDigits;
double point;

int OnInit()
{
   ObjectDelete("Average_Price_Line_" + Symbol());
   ObjectDelete("Information_" + Symbol());
   ObjectDelete("StopOut_Line_" + Symbol());

   NrOfDigits = Digits;

   if (NrOfDigits == 5 || NrOfDigits == 3) PipAdjust = 10;
   else if (NrOfDigits == 4 || NrOfDigits == 2) PipAdjust = 1;
   else PipAdjust = 1;

   point = Point * PipAdjust;

   return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason)
{
   ObjectDelete("Average_Price_Line_" + Symbol());
   ObjectDelete("Information_" + Symbol());
   ObjectDelete("StopOut_Line_" + Symbol());
}

int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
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

   int total = OrdersTotal();

   for (int i = 0; i < total; i++)
   {
      if (OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
      {
         if (OrderType() == OP_BUY && OrderSymbol() == Symbol())
         {
            Total_Buy_Trades++;
            Total_Buy_Price += OrderOpenPrice() * OrderLots();
            Total_Buy_Size += OrderLots();
            Buy_Profit += OrderProfit() + OrderSwap() + OrderCommission();
         }
         if (OrderType() == OP_SELL && OrderSymbol() == Symbol())
         {
            Total_Sell_Trades++;
            Total_Sell_Size += OrderLots();
            Total_Sell_Price += OrderOpenPrice() * OrderLots();
            Sell_Profit += OrderProfit() + OrderSwap() + OrderCommission();
         }
      }
   }

   if (Total_Buy_Size > 0) Total_Buy_Price /= Total_Buy_Size;
   if (Total_Sell_Size > 0) Total_Sell_Price /= Total_Sell_Size;

   Net_Trades = Total_Buy_Trades + Total_Sell_Trades;
   Net_Lots = Total_Buy_Size - Total_Sell_Size;
   Net_Result = Buy_Profit + Sell_Profit;

   ObjectDelete("Average_Price_Line_" + Symbol());
   ObjectDelete("Information_" + Symbol());
   ObjectDelete("StopOut_Line_" + Symbol());

   double tickValue = MarketInfo(Symbol(), MODE_TICKVALUE);
   double tickSize  = MarketInfo(Symbol(), MODE_TICKSIZE);
   int    digits    = (int)MarketInfo(Symbol(), MODE_DIGITS);

   if (Net_Trades > 0 && tickValue > 0 && tickSize > 0)
   {
      if (Net_Lots != 0)
      {
         distance = (Net_Result / (MathAbs(Net_Lots) * tickValue)) * tickSize;
         if (Net_Lots > 0) Average_Price = Bid - distance;
         if (Net_Lots < 0) Average_Price = Ask + distance;
      }
      else
      {
         distance = (Net_Result / tickValue) * tickSize;
         Average_Price = Bid - distance;
      }

      ObjectCreate("Average_Price_Line_" + Symbol(), OBJ_HLINE, 0, 0, Average_Price);
      ObjectSet("Average_Price_Line_" + Symbol(), OBJPROP_WIDTH, 1);

      color cl = Yellow;
      if (Net_Lots < 0) cl = Magenta;
      if (Net_Lots == 0) cl = DarkKhaki;

      ObjectSet("Average_Price_Line_" + Symbol(), OBJPROP_COLOR, cl);

      double stopOutLevel = AccountStopoutLevel();
      double equity       = AccountEquity();
      double margin       = AccountMargin();
      double precoStopOut = 0;

      if (MathAbs(Net_Lots) > 0 && margin > 0 && stopOutLevel > 0)
      {
         double minEquity      = margin * (stopOutLevel / 100.0);
         double perdaPermitida = equity - minEquity;
         double direction      = (Net_Lots > 0) ? -1.0 : 1.0;
         double basePrice      = (Net_Lots > 0) ? Bid : Ask;

         double deltaPrice     = (perdaPermitida / MathAbs(Net_Lots)) * (tickSize / tickValue);
         precoStopOut          = NormalizeDouble(basePrice + direction * deltaPrice, digits);

         if (precoStopOut > 0)
         {
            ObjectCreate("StopOut_Line_" + Symbol(), OBJ_HLINE, 0, 0, precoStopOut);
            ObjectSetInteger(0, "StopOut_Line_" + Symbol(), OBJPROP_COLOR, clrRed);
            ObjectSetInteger(0, "StopOut_Line_" + Symbol(), OBJPROP_WIDTH, 2);
            ObjectSetInteger(0, "StopOut_Line_" + Symbol(), OBJPROP_STYLE, STYLE_DASH);
         }
      }

      int x, y;
      ChartTimePriceToXY(0, 0, Time[0], Average_Price, x, y);

      string soText = (precoStopOut > 0) ? (" | SO= " + DoubleToStr(precoStopOut, NrOfDigits)) : "";

      string infoText = "Avrg= " + DoubleToStr(Average_Price, NrOfDigits) +
                        " (" + DoubleToStr(Net_Result, 2) + ")" +
                        " | L= " + DoubleToStr(Net_Lots, 2) +
                        " | Ord= " + IntegerToString(Net_Trades) +
                        soText;

      ObjectCreate("Information_" + Symbol(), OBJ_LABEL, 0, 0, 0);
      ObjectSet("Information_" + Symbol(), OBJPROP_XDISTANCE, 180);
      ObjectSet("Information_" + Symbol(), OBJPROP_YDISTANCE, y);
      ObjectSetText("Information_" + Symbol(), infoText, font_size, "Arial", font_color);
   }

   return(rates_total);
}

//+------------------------------------------------------------------+
