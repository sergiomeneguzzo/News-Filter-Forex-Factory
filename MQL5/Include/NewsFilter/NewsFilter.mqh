//+------------------------------------------------------------------+
//| NewsFilter.mqh — ForexFactory High-Impact News Filter for MT5   |
//| https://github.com/sergiomeneguzzo/NewsFilter-ForexFactory       |
//| License: MIT                                                     |
//+------------------------------------------------------------------+
#ifndef NEWSFILTER_MQH
#define NEWSFILTER_MQH

#include <JAson.mqh>

#define FF_API_URL "https://nfs.faireconomy.media/ff_calendar_thisweek.json"

struct SNewsEvent
{
   datetime time;
   string   currency;
   string   title;
};

class CNewsFilter
{
private:
   string     m_symbol;
   string     m_base;
   string     m_quote;
   int        m_bufferSecs;
   bool       m_autoGMT;
   int        m_cfgGMT;
   int        m_brokerGMT;

   SNewsEvent m_events[];
   int        m_count;
   string     m_loadedDate;
   string     m_status;

   datetime   m_lastCheckTime;
   bool       m_isBlocked;
   string     m_blockMsg;

   int    DetectBrokerGMT()                  const;
   int    ParseTZOffset(const string &raw)   const;
   string CacheFilename()                    const;
   bool   FetchJSON(string &out);
   void   ParseEvents(const string &json);
   bool   IsRelevant(const string &currency) const;

public:
            CNewsFilter();

   bool   Init(const string symbol,
               int  bufferSecs = 300,
               bool autoGMT   = true,
               int  gmtOffset = 2);

   void   Update();
   bool   IsBlocked(string &comment);
   bool   IsBlocked() { string tmp; return IsBlocked(tmp); }

   int    Count()      const { return m_count; }
   int    BrokerGMT()  const { return m_brokerGMT; }
   string Status()     const { return m_status; }
   string InfoLine()   const;

   bool   GetEvent(int index, SNewsEvent &evt) const;
};

//--- Constructor

CNewsFilter::CNewsFilter()
   : m_bufferSecs(300), m_autoGMT(true), m_cfgGMT(2), m_brokerGMT(2),
     m_count(0), m_isBlocked(false), m_lastCheckTime(0)
{
   ArrayResize(m_events, 0);
}

//--- Public

bool CNewsFilter::Init(const string symbol, int bufferSecs, bool autoGMT, int gmtOffset)
{
   m_symbol     = symbol;
   m_base       = StringSubstr(symbol, 0, 3);
   m_quote      = StringSubstr(symbol, 3, 3);
   m_bufferSecs = bufferSecs;
   m_autoGMT    = autoGMT;
   m_cfgGMT     = gmtOffset;
   m_brokerGMT  = DetectBrokerGMT();
   return true;
}

void CNewsFilter::Update()
{
   m_brokerGMT = DetectBrokerGMT();
   if(MQLInfoInteger(MQL_TESTER)) { m_status = "Backtest"; return; }

   string today = TimeToString(TimeCurrent(), TIME_DATE);
   if(m_loadedDate == today) return;

   string json;
   if(!FetchJSON(json)) return;
   ParseEvents(json);
   m_loadedDate = today;
}

bool CNewsFilter::IsBlocked(string &comment)
{
   comment = "";
   if(MQLInfoInteger(MQL_TESTER)) { comment = "Backtest"; return false; }

   string today = TimeToString(TimeCurrent(), TIME_DATE);
   if(m_loadedDate != today)
   {
      comment = "BLOCKED: news data unavailable";
      return true;
   }

   datetime now = TimeCurrent();
   if(now - m_lastCheckTime < 30)
   {
      comment = m_blockMsg;
      return m_isBlocked;
   }
   m_lastCheckTime = now;
   m_isBlocked     = false;
   m_blockMsg      = "";

   for(int i = 0; i < m_count; i++)
   {
      if(now > m_events[i].time - m_bufferSecs &&
         now < m_events[i].time + m_bufferSecs)
      {
         m_isBlocked = true;
         m_blockMsg  = m_events[i].currency + ": " + m_events[i].title;
         break;
      }
   }
   comment = m_blockMsg;
   return m_isBlocked;
}

