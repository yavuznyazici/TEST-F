package com.yavuznailyazici.testf;
import java.util.Calendar;
public final class NoonClock {
 public static long next(Calendar now) {
  Calendar target=(Calendar)now.clone();
  target.set(Calendar.HOUR_OF_DAY,12);
  target.set(Calendar.MINUTE,0);
  target.set(Calendar.SECOND,0);
  target.set(Calendar.MILLISECOND,0);
  if(!target.after(now)) target.add(Calendar.DAY_OF_MONTH,1);
  return target.getTimeInMillis();
 }
}
