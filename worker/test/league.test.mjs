import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {league} from '../league.mjs';

test('Two devices share one session and one final score per period',async () => {
  const sqlite = new DatabaseSync(':memory:');
  sqlite.exec(readFileSync(new URL('../migrations/0001_league.sql',import.meta.url),'utf8'));
  const db = {
    prepare(query) {
      const statement = sqlite.prepare(query);
      return {bind(...args) {return {
        first: async () => statement.get(...args) ?? null,
        all: async () => ({results:statement.all(...args)}),
        run: async () => statement.run(...args)
      };}};
    },
    async batch(statements) {
      sqlite.exec('BEGIN');
      try {for (const s of statements) await s.run(); sqlite.exec('COMMIT');}
      catch (e) {sqlite.exec('ROLLBACK'); throw e;}
    }
  };
  let time = Date.parse('2026-11-30T12:00:00Z');
  const api = league(db,{now:()=>time,feeds:async country=>[country]});
  const day = (await api.daily('a',{action:'status'})).day;
  for(let index=0;index<5;index++){
    const open={action:'open',day,index};
    const first=await api.daily('a',open);
    time+=1000;
    assert.equal((await api.daily('a',open)).openedAt,first.openedAt);
    const answer={action:'answer',day,index,choice:first.clip.urls[0]};
    await Promise.all([api.daily('a',answer),api.daily('a',answer)]);
  }
  const state=await api.daily('a',{action:'status'});
  assert.equal(state.total,5000); assert.equal(state.streak,1);
  for(const period of ['day','week','month']){
    const page=await api.board('b',{period});
    assert.equal(page.rows[0].points,5000); assert.equal(page.rows[0].plays,1); assert.equal(page.mine,null);
  }
  time+=86400000;
  assert.equal((await api.daily('a',{action:'status'})).stage,'idle');
  assert.equal((await api.board('a',{period:'day'})).rows.length,0);
  assert.equal((await api.board('a',{period:'week'})).mine.points,5000);
  sqlite.close();
});
