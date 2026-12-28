// Offline viewer smoke test. Run the actual decoder + drawing path without a browser.
const fs=require("node:fs"),vm=require("node:vm"),assert=require("node:assert/strict");
const code=fs.readFileSync("recorder/Replay.html","utf8").split("<script>")[1].split("</script>")[0];
const elements={},noop=()=>{},draw=new Proxy({},{get:()=>noop});
function element(id){return elements[id]??={value:"0",clientWidth:820,clientHeight:500,getContext:()=>draw,add:noop,replaceChildren:noop,append:noop}}
const ctx=vm.createContext({devicePixelRatio:1,requestAnimationFrame:noop,document:{getElementById:element,createElement:element},window:{}});
vm.runInContext(code,ctx);
const sample=[
 {t:1,k:"header",schema:1,serial:11,session:"ABC",map:"Mall"},
 {t:1.1,k:"geometry",d:[{id:1,sz:[2,3,4],p:[1,3,2],look:[0,0,-1]}]},
 {t:1.2,k:"tracks",d:[["P1","beast",0,2,3,0,1,2,1,0,0,"Running",12,0,"start"]]},
 {t:1.4,k:"tracks",d:[["P1","beast",2,2,3,1,1,0,1,0,0,"Running",10,0,"turn"]]},
 {t:1.4,k:"frame",d:{mode:"follow",nav:{p:[1,2,3],aim:[4,5,6]}}},
 {t:1.5,k:"marker",d:{}}
];
ctx.input=sample.map(x=>JSON.stringify(x)).join("\n")+"\n{";
element("scale").value="110";element("terrain").checked=true;element("who").value="P1";
vm.runInContext("session=parse(input);events();seek(1.5)",ctx);
assert.match(element("stats").textContent,/P1 · beast · 10/);
assert.match(element("stats").textContent,/Tệp lỗi 1 dòng/);
console.log("offline replay parser, positions, geometry, timeline and truncated final line ok");