bool CNewsFilter::GetEvent(int index, SNewsEvent &evt) const
{
   if(index < 0 || index >= m_count) return false;
   evt = m_events[index];
   return true;
}

string CNewsFilter::InfoLine() const
{
   if(m_isBlocked) return "BLOCKED: " + m_blockMsg;
   return "Clear (" + IntegerToString(m_count) + " events today) | " + m_status;
}

//--- Private

int CNewsFilter::DetectBrokerGMT() const
{
   if(!m_autoGMT) return m_cfgGMT;
   datetime gmt = TimeGMT();
   if(gmt <= 0) return m_cfgGMT;
   int off = (int)MathRound((double)(TimeCurrent() - gmt) / 3600.0);
   return (off >= -12 && off <= 14) ? off : m_cfgGMT;
}

int CNewsFilter::ParseTZOffset(const string &raw) const
{
   int signPos = -1;
   for(int k = 11; k < StringLen(raw); k++)
   {
      string ch = StringSubstr(raw, k, 1);
      if(ch == "+" || ch == "-") { signPos = k; break; }
   }
   if(signPos < 0) return 0;
   int sign = (StringSubstr(raw, signPos, 1) == "+") ? 1 : -1;
   int h    = (int)StringToInteger(StringSubstr(raw, signPos + 1, 2));
   int m    = (int)StringToInteger(StringSubstr(raw, signPos + 4, 2));
   return sign * (h * 3600 + m * 60);
}

string CNewsFilter::CacheFilename() const
{
   return "FF_News_" + TimeToString(TimeCurrent(), TIME_DATE) + ".txt";
}

bool CNewsFilter::FetchJSON(string &out)
{
   string fname = CacheFilename();

   int fh = FileOpen(fname, FILE_READ | FILE_TXT | FILE_ANSI);
   if(fh != INVALID_HANDLE)
   {
      out = "";
      while(!FileIsEnding(fh)) out += FileReadString(fh);
      FileClose(fh);
      m_status = "Cached";
      return (StringLen(out) > 10);
   }

   char post[], res[];
   string hdr;
   int code = WebRequest("GET", FF_API_URL, NULL, 5000, post, res, hdr);
   if(code != 200)
   {
      m_status = "HTTP " + IntegerToString(code) +
                 " — add " + FF_API_URL + " to Tools > Options > Expert Advisors";
      Print("[NewsFilter] ", m_status);
      return false;
   }

   out = CharArrayToString(res);
   int fw = FileOpen(fname, FILE_WRITE | FILE_TXT | FILE_ANSI);
   if(fw != INVALID_HANDLE) { FileWriteString(fw, out); FileClose(fw); }
   m_status = "Downloaded";
   return true;
}

void CNewsFilter::ParseEvents(const string &json)
{
   CJAVal data;
   if(!data.Deserialize(json)) { m_status += " | PARSE_ERR"; return; }

   string today = TimeToString(TimeCurrent(), TIME_DATE);
   m_count = 0;
   ArrayResize(m_events, 0);

   for(int i = 0; i < data.Size(); i++)
   {
      if(data[i]["impact"].ToStr() != "High") continue;
      string cur = data[i]["country"].ToStr();
      if(!IsRelevant(cur)) continue;

      string raw      = data[i]["date"].ToStr();
      int    tzOffset = ParseTZOffset(raw);
      StringReplace(raw, "T", " ");
      datetime t = StringToTime(StringSubstr(raw, 0, 19)) - tzOffset + (datetime)(m_brokerGMT * 3600);
      if(TimeToString(t, TIME_DATE) != today) continue;

      m_count++;
      ArrayResize(m_events, m_count);
      m_events[m_count - 1].time     = t;
      m_events[m_count - 1].currency = cur;
      m_events[m_count - 1].title    = data[i]["title"].ToStr();
   }
}

bool CNewsFilter::IsRelevant(const string &currency) const
{
   if(currency == m_base || currency == m_quote) return true;
   // Gold (XAU) reacts to USD, EUR and GBP events
   if(m_base == "XAU")
      return (currency == "USD" || currency == "EUR" || currency == "GBP");
   return false;
}

#endif // NEWSFILTER_MQH
