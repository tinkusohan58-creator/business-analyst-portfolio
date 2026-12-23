const fs=require('fs'),read=x=>fs.readFileSync('raw/xl/'+x+'.xml','utf8')
const ss=Array.from(read('sharedStrings').matchAll(/<si>(.*?)<\/si>/gs),m=>m[1].replace(/<[^>]*>/g,''))
let rows=0,paid=0,unknown=0,cancel=0,orders=new Map
for(let m of read('worksheets/sheet1').matchAll(/<row .*?<\/row>/gs)){
if(!rows++)continue
let d={}
for(let [,col,att,val] of m[0].matchAll(/<c r="([A-H])\d+"([^>]*?)><v>([^<]*)<\/v>/g))d[col]=att.includes('t="s"')?ss[+val]:val
if(!d.A)throw Error(rows)
if(/^C/i.test(d.A)){cancel++;continue}
if(!(d.D>0&&d.F>0))continue
paid++;if(!d.G){unknown++;continue}
let k=d.G+'|'+d.A;orders.set(k,(orders.get(k)||0)+Math.round(d.D*d.F*100))
}
let customers=new Map
for(let [k,v] of orders){let id=k.split('|')[0],o=customers.get(id)||[0,0];o[0]++;o[1]+=v;customers.set(id,o)}
console.log({rows:rows-1,cancel,paid,unknown,orders:orders.size,customers:customers.size})
fs.writeFileSync('customers.csv','customer_key,orders,gross_pence\n'+[...customers.values()].map((x,i)=>[i+1,...x].join(',')).join('\n'))
fs.writeFileSync('quality.csv', ['stage,lines','All,'+(rows-1),'Cancelled,'+cancel,'Other excluded,'+(rows-1-paid-cancel),'Linked,'+(paid-unknown),'Missing,'+unknown].join('\n'))