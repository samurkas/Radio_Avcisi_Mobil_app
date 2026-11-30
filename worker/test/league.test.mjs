import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {league} from '../league.mjs';

test('Two devices share one session and one final score per period',async () => {
  const sqlite = new DatabaseSync(':memory:');
  sqlite.exec(readFileSync(new URL('../migrations/0001_league.sql',import.meta.url),'utf8'));
  sqlite.exec(readFileSync(new URL('../migrations/0002_usernames.sql',import.meta.url),'utf8'));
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
  const int64 = n => ({'@type':'type.googleapis.com/google.protobuf.Int64Value', value:String(n)});
  const uint64 = n => ({'@type':'type.googleapis.com/google.protobuf.UInt64Value', value:String(n)});
  for (const index of ['0', int64('bad'), int64('9007199254740992'), uint64(-1), int64(5)]) {
    await assert.rejects(api.daily('a',{action:'open',day,index}), {code:'INVALID_ARGUMENT'});
  }
  for(let index=0;index<5;index++){
    const open={action:'open',day,index:index === 0 ? int64(index) : index};
    const first=await api.daily('a',open);
    time+=1000;
    assert.equal((await api.daily('a',open)).openedAt,first.openedAt);
    const answer={action:'answer',day,index:uint64(index),choice:first.clip.urls[0]};
    await Promise.all([api.daily('a',answer),api.daily('a',answer)]);
  }
  const state=await api.daily('a',{action:'status'});
  assert.equal(state.total,5000); assert.equal(state.streak,1);
  for(const period of ['day','week','month']){
    const page=await api.board('b',{period});
    assert.equal(page.rows[0].points,5000); assert.equal(page.rows[0].plays,1); assert.equal(page.mine,null);
  }
  const {rows} = await api.board('a',{period:'day'});
  const after = {points:int64(rows[0].points), id:rows[0].id};
  assert.deepEqual((await api.board('a',{period:'day',after})).rows, []);
  // A second account can recover when all feeds fail on round three.
  for (let index = 0; index < 5; index++) {
    const opened = await api.daily('b', {action:'open',day,index});
    const choice = opened.clip.urls[0];
    const previous = opened.total;
    const action = index === 2 ? 'skip' : 'answer';
    const input = {action,day,index,choice};
    const result = await api.daily('b',input);
    assert.equal(result.index,index+1);
    if (action === 'skip') {
      assert.equal(result.total,previous);
      assert.equal(result.history[index].choice,'');
      assert.equal(result.history[index].correct,false);
      assert.equal((await api.daily('b',input)).index,index+1);
    }
  }
  assert.equal((await api.daily('b',{action:'status'})).stage,'done');
  assert.equal((await api.board('b',{period:'day'})).mine.points,4000);
  assert.equal((await api.profile('a',{action:'get'})).name,null);
  await api.profile('a',{action:'set',name:'İzmir35'});
  await assert.rejects(api.profile('b',{action:'set',name:'izmir35'}),{code:'ALREADY_EXISTS'});
  await assert.rejects(api.profile('b',{action:'set',name:'x'}),{code:'INVALID_ARGUMENT'});
  await api.profile('a',{action:'set',name:'Radyo_78'});
  await api.profile('b',{action:'set',name:'izmir35'});
  for (const period of ['day','week','month']) {
    const board = await api.board('a',{period});
    assert.equal(board.mine.name,'Radyo_78');
    assert.equal(board.mine.points,5000);
    assert.equal(board.rows.find(row=>!row.me).name,'izmir35');
  }
  time+=86400000;
  assert.equal((await api.daily('a',{action:'status'})).stage,'idle');
  assert.equal((await api.board('a',{period:'day'})).rows.length,0);
  assert.equal((await api.board('a',{period:'week'})).mine.points,5000);
  sqlite.close();
});
