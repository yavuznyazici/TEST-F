package com.yavuznailyazici.testf

import android.Manifest
import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar
import java.util.Locale

class MainActivity : FlutterActivity() {
 override fun configureFlutterEngine(engine: FlutterEngine) {
  super.configureFlutterEngine(engine)
  MethodChannel(engine.dartExecutor.binaryMessenger,"test_f/reminders").setMethodCallHandler { call, reply ->
   val ctx=this
   when(call.method) {
    "status" -> {
     Noon.plan(ctx)
     reply.success(mapOf("enabled" to Noon.on(ctx),"allowed" to Noon.allowed(ctx),"exact" to Noon.exact(ctx)))
     return@setMethodCallHandler
    }
    "toggle" -> {
     Noon.prefs(ctx).edit().putBoolean("active",call.arguments==true).apply()
     if(Noon.on(ctx)) requestOnce()
     Noon.plan(ctx)
    }
    "request" -> requestOnce()
    "exact" -> if(Build.VERSION.SDK_INT>=31) {
     runCatching {startActivity(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,Uri.parse("package:$packageName")))}
       .onFailure { details() }
    }
    "notifications" -> details()
    else -> { reply.notImplemented();return@setMethodCallHandler }
   }
   reply.success(null)
  }
 }
 private fun details(){startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,Uri.parse("package:$packageName")))}
 private fun requestOnce(){
  val p=Noon.prefs(this)
  if(Build.VERSION.SDK_INT>=33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)!=PackageManager.PERMISSION_GRANTED && !p.getBoolean("asked",false)){
   p.edit().putBoolean("asked",true).apply()
   requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS),12)
  }
 }
 override fun onRequestPermissionsResult(requestCode:Int, permissions:Array<out String>, grantResults:IntArray){
  super.onRequestPermissionsResult(requestCode,permissions,grantResults)
  if(requestCode==12)Noon.plan(this)
 }
}
object Noon {
 private const val channel="daily_test_f"
 fun prefs(c:Context)=c.getSharedPreferences("test_f_alarm",Context.MODE_PRIVATE)
 fun on(c:Context)=prefs(c).getBoolean("active",true)
 private fun alarm(c:Context)=c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
 private fun nm(c:Context)=c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
 fun exact(c:Context)=Build.VERSION.SDK_INT<31 || alarm(c).canScheduleExactAlarms()
 fun allowed(c:Context):Boolean{
  if(Build.VERSION.SDK_INT>=33 && c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)!=PackageManager.PERMISSION_GRANTED)return false
  if(Build.VERSION.SDK_INT>=24 && !nm(c).areNotificationsEnabled())return false
  if(Build.VERSION.SDK_INT>=26 && nm(c).getNotificationChannel(channel)?.importance==NotificationManager.IMPORTANCE_NONE)return false
  return true
 }
 private val flags=PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
 fun plan(c:Context){
  val a=alarm(c)
  val pi=PendingIntent.getBroadcast(c,12,Intent(c,DailyReceiver::class.java),flags)
  if(!on(c)||!allowed(c)){a.cancel(pi);nm(c).cancel(12);return}
  val whenMs=NoonClock.next(Calendar.getInstance())
  if(Build.VERSION.SDK_INT>=23){
   if(exact(c))try{a.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,whenMs,pi);return}catch(_:SecurityException){}
   a.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,whenMs,pi)
  }else a.setExact(AlarmManager.RTC_WAKEUP,whenMs,pi)
 }
 @Suppress("DEPRECATION")
 fun show(c:Context){
  if(!on(c)||!allowed(c))return
  val day=String.format(Locale.ROOT,"%tF",Calendar.getInstance())
  if(prefs(c).getString("sent",null)==day)return
  val manager=nm(c)
  val launch=PendingIntent.getActivity(c,12,Intent(c,MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP),flags)
  val b=if(Build.VERSION.SDK_INT>=26){
   manager.createNotificationChannel(NotificationChannel(channel,"Günlük test",NotificationManager.IMPORTANCE_DEFAULT))
   Notification.Builder(c,channel)
  }else Notification.Builder(c)
  val msg="TEST F – Bugün İngilizce testini çözmeyi unutma!"
  try {
   manager.notify(12,b.setSmallIcon(R.drawable.ic_reminder).setContentTitle("TEST F")
    .setContentText(msg).setStyle(Notification.BigTextStyle().bigText(msg))
    .setAutoCancel(true).setContentIntent(launch).build())
   prefs(c).edit().putString("sent",day).apply()
  }catch(_:SecurityException){}
 }
}
class DailyReceiver:BroadcastReceiver(){
 override fun onReceive(c:Context,i:Intent){try{Noon.show(c)}finally{Noon.plan(c)}}
}
class ResetReceiver:BroadcastReceiver(){
 override fun onReceive(c:Context,i:Intent){Noon.plan(c)}
}
