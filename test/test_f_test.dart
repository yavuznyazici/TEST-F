import 'package:flutter_test/flutter_test.dart';
import 'package:testf/practice.dart';
void main(){
 test('Days use weighted totals, include today and handle year boundary',(){
  final m=Metrics([
   {'day':'2027-01-02','total':4,'good':2},
   {'day':'2027-01-01','total':1,'good':1},
   {'day':'2026-12-31','total':2,'good':2},
   {'day':'2026-12-26','total':8,'good':0},
   {'day':'2026-12-03','total':9,'good':0}
  ],DateTime(2027,1,2));
  expect(m.period(7),(5,7));expect(m.period(30),(5,15));
  expect(m.streak,3);expect(m.best,'2026-12-31');
  expect(Metrics([],DateTime(2027)).streak,0);
 });
}
