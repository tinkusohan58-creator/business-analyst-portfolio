// Node 24. Use the UCI Online Retail workbook layout specified in README.md.
const fs=require('fs'),read=x=>fs.readFileSync('raw/xl/'+x+'.xml','utf8')
const ss=Array.from(read('sharedStrings').matchAll(/<si>(.*?)<\/si>/gs),m=>m[1].replace(/<[^>]*>/g,''))
let rows=0,paid=0,orders=new Map,lines=['basket,day,hour,market,sku,units,pence']
for(let m of read('worksheets/sheet1').matchAll(/<row .*?<\/row>/gs)){
 if(!rows++)continue
 let d={}
 for(let [,col,att,val] of m[0].matchAll(/<c r="([A-H])\d+"([^>]*?)><v>([^<]*)<\/v>/g))d[col]=att.includes('t="s"')?ss[+val]:val
 if(!d.A||!d.B||!d.E||!d.H)throw Error(rows)
 if(/^C/i.test(d.A)||!(d.D>0&&d.F>0))continue
 paid++
 // Keep numeric merchandise codes with optional letter suffixes. Exclude fees and special codes.
 if(!/^\d{5}[a-z]*$/i.test(d.B))continue
 let time=new Date(Math.round((d.E-25569)*1440)*60000).toISOString()
 if(time<'2011-01-01'||time>='2011-12-01')continue
 if(!orders.has(d.A))orders.set(d.A,orders.size+1)
 if(d.H.includes(','))throw Error(d.H)
 lines.push([orders.get(d.A),time.slice(0,10),time.slice(11,13),d.H,d.B,d.D,Math.round(d.D*d.F*100)].join(','))
}
if(rows!==541910||paid!==530104) throw Error('Unexpected workbook version')
fs.writeFileSync('retail_lines.csv.gz',require('zlib').gzipSync(lines.join('\n')))
console.log(orders.size,lines.length-1)