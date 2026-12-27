import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'practice.dart';

const ink=Color(0xff201b43), violet=Color(0xff5038ba), sea=Color(0xff00766b);
const gap=SizedBox(height:14);
const bold=TextStyle(fontWeight:FontWeight.w800,fontSize:18);
const bridge=MethodChannel('test_f/reminders');
late final Practice store;
String pct(int a,int b)=>b==0?'—':'%${(100*a/b).toStringAsFixed(1).replaceAll('.',',')}';
String group(int n)=>n==6?'5+ yanlış':'$n. denemede yanlış';

Future<void> main() async {
 WidgetsFlutterBinding.ensureInitialized();
 runApp(MaterialApp(debugShowCheckedModeBanner:false,title:'TEST F',
   theme:ThemeData(useMaterial3:true,scaffoldBackgroundColor:const Color(0xfff2f1fb),
     colorScheme:ColorScheme.fromSeed(seedColor:violet).copyWith(primary:violet),
     appBarTheme:const AppBarTheme(backgroundColor:Color(0xfff2f1fb),foregroundColor:ink)),
   home:const Study()));
}

Widget panel(Widget child,{Color color=Colors.white})=>Container(
 padding:const EdgeInsets.all(17),decoration:BoxDecoration(color:color,borderRadius:BorderRadius.circular(20)),child:child);
Widget meter(String label,int n,int d,Color color,{String? detail})=>panel(Column(
 crossAxisAlignment:CrossAxisAlignment.start,children:[
 Row(children:[Expanded(child:Text(label,style:bold)),Text(pct(n,d),style:bold.copyWith(color:color))]),
 gap,ClipRRect(borderRadius:BorderRadius.circular(12),child:LinearProgressIndicator(
 value:d==0?0:n/d,minHeight:23,color:color,backgroundColor:color.withAlpha(29))),
 const SizedBox(height:7),Text(detail??'$n / $d soru')]));
Widget action(String label,IconData icon,VoidCallback? tap,{Color color=ink})=>Padding(
 padding:const EdgeInsets.only(bottom:9),child:FilledButton.icon(
 style:FilledButton.styleFrom(backgroundColor:color,minimumSize:const Size.fromHeight(57),
 shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(17))),
 onPressed:tap,icon:Icon(icon),label:Text(label,style:bold)));
