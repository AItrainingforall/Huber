"""Run from the Huber project root with Python and lupa (Lua 5.1)."""
from pathlib import Path
import sys, json
sys.path.insert(0,'.tools')
from lupa.lua51 import LuaRuntime

def snapshot(name,nodes,window):
    # Resolve exactly the anchors used by this addon's fixed-size phone.
    for i,node in nodes.items():
        node.index=i
    boxes={window.index:(20,46,360,600)}
    def axis(point, horizontal):
        start,end=('LEFT','RIGHT') if horizontal else ('TOP','BOTTOM')
        return 0 if start in point else 1 if end in point else 0.5
    def geometry(o):
        if o.index not in boxes:
            facts=[]
            for horizontal,span in ((True,o.width),(False,o.height)):
                pts={}
                for p in o.points.values():
                    x,y,w,h=geometry(p[2])
                    ref=axis(p[3],horizontal)
                    pts[axis(p[1],horizontal)]=(x+w*ref+p[4]) if horizontal else (y+h*ref-p[5])
                a,b=min(pts),max(pts)
                if a!=b: span=(pts[b]-pts[a])/(b-a)
                facts.append((pts[a]-a*span,span))
            boxes[o.index]=facts[0][0],facts[1][0],facts[0][1],facts[1][1]
        return boxes[o.index]
    out=[]
    for i,obj in nodes.items():
        if obj.kind not in ('FontString','Texture','EditBox') or not obj.IsVisible(obj): continue
        if obj.kind!='Texture' and not obj.text: continue
        parent=obj.parent
        while parent and parent.index!=window.index: parent=parent.parent
        if not parent: continue
        x,y,w,h=geometry(obj)
        data={k:obj[k] for k in ('kind','texture','font','fontSize','text','justifyH')}
        data.update(x=x,y=y,w=w,h=h,color=list(obj.color.values()),coords=list(obj.coords.values()))
        data['color'][3]*=obj.GetEffectiveAlpha(obj)
        z=obj.parent.level
        if obj.kind=='EditBox':
            data.update(x=x+10,w=w-20,kind='FontString',justifyH='LEFT')
            z=obj.level
        out.append(((z,{'BACKGROUND':0,'BORDER':1,'ARTWORK':2,'OVERLAY':3}.get(obj.layer,4),obj.sub,i),data))
    out.sort(key=lambda p:p[0])
    Path('.tools').mkdir(exist_ok=True)
    Path('.tools',name+'.json').write_text(json.dumps([v for k,v in out]),encoding='utf-8')
for suite in ['fares','party','transport','escorts','phone','movement']:
    lua=LuaRuntime()
    if '--render' in sys.argv: lua.globals().snapshot=snapshot
    lua.execute("dofile('tests/"+suite+".lua')")
if '--render' in sys.argv:
    triptych=[]
    for column,screen in enumerate(('Book','Offer','Escort')):
        for part in json.loads(Path('.tools',screen+'.json').read_text(encoding='utf-8')):
            part['x']+=column*400
            triptych.append(part)
    Path('.tools','Huber.json').write_text(json.dumps(triptych),encoding='utf-8')
