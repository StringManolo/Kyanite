sqlite3 db 'create table t(x); insert into t values(20),(22);'
sqlite3 db 'select sum(x) from t' | grep -x 42
