//+------------------------------------------------------------------+
//| NewsFilter_Demo.mq5 — Minimal EA showing CNewsFilter usage      |
//| Attach to any chart to verify the news filter is working.        |
//+------------------------------------------------------------------+
#property copyright "Sergio Meneguzzo"
#property version   "1.00"
#property strict

#include <NewsFilter/NewsFilter.mqh>

input group "NEWS FILTER"
input bool UseNews       = true;
input int  BufferSeconds = 300;
input bool AutoGMT       = true;
input int  GMTOffset     = 2;

CNewsFilter g_news;

int OnInit()
{
   if(UseNews)
      g_news.Init(_Symbol, BufferSeconds, AutoGMT, GMTOffset);

   Print("[NewsFilter Demo] Loaded | ", _Symbol,
         " | Buffer=", BufferSeconds, "s",
         " | AutoGMT=", (AutoGMT ? "YES" : "NO"));
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   Comment("");
}

void OnTick()
{
   if(!UseNews)
   {
      Comment("=== NEWS FILTER DEMO ===\nFilter: OFF");
      return;
   }

   g_news.Update();

   string blockMsg;
   bool   blocked = g_news.IsBlocked(blockMsg);

   Comment(
      "=== NEWS FILTER DEMO ===\n"
      "Symbol:  " + _Symbol + "  |  GMT+" + IntegerToString(g_news.BrokerGMT()) + "\n"
      "Time:    " + TimeToString(TimeCurrent(), TIME_DATE | TIME_SECONDS) + "\n"
      "Filter:  " + (blocked ? "BLOCKED — " + blockMsg : g_news.InfoLine()) + "\n"
      "Events:  " + IntegerToString(g_news.Count()) + " high-impact today\n"
      "\n"
      "--- Your strategy runs below this guard ---"
   );

   if(blocked) return;

   // -------------------------------------------------------
   // Insert your trading logic here.
   // The news filter has already cleared the way.
   // -------------------------------------------------------
}
