package com.yavuznailyazici.testf;
import java.util.*;
class ClockTest {
 public static void main(String[] args){
  for(String zone:new String[]{"Europe/Istanbul","America/New_York","Europe/Berlin","Asia/Kathmandu"}){
   for(int i=0;i<365;i++)for(int h:new int[]{0,11,12,15,23}){
    Calendar now=Calendar.getInstance(TimeZone.getTimeZone(zone));
    now.clear();now.set(2026,0,1,h,59,59);now.add(Calendar.DATE,i);
    Calendar target=(Calendar)now.clone();target.setTimeInMillis(NoonClock.next(now));
    if(!target.after(now)||target.get(Calendar.HOUR_OF_DAY)!=12||target.get(Calendar.MINUTE)!=0||
       target.get(Calendar.SECOND)!=0||target.get(Calendar.MILLISECOND)!=0)throw new AssertionError();
    if(h>=12)now.add(Calendar.DATE,1);
    if(now.get(Calendar.DAY_OF_YEAR)!=target.get(Calendar.DAY_OF_YEAR))throw new AssertionError();
   }
  }
  System.out.println("7300 noon scheduling checks passed");
 }
}
