#property strict
#property version "1.00"
#include <Trade/Trade.mqh>

input string TradeSymbol = "";
input ENUM_TIMEFRAMES Timeframe = PERIOD_M5;
input double Lots = 0.01;
input int FastEMA = 9;
input int SlowEMA = 21;
input int RSIPeriod = 14;
input int ATRPeriod = 14;
input double ATRMultiplier = 2.0;
input double TrailStartProfit = 2.0; // account currency
input double TrailDistancePrice = 1.0; // XAU price units
input double DailyLossLimit = 20.0; // account currency
input ulong Magic = 27010101;

CTrade trade;
int fastHandle, slowHandle, rsiHandle, atrHandle;
string sym;
datetime barTime = 0;

bool val(int h,int shift,double &v) {
 double b[]; ArraySetAsSeries(b,true);
 if(CopyBuffer(h,0,shift,1,b)!=1) return false;
 v=b[0]; return true;
}
bool hasPosition() {
 for(int i=PositionsTotal()-1;i>=0;i--) {
  ulong t=PositionGetTicket(i);
  if(t>0 && PositionGetString(POSITION_SYMBOL)==sym &&
     (ulong)PositionGetInteger(POSITION_MAGIC)==Magic) return true;
 }
 return false;
}
double todayNet() {
 MqlDateTime d; TimeToStruct(TimeCurrent(),d);
 d.hour=0; d.min=0; d.sec=0;
 if(!HistorySelect(StructToTime(d),TimeCurrent())) return 0;
 double n=0;
 for(int i=0;i<HistoryDealsTotal();i++) {
  ulong t=HistoryDealGetTicket(i);
  if(t>0 && HistoryDealGetString(t,DEAL_SYMBOL)==sym &&
     (ulong)HistoryDealGetInteger(t,DEAL_MAGIC)==Magic)
   n+=HistoryDealGetDouble(t,DEAL_PROFIT)+HistoryDealGetDouble(t,DEAL_SWAP)+HistoryDealGetDouble(t,DEAL_COMMISSION);
 }
 for(int i=PositionsTotal()-1;i>=0;i--) {
  ulong t=PositionGetTicket(i);
  if(t>0 && PositionGetString(POSITION_SYMBOL)==sym &&
     (ulong)PositionGetInteger(POSITION_MAGIC)==Magic)
   n+=PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP);
 }
 return n;
}
void trail() {
 MqlTick q; if(!SymbolInfoTick(sym,q)) return;
 int digits=(int)SymbolInfoInteger(sym,SYMBOL_DIGITS);
 double point=SymbolInfoDouble(sym,SYMBOL_POINT);
 double minDist=(double)MathMax(SymbolInfoInteger(sym,SYMBOL_TRADE_STOPS_LEVEL),
                                SymbolInfoInteger(sym,SYMBOL_TRADE_FREEZE_LEVEL))*point;
 for(int i=PositionsTotal()-1;i>=0;i--) {
  ulong t=PositionGetTicket(i);
  if(t==0 || PositionGetString(POSITION_SYMBOL)!=sym ||
     (ulong)PositionGetInteger(POSITION_MAGIC)!=Magic) continue;
  if(PositionGetDouble(POSITION_PROFIT)<TrailStartProfit) continue;
  double old=PositionGetDouble(POSITION_SL), tp=PositionGetDouble(POSITION_TP), ns;
  ENUM_POSITION_TYPE ty=(ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
  if(ty==POSITION_TYPE_BUY) {
   ns=NormalizeDouble(MathMin(q.bid-TrailDistancePrice,q.bid-minDist),digits);
   if((old==0 || ns>old+point) && ns<q.bid) trade.PositionModify(t,ns,tp);
  } else {
   ns=NormalizeDouble(MathMax(q.ask+TrailDistancePrice,q.ask+minDist),digits);
   if((old==0 || ns<old-point) && ns>q.ask) trade.PositionModify(t,ns,tp);
  }
 }
}
void entry() {
 if(hasPosition() || todayNet()<=-DailyLossLimit) return;
 double f1,f2,s1,s2,r,a;
 if(!val(fastHandle,1,f1)||!val(fastHandle,2,f2)||
    !val(slowHandle,1,s1)||!val(slowHandle,2,s2)||
    !val(rsiHandle,1,r)||!val(atrHandle,1,a)||a<=0) return;
 bool buy=(f2<=s2 && f1>s1 && r>50);
 bool sell=(f2>=s2 && f1<s1 && r<50);
 if(!buy && !sell) return;
 MqlTick q; if(!SymbolInfoTick(sym,q)) return;
 double step=SymbolInfoDouble(sym,SYMBOL_VOLUME_STEP);
 double minLot=SymbolInfoDouble(sym,SYMBOL_VOLUME_MIN);
 double maxLot=SymbolInfoDouble(sym,SYMBOL_VOLUME_MAX);
 double lots=MathMax(minLot,MathMin(maxLot,Lots));
 lots=MathFloor(lots/step)*step;
 int digits=(int)SymbolInfoInteger(sym,SYMBOL_DIGITS);
 double dist=MathMax(a*ATRMultiplier,
   (double)SymbolInfoInteger(sym,SYMBOL_TRADE_STOPS_LEVEL)*SymbolInfoDouble(sym,SYMBOL_POINT)+2*SymbolInfoDouble(sym,SYMBOL_POINT));
 bool ok=false;
 if(buy) ok=trade.Buy(lots,sym,0,NormalizeDouble(q.ask-dist,digits),0,"EMA RSI BUY");
 if(sell) ok=trade.Sell(lots,sym,0,NormalizeDouble(q.bid+dist,digits),0,"EMA RSI SELL");
 if(!ok) Print("Order failed: ",trade.ResultRetcodeDescription());
}
int OnInit() {
 sym=(TradeSymbol==""?_Symbol:TradeSymbol);
 if(!SymbolSelect(sym,true)) return INIT_FAILED;
 trade.SetExpertMagicNumber(Magic);
 trade.SetTypeFillingBySymbol(sym);
 fastHandle=iMA(sym,Timeframe,FastEMA,0,MODE_EMA,PRICE_CLOSE);
 slowHandle=iMA(sym,Timeframe,SlowEMA,0,MODE_EMA,PRICE_CLOSE);
 rsiHandle=iRSI(sym,Timeframe,RSIPeriod,PRICE_CLOSE);
 atrHandle=iATR(sym,Timeframe,ATRPeriod);
 if(fastHandle==INVALID_HANDLE||slowHandle==INVALID_HANDLE||
    rsiHandle==INVALID_HANDLE||atrHandle==INVALID_HANDLE) return INIT_FAILED;
 barTime=iTime(sym,Timeframe,0);
 return INIT_SUCCEEDED;
}
void OnDeinit(const int reason) {
 IndicatorRelease(fastHandle); IndicatorRelease(slowHandle);
 IndicatorRelease(rsiHandle); IndicatorRelease(atrHandle);
}
void OnTick() {
 trail();
 datetime t=iTime(sym,Timeframe,0);
 if(t>0 && t!=barTime) { barTime=t; entry(); }
}
