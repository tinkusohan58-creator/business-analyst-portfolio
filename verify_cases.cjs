// Independent cross-check of published figures. Run with Node 24.
const fs=require('fs'),assert=require('node:assert/strict')
let rows=require('zlib').gunzipSync(fs.readFileSync('retail_lines.csv.gz')).toString().trim().split(/\r?\n/).slice(1)
let sk=new Map(),orders=new Map(),total=0
for(let row of rows){
let [id,date,h,m,k,q,p]=row.split(',')
total+=+p;sk.set(k,(sk.get(k)||0)+(+p))
if(!orders.has(id))orders.set(id,{hour:+h,market:m,sum:0,sku:new Set(),lines:0})
let o=orders.get(id);o.hour=Math.min(+h,o.hour);o.lines++;o.sum+=+p;o.sku.add(k)
}
let sorted=[...sk.values()].sort((a,b)=>b-a),v=0,n=0
while(v<total*.8)v+=sorted[n++]
assert.deepEqual([rows.length,orders.size,sk.size,n,v,total],[461385,17407,3806,818,710449962,887767899])
let os=[...orders.values()],at=h=>os.filter(o=>o.hour===h),sum=(list,k)=>list.reduce((a,o)=>a+o[k],0)
assert.deepEqual([at(12).length,at(15).length,sum(at(12),'lines'),sum(at(15),'lines')],[2824,1998,68335,68410])
let nl=os.filter(o=>o.market==='Netherlands').sort((a,b)=>a.sum-b.sum)
assert.deepEqual([nl.length,nl[43].sum,sum(nl,'sum'),os.filter(o=>o.market==='Germany').length],[87,82512,26340684,397])
const freq=(...s)=>os.filter(o=>s.every(k=>o.sku.has(k))).length
assert.deepEqual([freq('22386'),freq('85099B'),freq('22386','85099B'),freq('22697','22699')],[1140,1917,771,692])
let events=fs.readFileSync('events.csv','utf8').trim().split(/\r?\n/).slice(1).map(l=>l.split(',')).sort((a,b)=>a[2].localeCompare(b[2]))
let seen=new Map(),again=new Map()
for(let [id,r,t,a,i] of events){
let k=r+'#'+i,tm=Date.parse(t.replace(' UTC','Z').replace(' ','T'))
if(a==='closed'&&!seen.has(k)&&tm<Date.parse('2026-01-25'))seen.set(k,tm)
if(a==='reopened'&&tm>seen.get(k)&&!again.has(k))again.set(k,tm-seen.get(k))
}
let count=h=>[...again.values()].filter(d=>d<=h*3600000).length
assert.deepEqual([seen.size,count(168),count(24)],[15490,236,172])
console.log('Five case checks passed')