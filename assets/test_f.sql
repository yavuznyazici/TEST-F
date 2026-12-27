CREATE TABLE IF NOT EXISTS bank(id INTEGER PRIMARY KEY, answer TEXT NOT NULL CHECK(answer IN ('A','B','C','D')));
CREATE TABLE IF NOT EXISTS attempts(seq INTEGER PRIMARY KEY, q INTEGER NOT NULL REFERENCES bank(id), choice TEXT NOT NULL CHECK(choice IN ('A','B','C','D')), ok INTEGER NOT NULL CHECK(ok IN (0,1)), bucket INTEGER NOT NULL CHECK(bucket BETWEEN 0 AND 6), turn INTEGER NOT NULL, stamp INTEGER NOT NULL, day TEXT NOT NULL, UNIQUE(q,bucket,turn));
CREATE INDEX IF NOT EXISTS by_day ON attempts(day);
CREATE TABLE IF NOT EXISTS rounds(bucket INTEGER PRIMARY KEY CHECK(bucket BETWEEN 1 AND 6), turn INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS members(bucket INTEGER NOT NULL, turn INTEGER NOT NULL, q INTEGER NOT NULL REFERENCES bank(id), PRIMARY KEY(bucket,turn,q));
CREATE VIEW IF NOT EXISTS progress AS
 SELECT b.id, count(a.seq) tries, sum(CASE WHEN a.ok=0 THEN 1 ELSE 0 END) wrong,
 min(6,sum(CASE WHEN a.ok=0 THEN 1 ELSE 0 END)) bucket,
 max(CASE WHEN a.bucket=0 THEN a.ok END) first_ok,
 max(a.seq) last_seq,max(CASE WHEN a.bucket>0 AND a.ok=1 THEN 1 ELSE 0 END) recovered
 FROM bank b LEFT JOIN attempts a ON a.q=b.id GROUP BY b.id;
CREATE VIEW IF NOT EXISTS pending AS
 SELECT m.* FROM members m JOIN rounds r USING(bucket,turn)
 JOIN progress p ON p.id=m.q AND p.bucket=m.bucket
 WHERE NOT EXISTS(SELECT 1 FROM attempts a WHERE a.bucket=m.bucket AND a.turn=m.turn AND a.q=m.q);
CREATE VIEW IF NOT EXISTS days AS SELECT day,count(*) total,sum(ok) good FROM attempts GROUP BY day;
CREATE VIEW IF NOT EXISTS summary AS SELECT count(*) size,count(first_ok) solved,coalesce(sum(first_ok),0) firsts,sum(recovered) recovered,sum(tries) total,sum(wrong) errors,sum(bucket>=2) repeated FROM progress;
-- next
SELECT id q,0 bucket,0 turn FROM progress WHERE tries=0 ORDER BY id LIMIT 1
-- next
SELECT q,bucket,turn FROM pending WHERE bucket=? ORDER BY q LIMIT 1
-- next
INSERT OR REPLACE INTO rounds(bucket,turn) SELECT ?,coalesce((SELECT turn FROM rounds WHERE bucket=?),0)+1 WHERE EXISTS(SELECT 1 FROM progress WHERE bucket=?)
-- next
INSERT INTO members SELECT r.bucket,r.turn,p.id FROM rounds r JOIN progress p ON p.bucket=r.bucket WHERE r.bucket=?
-- next
INSERT INTO attempts(q,choice,ok,bucket,turn,stamp,day)
 SELECT id,?,answer=?,?,?,?,? FROM bank WHERE id=? AND
 ((?=0 AND id=(SELECT id FROM progress WHERE tries=0 ORDER BY id LIMIT 1))
 OR EXISTS(SELECT 1 FROM pending WHERE q=bank.id AND bucket=? AND turn=?))