class Study extends StatefulWidget{
 const Study({super.key});
 @override State<Study> createState()=>_StudyState();
}
class _StudyState extends State<Study> with WidgetsBindingObserver{
 Snapshot? s;
 bool busy=true,enabled=false,exact=false,allowed=false;
 String? error;
 String page='TEST F';
 @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);init();}
 @override void dispose(){WidgetsBinding.instance.removeObserver(this);super.dispose();}
 @override void didChangeAppLifecycleState(AppLifecycleState state){
  if(state==AppLifecycleState.resumed && s!=null){permissions();refresh();}
 }
 Future<void> init()async{
  try{
   store=await Practice.open();await refresh();await permissions();
   if(enabled)await bridge.invokeMethod('request');
  }catch(e){if(mounted)setState(()=>error=e.toString());}
 }
 Future<void> permissions()async{
  final m=await bridge.invokeMapMethod<String,bool>('status');
  if(mounted)setState((){enabled=m?['enabled']??false;exact=m?['exact']??false;allowed=m?['allowed']??false;});
 }
 Future<void> refresh()async{
  final snapshot=await store.snapshot();
  if(mounted)setState((){s=snapshot;busy=false;});
 }
 void go(String p)=>setState(()=>page=p);
 Future<void> quiz(int b)async{
  if(busy)return;
  setState(()=>busy=true);
  try{
   final r=await store.next(b,begin:true);
   if(!mounted)return;
   if(r!=null){
    await Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>Session(r)));
   }else{ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Bu bölüm tamamlandı.')));}
  }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Oturum açılamadı. $e')));}
  finally{await refresh();}
 }
 @override Widget build(BuildContext context){
  if(error!=null)return Scaffold(body:SafeArea(child:Center(child:Text('Kayıtlar açılamadı. Veriler korunuyor.\n$error'))));
  if(s==null)return const Scaffold(body:Center(child:CircularProgressIndicator()));
  final home=page=='TEST F',t=s!.totals;
  final contents=switch(page){
   'Yanlışlar'=>groups(),
   'Tekrarlanan yanlışlar'=>repeated(),
   'İstatistikler'=>stats(),
   'Ayarlar'=>settings(),
   _=><Widget>[
    Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(
      borderRadius:BorderRadius.circular(26),gradient:const LinearGradient(colors:[ink,violet])),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Genel ilerleme',style:TextStyle(color:Colors.white70,fontSize:16)),
        gap,Row(children:[Expanded(child:Text("${t['solved']} / ${t['size']}",style:bold.copyWith(fontSize:30,color:Colors.white))),
          Text(pct(t['solved']!,t['size']!),style:bold.copyWith(color:Colors.white))]),
        gap,ClipRRect(borderRadius:BorderRadius.circular(18),child:LinearProgressIndicator(
          value:t['solved']!/t['size']!,minHeight:22,color:const Color(0xff7df0d3),backgroundColor:Colors.white24))])),
    gap,Row(children:[Expanded(child:panel(Column(children:[Text("${t['recovered']}",style:bold),const Text("Tekrarda doğru")]))),
    const SizedBox(width:10),Expanded(child:panel(Column(children:[Text("${Metrics(s!.days,DateTime.now()).streak}",style:bold),const Text("Gün serisi")])))]),
    gap,meter('İlk denemede başarı',t['firsts']!,t['solved']!,sea,detail:"${t['firsts']} doğru / ${t['solved']} ilk yanıt"),
    gap,panel(ListTile(contentPadding:EdgeInsets.zero,title:const Text('Tekrarlanan yanlışlar',style:bold),
     subtitle:const Text('En az iki kez yanlış yanıtlananlar'),trailing:Text("${t['repeated']}  ›",style:bold.copyWith(color:violet)),
     onTap:()=>go('Tekrarlanan yanlışlar'))),
    const SizedBox(height:32),
    action('Devam Et',Icons.play_arrow_rounded,busy?null:()=>quiz(0),color:violet),
    action('Yanlışlar',Icons.replay_rounded,()=>go('Yanlışlar')),
    action('İstatistikler',Icons.bar_chart_rounded,()=>go('İstatistikler'),color:sea)
   ]};
  return PopScope(canPop:home,onPopInvokedWithResult:(did,result){if(!did)go('TEST F');},
   child:Scaffold(appBar:AppBar(title:Text(page,style:bold),
    leading:home?const Icon(Icons.auto_stories_rounded,color:violet):BackButton(onPressed:()=>go('TEST F')),
    actions:[if(home)IconButton(tooltip:'Ayarlar',icon:const Icon(Icons.settings_outlined),onPressed:()=>go('Ayarlar'))]),
    body:SafeArea(child:ListView(key:ValueKey(page),padding:const EdgeInsets.all(16),children:contents))));
 }
 List<Widget> groups()=>[
  const Text('Doğru yanıtlar turu ilerletir. Her yeni yanlış, soruyu bir üst gruba taşır. Yeni gelenler sonraki turda açılır.'),gap,
  for(var b=1;b<=6;b++)bucketCard(b)];
 Widget bucketCard(int b){
  final n=s!.wrongs.where((r)=>r['bucket']==b).length;
  final r=s!.rounds.where((r)=>r['bucket']==b).firstOrNull;
  final remaining=r?['remaining'] as int? ??0;
  final text=n==0?'Henüz soru yok':remaining==0?'Yeni tur başlat':"${r!['turn']}. tur • $remaining soru kaldı";
  return Padding(padding:const EdgeInsets.only(bottom:10),child:Material(
   borderRadius:BorderRadius.circular(18),color:b==6?const Color(0xffffe1d7):Colors.white,
   child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:18,vertical:8),
    title:Text(group(b),style:bold.copyWith(color:b==6?violet:ink)),
    subtitle:Text(b==6?'6 ve üzeri yanlış\n$text':text),
    trailing:Text('$n',style:bold.copyWith(fontSize:b==6?34:24,color:b==6?violet:ink)),
    onTap:n==0||busy?null:()=>quiz(b))));
 }
 List<Widget> repeated()=>[
  if(s!.totals['repeated']==0)const Text('Henüz iki kez yanlış yanıtladığınız soru yok.'),
  for(final r in s!.wrongs.where((x)=>(x['wrong'] as int)>=2))...[
   panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text("${r['wrong']} yanlış • Son yanıt ${r['day']} • ${r['ok']==1?'Doğru':'Yanlış'}",style:const TextStyle(color:violet)),
    Text(store.bank[r['id']]!.prompt),
    TextButton(onPressed:()=>go('Yanlışlar'),child:Text(group(r['bucket'] as int)))])),gap]];
 List<Widget> settings()=>[
  panel(SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Günlük hatırlatma'),subtitle:const Text('Her gün yerel saatle 12.00'),
   value:enabled,onChanged:(v)async{await bridge.invokeMethod('toggle',v);await permissions();})),
  if(enabled && !allowed)TextButton(onPressed:()async{await bridge.invokeMethod('notifications');},child:const Text('Bildirim iznini aç')),
  if(enabled && !exact)TextButton(onPressed:()async{await bridge.invokeMethod('exact');},child:const Text('Tam saat izni verin. İzin yoksa bildirim gecikebilir.')),
  gap, const Text("TEST F   •   350 soru")];
 List<Widget> stats(){
  final t=s!.totals,m=Metrics(s!.days,DateTime.now()),best=m.data[m.best];
  final total=t['total']!,errors=t['errors']!;
  final high=List.generate(30,(i)=>m.data[m.key(i)]?.$2??0).fold<int>(1,(a,b)=>a>b?a:b);
  Widget line(String l,Object n)=>Padding(padding:const EdgeInsets.symmetric(vertical:6),
   child:Row(children:[Expanded(child:Text(l)),Text('$n',style:bold)]));
  return [
   panel(Column(children:[line('Çözülen farklı soru',t['solved']!),line('Tekrarlarla toplam yanıt',total),
    line('Doğru',total-errors),line('Yanlış',errors),line('Genel başarı',pct(total-errors,total)),
    line('İlk deneme başarısı',pct(t['firsts']!,t['solved']!)),line('Tekrarda düzeltilen soru',t['recovered']!),
    line('Gün serisi',m.streak),line('En başarılı gün',best==null?'—':'${m.best}  ${pct(best.$1,best.$2)}'),
    const Text('Eşit başarıda daha çok yanıt verilen gün öne çıkar.')])),gap,
   for(final n in [1,7,30])...[
    meter(n==1?'Bugün':'Son $n gün',m.period(n).$1,m.period(n).$2,sea,detail:'${m.period(n).$1} doğru / ${m.period(n).$2} yanıt'),gap],
   const Text('Günlük yanıt sayısı ve başarı',style:bold),gap,
   for(int i=0;i<30;i++)Builder(builder:(_){
    final v=m.data[m.key(i)]??(0,0);
    return Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Row(children:[
     SizedBox(width:57,child:Text(m.key(i).substring(5))),
     Expanded(child:LinearProgressIndicator(minHeight:13,value:v.$2/high,color:violet)),
     SizedBox(width:104,child:Text('${v.$2}   ${pct(v.$1,v.$2)}',textAlign:TextAlign.end))]));
   })];
 }
}

