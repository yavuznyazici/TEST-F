import re,sqlite3,json,tempfile,pathlib,datetime
root=pathlib.Path(__file__).resolve().parents[1]
bank=json.loads((root/'assets/testf_350.json').read_text(encoding='utf8'))
assert len(bank)==350 and [q['id'] for q in bank]==list(range(1,351))
assert not any(re.match(r'^\s*\d',q['question']) for q in bank)
assert len({q['question'] for q in bank})==350
assert all(len(set(q['options']))==4 and q['promptTr'] and q['translation'] and q['explanation'] and q['answer'] in list('ABCD') for q in bank)
schema,normal,review,start,enroll,save=(root/'assets/test_f.sql').read_text().split('-- next')
tmp=tempfile.TemporaryDirectory()
db=None
def boot():
 global db
 if db: db.close()
 db=sqlite3.connect(tmp.name+'/practice.db')
 db.execute('pragma foreign_keys=on')
 db.executescript(schema)
 with db: db.executemany('insert or ignore into bank values(?,?)',[(q['id'],q['answer']) for q in bank])
def head(b=0,new=False):
 if not b:return db.execute(normal).fetchone()
 row=db.execute(review,[b]).fetchone()
 if not row and new and db.execute('select count(*) from progress where bucket=?',[b]).fetchone()[0]:
  with db:
   db.execute(start,[b]*3)
   db.execute(enroll,[b])
  return head(b)
 return row
def answer(row,ok,day='2026-12-26'):
 q,b,t=row
 key=bank[q-1]['answer']
 c=key if ok else ('B' if key=='A' else 'A')
 with db:
  assert db.execute(save,[c,c,b,t,1,day,q,b,b,t]).rowcount==1
  assert db.execute(save,[c,c,b,t,1,day,q,b,b,t]).rowcount==0
boot()
assert head()==(1,0,0)
for i in range(1,121):
 assert head()[0]==i
 answer(head(),False)
answer(head(),True)
boot()
assert head()[0]==122
for b in range(1,6):
 head(b,True)
 for i in range((b-1)*20+1,121):
  assert head(b)[0]==i
  answer(head(b),i<=b*20)
 assert not head(b)
assert db.execute('select bucket,count(*) from progress where bucket>0 group by bucket').fetchall()==[(i,20) for i in range(1,7)]
for b in range(1,7):
 head(b,True)
 for i in range(1,8):
  assert head(b)[0]==(b-1)*20+i
  answer(head(b),True,'2026-12-27')
 boot()
 for k in range(1,b+1):assert head(k,True)[0]==(k-1)*20+8
assert db.execute('select * from summary').fetchone()==(350,121,1,107,563,420,100)
assert db.execute('select * from days order by day').fetchall()==[('2026-12-26',521,101),('2026-12-27',42,42)]
answer(head(1),False)
assert db.execute('select bucket from progress where id=8').fetchone()==(2,)
assert head(2)[0]==28
for b in [2,6]:
 while head(b):answer(head(b),False if b==6 else True)
 boot()
 assert head(b)==None
 assert head(b,True)[0]==(8 if b==2 else 101)
assert db.execute('select wrong,bucket from progress where id=108').fetchone()==(7,6)
assert db.execute('select firsts from summary').fetchone()==(1,)
assert head()[0]==122
while head(): answer(head(),True)
boot()
assert head() is None
assert db.execute('pragma integrity_check').fetchone()==('ok',)
print('PASS: bank, normal, immutable first, 6 queues x 20, 7+resume, cross-category, rollover, 5+, daily, duplicates, reopen')
