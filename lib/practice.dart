import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

class Question {
  final int id,answer;
  final String prompt,translation,explanation,category;
  final List<String> options;
  Question.fromJson(Map<String,dynamic> j):id=j['id'],answer=j['answer'],prompt=j['question'],
  translation=j['translation'],explanation=j['explanation'],category=j['category'],
  options=List<String>.from(j['options']);
}

typedef RowData = Map<String, Object?>;
String dateKey(DateTime d) => d.toIso8601String().split('T').first;

class Practice {
  Practice(this.db,this.bank,this.sql,this.turkish);
  final Map<int,String> turkish;
  final Database db;
  final Map<int,Question> bank;
  final List<String> sql;
  static Future<Practice> open() async {
    final list=jsonDecode(await rootBundle.loadString('assets/testf_350.json')) as List;
    final sql=(await rootBundle.loadString('assets/test_f.sql')).split('-- next');
    final bank=<int,Question>{};
    final translations=<int,String>{};
    for(final raw in list){
      final j=Map<String,dynamic>.from(raw as Map);
      final id=j['id'] as int;
      final key='ABCD'.indexOf(j['answer'] as String);
      if(id!=bank.length+1 || key<0 || (j['options'] as List).toSet().length!=4){
        throw FormatException('Geçersiz soru $id');
      }
      translations[id]=j["promptTr"] as String;
      bank[id]=Question.fromJson({...j,'answer':key});
    }
    if(bank.length!=350) throw const FormatException('Eksik soru');
    final db=await openDatabase('test_f.db',version:1,
      onConfigure:(d)=>d.execute('PRAGMA foreign_keys=ON'),
      onCreate:(d,_)async{
        for(final s in sql.first.split(';')){
          if(s.trim().isNotEmpty) await d.execute(s);
        }
      });
    await db.transaction((tx)async{
      final batch=tx.batch();
      for(final q in bank.values){
        batch.rawInsert('INSERT OR IGNORE INTO bank VALUES(?,?)',[q.id,'ABCD'[q.answer]]);
      }
      await batch.commit(noResult:true);
      for(final row in await tx.query('bank')){
        final q=bank[row['id']];
        if(q==null || 'ABCD'[q.answer]!=row['answer']) throw StateError('Soru kimliği değişti');
      }
    });
    return Practice(db,bank,sql,translations);
  }
  Future<RowData?> next(int b,{bool begin=false})=>db.transaction((tx)async{
    if(b==0)return (await tx.rawQuery(sql[1])).firstOrNull;
    var item=(await tx.rawQuery(sql[2],[b])).firstOrNull;
    if(item==null && begin){
      final count=Sqflite.firstIntValue(await tx.rawQuery('SELECT count(*) FROM progress WHERE bucket=?',[b]));
      if(count==0)return null;
      await tx.rawInsert(sql[3],[b,b,b]);
      await tx.rawInsert(sql[4],[b]);
      item=(await tx.rawQuery(sql[2],[b])).firstOrNull;
    }
    return item;
  });
  Future<void> record(RowData row,int option)async{
    final now=DateTime.now(), b=row['bucket'],t=row['turn'],c='ABCD'[option];
    await db.transaction((tx)async{
      await tx.rawInsert(sql[5],[c,c,b,t,now.millisecondsSinceEpoch,dateKey(now),row['q'],b,b,t]);
      if(Sqflite.firstIntValue(await tx.rawQuery('SELECT changes()'))!=1){
        throw StateError('Bu soru zaten yanıtlandı.');
      }
    });
  }
  Future<Snapshot> snapshot()async=>db.transaction((tx)async=>Snapshot(
    (await tx.query('summary')).single.cast<String,int>(),
    await tx.rawQuery('SELECT p.*,a.day,a.ok FROM progress p JOIN attempts a ON a.seq=p.last_seq WHERE p.bucket>0 ORDER BY p.id'),
    await tx.query('days',orderBy:'day DESC'),
    await tx.rawQuery('SELECT r.bucket,r.turn,count(m.q) size,count(p.q) remaining FROM rounds r JOIN members m USING(bucket,turn) LEFT JOIN pending p USING(bucket,turn,q) GROUP BY r.bucket,r.turn')
  ));
}
class Snapshot {
  Snapshot(this.totals,this.wrongs,this.days,this.rounds);
  final Map<String,int> totals;
  final List<RowData> wrongs,days,rounds;
}
class Metrics {
  Metrics(List<RowData> rows,DateTime now): today=DateTime.utc(now.year,now.month,now.day){
    for(final r in rows){
      final day=r['day'] as String;
      final n=r['total'] as int,g=r['good'] as int;
      data[day]=(g,n);
      final bestValue=data[best]??(0,1);
      if(best.isEmpty || g*bestValue.$2>bestValue.$1*n ||
         (g*bestValue.$2==bestValue.$1*n && n>bestValue.$2)) best=day;
    }
    var i=data.containsKey(key(0))?0:1;
    while(data.containsKey(key(i++))){streak++;}
  }
  final DateTime today;
  final data=<String,(int,int)>{};
  int streak=0;
  String best='';
  String key(int i)=>dateKey(today.subtract(Duration(days:i)));
  (int,int) period(int n){
    int g=0,t=0;
    for(var i=0;i<n;i++){
      final v=data[key(i)]??(0,0);
      g+=v.$1;t+=v.$2;
    }
    return (g,t);
  }
}