class Session extends StatefulWidget{
 final RowData initial;
 const Session(this.initial,{super.key});
 @override State<Session> createState()=>_SessionState();
}
class _SessionState extends State<Session>{
 late RowData item=widget.initial;
 int? picked;
 bool busy=false,done=false;
 Future<void> select(int i)async{
  if(busy||picked!=null)return;
  setState(()=>busy=true);
  try{
   await store.record(item,i);
   if(mounted)setState(()=>picked=i);
  }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Yanıt kaydedilemedi. $e')));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 Future<void> advance()async{
  if(busy)return;
  setState(()=>busy=true);
  try{
   final row=await store.next(item['bucket'] as int);
   if(mounted)setState((){
    if(row==null){done=true;}else{item=row;picked=null;}
   });
  }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Soru açılamadı. $e')));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context){
  final q=store.bank[item['q']]!,b=item['bucket'] as int;
  final ok=picked==q.answer;
  Widget option(int i){
   final right=picked!=null && q.answer==i, bad=picked==i&&!right;
   final c=right?sea:bad?const Color(0xffbe2534):ink;
   return Padding(padding:const EdgeInsets.only(bottom:9),child:Semantics(
    button:true,enabled:!busy&&picked==null,
    child:GestureDetector(onTap:busy||picked!=null?null:()=>select(i),
     child:AnimatedContainer(duration:const Duration(milliseconds:260),
      decoration:BoxDecoration(color:right||bad?c:Colors.white,border:Border.all(color:c.withAlpha(55)),borderRadius:BorderRadius.circular(16)),
      padding:const EdgeInsets.all(17),child:DefaultTextStyle(
       style:TextStyle(fontSize:16,color:right||bad?Colors.white:ink),
       child:Row(children:[Text('ABCD'[i],style:const TextStyle(fontWeight:FontWeight.bold)),
        const SizedBox(width:15),Expanded(child:Text(q.options[i])),
        if(right||bad)Icon(right?Icons.check:Icons.close,color:Colors.white)]))))));
  }
  return Scaffold(appBar:AppBar(title:Text(b==0?'Soru ${q.id} / ${store.bank.length}':'${group(b)} • Tur ${item['turn']}',style:bold)),
   body:SafeArea(child:done?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
    const Icon(Icons.check_circle,color:sea,size:56),gap,Text(b==0?'Tüm sorular tamamlandı':'Tekrar turu tamamlandı',style:bold),
    TextButton(onPressed:()=>Navigator.pop(context),child:const Text('Geri dön'))])):
    ListView(key:ValueKey(q.id),padding:const EdgeInsets.all(17),children:[
     Text(q.category,style:bold.copyWith(color:violet)),gap,
     SelectableText(q.prompt,style:const TextStyle(fontSize:18,height:1.45,color:ink)),gap,
     for(var i=0;i<4;i++)option(i),
     if(picked!=null)...[gap,panel(Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Semantics(liveRegion:true,child:Text(ok?'Doğru!':"Yanlış. Doğru cevap ${'ABCD'[q.answer]}",style:bold.copyWith(color:ok?sea:Colors.red.shade800))),
      gap,const Text('Türkçe çeviri',style:bold),Text(store.turkish[q.id]!),gap,const Text('Cevabın anlamı',style:bold),Text(q.translation),gap,const Text('Açıklama',style:bold),Text(q.explanation)])),
      gap,action('Sonraki soru',Icons.arrow_forward,busy?null:advance,color:violet)]
    ])));
 }
}
