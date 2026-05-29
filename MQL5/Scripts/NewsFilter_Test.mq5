//+------------------------------------------------------------------+
//| NewsFilter_Test.mq5 — Script: download & print today's news     |
//| Run once on any chart to verify connectivity and GMT detection.  |
//+------------------------------------------------------------------+
#property copyright "Sergio Meneguzzo"
#property version   "1.00"
#property script_show_inputs true

#include <NewsFilter/NewsFilter.mqh>

input string TestSymbol    = "EURUSD";
input int    BufferSeconds = 300;
input bool   AutoGMT       = true;
input int    GMTOffset     = 2;

void OnStart()
{
   Print("========================================");
   Print(" NewsFilter — Connection Test");
   Print("========================================");
   Print("Symbol : ", TestSymbol);
   Print("Time   : ", TimeToString(TimeCurrent(), TIME_DATE | TIME_SECONDS));

   CNewsFilter nf;
   nf.Init(TestSymbol, BufferSeconds, AutoGMT, GMTOffset);
   nf.Update();

   Print("Status : ", nf.Status());
   Print("GMT    : +", nf.BrokerGMT());
   Print("Events : ", nf.Count(), " high-impact for ", TestSymbol, " today");
   Print("----------------------------------------");

   SNewsEvent evt;
   for(int i = 0; i < nf.Count(); i++)
   {
      nf.GetEvent(i, evt);
      Print("  [", i + 1, "]  ",
            TimeToString(evt.time, TIME_DATE | TIME_MINUTES),
            "  |  ", evt.currency,
            "  |  ", evt.title);
   }

   if(nf.Count() == 0)
      Print("  (no events found — check URL whitelist or try a different symbol)");

   Print("----------------------------------------");
   string msg;
   Print("Blocked now: ", (nf.IsBlocked(msg) ? "YES — " + msg : "NO"));
   Print("========================================");
}
