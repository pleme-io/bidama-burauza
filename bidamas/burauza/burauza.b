@moduledoc """
burauza (ブラウザ) — the browser: what a blue page needs from the browser, generated.

`install` renders an installable app: its manifest, its service worker and the
tags that load them. `seam` names one row of the closed table of browser code a
page may run, and `loader` renders the rows a page asks for into its one
script. No project writes JavaScript: this file is the contained seam, until
blue runs in the page itself (`docs/FRONTEND-PLAN.md`, F8).

    size(seam_names) > 0 #=> true
"""

use("gamen", [:hex])
use("kyohi", [:raised])
use("moji", [:checked])
use("retsu", %i[find_first first size])

@doc """
install_seam: registers the service worker, and does nothing where a browser has none.

    contains?(install_seam, "'serviceWorker' in navigator") #=> true
"""
def install_seam()
  unlines(
    [
      "function install(){",
      "  if(!('serviceWorker' in navigator))return;",
      "  navigator.serviceWorker.register('/sw.js').catch(function(e){console.warn('no service worker',e);});",
      "}",
      "install();"
    ]
  )
end

@doc """
ink_seam: draws what a pointer traces on a canvas and sends the strokes when asked.

    contains?(ink_seam, "pointerdown") #=> true
"""
def ink_seam()
  unlines(
    [
      "function postJson(url,value){",
      "  return fetch(url,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(value)}).then(function(r){",
      "    if(!r.ok)return r.text().then(function(t){throw new Error(t);});",
      "    return r.json();",
      "  });",
      "}",
      "function say(text){",
      "  var at=document.querySelector('[data-seam=say]');",
      "  if(at)at.textContent=text;",
      "}",
      "function ink(canvas){",
      "  var o=JSON.parse(canvas.dataset.value);",
      "  var strokes=[];",
      "  var live=null;",
      "  var ctx=canvas.getContext('2d');",
      "  function size(){",
      "    var r=canvas.getBoundingClientRect();",
      "    var d=window.devicePixelRatio||1;",
      "    canvas.width=Math.round(r.width*d);",
      "    canvas.height=Math.round(r.height*d);",
      "    ctx.setTransform(d,0,0,d,0,0);",
      "    ctx.lineCap='round';",
      "    ctx.lineJoin='round';",
      "    ctx.lineWidth=o.line;",
      "    ctx.strokeStyle=getComputedStyle(canvas).color;",
      "    strokes.forEach(paint);",
      "  }",
      "  function paint(s){",
      "    ctx.beginPath();",
      "    ctx.moveTo(s[0][0],s[0][1]);",
      "    if(s.length===1)ctx.lineTo(s[0][0]+0.01,s[0][1]);",
      "    for(var i=1;i<s.length;i++){",
      "      var m=i<s.length-1?[(s[i][0]+s[i+1][0])/2,(s[i][1]+s[i+1][1])/2]:s[i];",
      "      ctx.quadraticCurveTo(s[i][0],s[i][1],m[0],m[1]);",
      "    }",
      "    ctx.stroke();",
      "  }",
      "  function point(e){",
      "    var r=canvas.getBoundingClientRect();",
      "    return [Math.round((e.clientX-r.left)*10)/10,Math.round((e.clientY-r.top)*10)/10];",
      "  }",
      "  function redraw(){",
      "    ctx.clearRect(0,0,canvas.width,canvas.height);",
      "    strokes.forEach(paint);",
      "  }",
      "  canvas.addEventListener('pointerdown',function(e){",
      "    e.preventDefault();",
      "    canvas.setPointerCapture(e.pointerId);",
      "    live=[point(e)];",
      "    strokes.push(live);",
      "    redraw();",
      "  });",
      "  canvas.addEventListener('pointermove',function(e){",
      "    if(!live)return;",
      "    var events=e.getCoalescedEvents?e.getCoalescedEvents():[e];",
      "    (events.length?events:[e]).forEach(function(c){live.push(point(c));});",
      "    redraw();",
      "  });",
      "  function end(){live=null;}",
      "  canvas.addEventListener('pointerup',end);",
      "  canvas.addEventListener('pointercancel',end);",
      "  document.querySelectorAll('[data-seam=ink-clear]').forEach(function(b){",
      "    b.addEventListener('click',function(){strokes=[];redraw();say('');});",
      "  });",
      "  document.querySelectorAll('[data-seam=ink-save]').forEach(function(b){",
      "    b.addEventListener('click',function(){",
      "      if(!strokes.length){say('Draw your signature first.');return;}",
      "      b.disabled=true;",
      "      var r=canvas.getBoundingClientRect();",
      "      postJson(o.post,{width:r.width,height:r.height,strokes:strokes}).then(function(a){location.assign(a.next);}).catch(function(e){b.disabled=false;say(e.message);});",
      "    });",
      "  });",
      "  window.addEventListener('resize',size);",
      "  size();",
      "}",
      "document.querySelectorAll('[data-seam=ink]').forEach(ink);"
    ]
  )
end

@doc """
upload_seam: sends a chosen or dropped file as the raw body of one request.

    contains?(upload_seam, "dataTransfer") #=> true
"""
def upload_seam()
  unlines(
    [
      "function send(o,file){",
      "  if(!file)return;",
      "  say('Reading '+file.name+'…');",
      "  fetch(o.post+'?name='+encodeURIComponent(file.name),{method:'POST',headers:{'Content-Type':'application/pdf'},body:file}).then(function(r){",
      "    if(!r.ok)return r.text().then(function(t){throw new Error(t);});",
      "    return r.json();",
      "  }).then(function(a){location.assign(a.next);}).catch(function(e){say(e.message);});",
      "}",
      "document.querySelectorAll('[data-seam=upload]').forEach(function(input){",
      "  var o=JSON.parse(input.dataset.value);",
      "  input.addEventListener('change',function(){send(o,input.files[0]);});",
      "  window.addEventListener('dragover',function(e){e.preventDefault();});",
      "  window.addEventListener('drop',function(e){",
      "    e.preventDefault();",
      "    send(o,e.dataTransfer.files[0]);",
      "  });",
      "});"
    ]
  )
end

@doc """
place_seam: places marks on a page, moves and sizes them, and sends them as fractions of the page.

    contains?(place_seam, "placements") #=> true
"""
def place_seam()
  unlines(
    [
      "function place(root){",
      "  var o=JSON.parse(root.dataset.value);",
      "  var finish=document.querySelector('[data-seam=finish]');",
      "  var marks=[];",
      "  function sync(){if(finish)finish.disabled=!marks.length;}",
      "  function add(page,x,y){",
      "    var w=o.width;",
      "    var m={page:page,x:Math.max(0,x-w/2),y:Math.max(0,y-w*o.aspect*page.clientWidth/page.clientHeight/2),w:w};",
      "    var at=document.createElement('div');",
      "    at.tabIndex=0;",
      "    at.setAttribute('role','group');",
      "    at.setAttribute('aria-label','Signature. Drag to move. Press Delete to remove.');",
      "    at.style.cssText='position:absolute;cursor:grab;outline:1px dashed currentColor;touch-action:none';",
      "    var img=document.createElement('img');",
      "    img.src=o.signature;",
      "    img.alt='';",
      "    img.draggable=false;",
      "    img.style.cssText='display:block;width:100%;height:auto;pointer-events:none';",
      "    var out=document.createElement('button');",
      "    out.type='button';",
      "    out.textContent='×';",
      "    out.setAttribute('aria-label','Remove this signature');",
      "    out.style.cssText='position:absolute;top:-0.8rem;right:-0.8rem;width:1.6rem;height:1.6rem;padding:0;border-radius:50%';",
      "    var grip=document.createElement('div');",
      "    grip.setAttribute('aria-hidden','true');",
      "    grip.style.cssText='position:absolute;right:-0.5rem;bottom:-0.5rem;width:1rem;height:1rem;border-radius:50%;background:currentColor;cursor:nwse-resize;touch-action:none';",
      "    at.append(img,out,grip);",
      "    function draw(){",
      "      at.style.left=m.x*100+'%';",
      "      at.style.top=m.y*100+'%';",
      "      at.style.width=m.w*100+'%';",
      "    }",
      "    function remove(){",
      "      at.remove();",
      "      marks=marks.filter(function(k){return k!==m;});",
      "      sync();",
      "    }",
      "    out.addEventListener('click',function(e){e.stopPropagation();remove();});",
      "    at.addEventListener('click',function(e){e.stopPropagation();});",
      "    at.addEventListener('keydown',function(e){",
      "      if(e.key==='Delete'||e.key==='Backspace'){e.preventDefault();remove();}",
      "    });",
      "    function drag(handle,move){",
      "      handle.addEventListener('pointerdown',function(e){",
      "        if(e.target===out)return;",
      "        e.preventDefault();",
      "        e.stopPropagation();",
      "        handle.setPointerCapture(e.pointerId);",
      "        var r=page.getBoundingClientRect();",
      "        var start={x:e.clientX,y:e.clientY,m:{x:m.x,y:m.y,w:m.w}};",
      "        function step(ev){",
      "          move((ev.clientX-start.x)/r.width,(ev.clientY-start.y)/r.height,start.m);",
      "          draw();",
      "        }",
      "        function stop(){",
      "          handle.removeEventListener('pointermove',step);",
      "          handle.removeEventListener('pointerup',stop);",
      "          handle.removeEventListener('pointercancel',stop);",
      "        }",
      "        handle.addEventListener('pointermove',step);",
      "        handle.addEventListener('pointerup',stop);",
      "        handle.addEventListener('pointercancel',stop);",
      "      });",
      "    }",
      "    drag(at,function(dx,dy,s){",
      "      m.x=Math.min(1-m.w,Math.max(0,s.x+dx));",
      "      m.y=Math.min(1,Math.max(0,s.y+dy));",
      "    });",
      "    drag(grip,function(dx,dy,s){",
      "      m.w=Math.min(1-m.x,Math.max(0.05,s.w+dx));",
      "    });",
      "    draw();",
      "    page.append(at);",
      "    marks.push(m);",
      "    sync();",
      "    at.focus();",
      "  }",
      "  document.querySelectorAll('[data-seam=page]').forEach(function(page){",
      "    page.addEventListener('click',function(e){",
      "      var r=page.getBoundingClientRect();",
      "      add(page,(e.clientX-r.left)/r.width,(e.clientY-r.top)/r.height);",
      "    });",
      "    page.addEventListener('keydown',function(e){",
      "      if(e.key==='Enter'&&e.target===page){e.preventDefault();add(page,0.5,0.5);}",
      "    });",
      "  });",
      "  if(finish)finish.addEventListener('click',function(){",
      "    finish.disabled=true;",
      "    say('Signing…');",
      "    postJson(o.post,{placements:marks.map(function(m){return {page:Number(m.page.dataset.value),x:m.x,y:m.y,w:m.w};})}).then(function(a){location.assign(a.next);}).catch(function(e){sync();say(e.message);});",
      "  });",
      "  sync();",
      "}",
      "document.querySelectorAll('[data-seam=place]').forEach(place);"
    ]
  )
end

@doc """
engine_seam: runs blue in the page: fetches the engine and the program's sources a mount names, runs the program with no import, and puts the section it renders in the mount and its receipt beside it.

    contains?(engine_seam, "WebAssembly.instantiate(got[0],{})") #=> true
"""
def engine_seam()
  unlines(
    [
      "function engine(at){",
      "  var o=JSON.parse(at.dataset.value);",
      "  var receipt=document.querySelector('[data-seam=receipt]');",
      "  function done(state,a){",
      "    if(receipt&&a&&a.receipt)receipt.textContent=a.receipt;",
      "    at.setAttribute('data-state',state);",
      "  }",
      "  function got(r){if(!r.ok)throw new Error(r.url+' '+r.status);return r;}",
      "  Promise.all([",
      "    fetch(o.wasm).then(got).then(function(r){return r.arrayBuffer();}),",
      "    fetch(o.bundle).then(got).then(function(r){return r.text();})",
      "  ]).then(function(got){",
      "    return WebAssembly.instantiate(got[0],{}).then(function(m){",
      "      var ex=m.instance.exports;",
      "      var src=new TextEncoder().encode(got[1]);",
      "      var ptr=ex.alloc(src.length);",
      "      new Uint8Array(ex.memory.buffer,ptr,src.length).set(src);",
      "      var n=ex.blue_run_bundle(ptr,src.length);",
      "      ex.dealloc(ptr,src.length);",
      "      var out=ex.alloc(n);",
      "      ex.blue_last_answer(out);",
      "      var a=JSON.parse(new TextDecoder().decode(new Uint8Array(ex.memory.buffer,out,n)));",
      "      ex.dealloc(out,n);",
      "      if(a.state==='ran'){",
      "        var doc=new DOMParser().parseFromString(a.value,'text/html');",
      "        at.replaceChildren.apply(at,Array.prototype.slice.call(doc.body.childNodes));",
      "      }else{",
      "        at.textContent=a.error;",
      "      }",
      "      done(a.state,a);",
      "    });",
      "  }).catch(function(e){at.textContent=String(e&&e.message||e);done('failed',null);});",
      "}",
      "document.querySelectorAll('[data-seam=engine]').forEach(engine);"
    ]
  )
end

@doc """
door_seam: what the passkey and the devices seams share: asking a door for its options, answering with a passkey, and telling the passkey's keeper which ones are still good. Every value a device makes crosses as hex; the options come from the server and are only decoded here.

    contains?(door_seam, "signalAllAcceptedCredentials") #=> true
"""
def door_seam()
  unlines(
    [
      "function door(base){",
      "  function hex(v){return Array.from(new Uint8Array(v),function(x){return x.toString(16).padStart(2,'0');}).join('');}",
      "  function raw(t){return Uint8Array.from(atob(t.replace(/-/g,'+').replace(/_/g,'/')),function(c){return c.charCodeAt(0);});}",
      "  function named(list){return (list||[]).map(function(k){return {type:k.type,id:raw(k.id)};});}",
      "  function said(r){return r.json().then(function(v){if(!r.ok){var e=new Error(v.refused);e.why=v.refused;throw e;}return v;});}",
      "  function post(w,v){return fetch(base+'/'+w,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(v||{})}).then(said);}",
      "  function get(w){return fetch(base+'/'+w,{cache:'no-store'}).then(said);}",
      "  function enter(){",
      "    return post('ask').then(function(q){",
      "      return navigator.credentials.get({publicKey:Object.assign({},q.options,{challenge:raw(q.options.challenge)})});",
      "    }).then(function(k){",
      "      return post('enter',{id:hex(k.rawId),said:hex(k.response.clientDataJSON),device:hex(k.response.authenticatorData),signature:hex(k.response.signature)});",
      "    });",
      "  }",
      "  function join(code,name){",
      "    return post('ask',{code:code,name:name}).then(function(q){",
      "      var o=q.options;",
      "      return navigator.credentials.create({publicKey:Object.assign({},o,{challenge:raw(o.challenge),user:Object.assign({},o.user,{id:raw(o.user.id)}),excludeCredentials:named(o.excludeCredentials)})});",
      "    }).then(function(k){",
      "      return post('join',{code:code,name:name,id:hex(k.rawId),said:hex(k.response.clientDataJSON),device:hex(k.response.getAuthenticatorData())});",
      "    });",
      "  }",
      "  function kept(v){",
      "    var P=window.PublicKeyCredential;",
      "    if(!P||!P.signalAllAcceptedCredentials)return Promise.resolve();",
      "    return P.signalAllAcceptedCredentials({rpId:location.hostname,userId:v.user,allAcceptedCredentialIds:v.keys}).catch(function(){});",
      "  }",
      "  function sure(does){return does().catch(function(e){if(e.why!=='stale')throw e;return enter().then(does);});}",
      "  return {post:post,get:get,enter:enter,join:join,kept:kept,sure:sure};",
      "}"
    ]
  )
end

@doc """
passkey_seam: enters with a passkey, or makes one when the address carries a code after `#code=`. Its value names the `base` the door answers under and what to say when it is `refused`, when a code is `spent` and when a letter was asked for (`wrote`). In it, a `part` element is shown while a visitor may `enter` or `join`, and a `do` button does what its value says: `enter`, `join`, `mail` or `recover`. When the visitor is in, the page hears `entered`.

    contains?(passkey_seam, "location.hash") #=> true
"""
def passkey_seam()
  unlines(
    [
      "function passkey(m){",
      "  var d=JSON.parse(m.dataset.value),at=door(d.base),out=m.querySelector('[role=status]'),code=null;",
      "  function part(n){return m.querySelector('[data-seam=part][data-value='+n+']');}",
      "  function show(n){['enter','join'].forEach(function(p){part(p).hidden=p!==n;});}",
      "  function typed(n){var i=m.querySelector('input[name='+n+']');return i?i.value:'';}",
      "  function inside(){code=null;history.replaceState(null,'',location.pathname);show('enter');document.dispatchEvent(new Event('entered'));}",
      "  function came(c){",
      "    code=c;out.textContent='';",
      "    return at.post('ask',{code:c}).then(function(q){part('name').hidden=!q.wants_name;show('join');}).catch(function(){code=null;show('enter');out.textContent=d.spent;});",
      "  }",
      "  var does={",
      "    enter:function(){return at.enter().then(inside);},",
      "    join:function(){return at.join(code,typed('name')).then(inside);},",
      "    mail:function(){return at.post('mail',{mail:typed('mail')}).then(function(){out.textContent=d.wrote;});},",
      "    recover:function(){return at.post('recover',{backup:typed('backup')}).then(function(v){return came(v.code);});}",
      "  };",
      "  m.querySelectorAll('[data-seam=do]').forEach(function(b){",
      "    b.addEventListener('click',function(){",
      "      b.disabled=true;out.textContent='';",
      "      does[b.dataset.value]().catch(function(){out.textContent=d.refused;}).then(function(){b.disabled=false;});",
      "    });",
      "  });",
      "  function look(){var c=new URLSearchParams(location.hash.slice(1)).get('code');if(c)came(c);else if(!code)show('enter');}",
      "  addEventListener('hashchange',look);",
      "  look();",
      "}",
      "document.querySelectorAll('[data-seam=passkey]').forEach(passkey);"
    ]
  )
end

@doc """
devices_seam: the devices of a visitor who is in, each with a way to remove it, and the `do` buttons `invite`, `codes`, `leave` and `leave-all`. What needs a fresh proof asks the passkey again by itself. After a removal the keepers of passkeys that can hear it, 1Password among them, are told which are left. When the visitor is out, the page hears `left`.

    contains?(devices_seam, "'left'") #=> true
"""
def devices_seam()
  unlines(
    [
      "function devices(m){",
      "  var d=JSON.parse(m.dataset.value),at=door(d.base),out=m.querySelector('[role=status]'),list=m.querySelector('ul');",
      "  function el(n,t){var e=document.createElement(n);if(t)e.textContent=t;return e;}",
      "  function day(ms){return new Date(ms).toLocaleDateString();}",
      "  function lines(xs){out.replaceChildren.apply(out,xs.map(function(x){var c=el('code',x);c.style.display='block';return c;}));}",
      "  function wrong(e){out.textContent=e.why==='last'?d.last:d.refused;}",
      "  function row(k){",
      "    var li=el('li',[k.made,day(k.began),k.synced?d.copied:'',k.here?d.here:''].filter(Boolean).join(' \\u00b7 ')+' '),b=el('button',d.drop);",
      "    b.type='button';",
      "    b.addEventListener('click',function(){",
      "      b.disabled=true;out.textContent='';",
      "      at.sure(function(){return at.post('remove',{key:k.key});}).then(at.kept).then(shown).catch(wrong).then(function(){b.disabled=false;});",
      "    });",
      "    li.appendChild(b);",
      "    return li;",
      "  }",
      "  function shown(){return at.get('devices').then(function(v){list.replaceChildren.apply(list,v.devices.map(row));});}",
      "  function gone(){list.replaceChildren();out.textContent='';document.dispatchEvent(new Event('left'));}",
      "  var does={",
      "    invite:function(){return at.sure(function(){return at.post('invite');}).then(function(v){lines([v.link]);});},",
      "    codes:function(){return at.sure(function(){return at.post('codes');}).then(function(v){lines(v.codes);});},",
      "    leave:function(){return at.post('leave').then(gone);},",
      "    'leave-all':function(){return at.sure(function(){return at.post('leave-all');}).then(gone);}",
      "  };",
      "  m.querySelectorAll('[data-seam=do]').forEach(function(b){",
      "    b.addEventListener('click',function(){",
      "      b.disabled=true;out.textContent='';",
      "      does[b.dataset.value]().catch(wrong).then(function(){b.disabled=false;});",
      "    });",
      "  });",
      "  document.addEventListener('entered',function(){out.textContent='';shown().catch(gone);});",
      "  shown().catch(function(){});",
      "}",
      "document.querySelectorAll('[data-seam=devices]').forEach(devices);"
    ]
  )
end

@doc """
live_seam: keeps a mount filled from a stream of server-sent events, and empties it as soon as the stream is lost or refused. Its value names `inside`, which answers whether the visitor is in, and `source`, the first stream; a `view` button's value is another stream, and a `when` element is shown while the page is `open`, `locked` or `away`, as its value says. The browser keeps one number, how many times the page was opened, and sends it with the opening itself, so one that never arrived shows as a gap. A stream may hold an answer back for less than 15 seconds; past that the page is `away`, and it starts again from nothing.

    contains?(live_seam, "new EventSource(view)") #=> true
"""
def live_seam()
  unlines(
    [
      "function live(m){",
      "  var d=JSON.parse(m.dataset.value),src=null,late=null,view=d.source,turn=0;",
      "  function clear(){m.replaceChildren();}",
      "  function show(state){",
      "    if(state!=='open')clear();",
      "    document.querySelectorAll('[data-seam=when]').forEach(function(e){e.hidden=e.dataset.value!==state;});",
      "  }",
      "  function stop(){turn++;clearTimeout(late);late=null;if(src)src.close();src=null;}",
      "  function away(){show('away');}",
      "  function lost(){stop();away();var mine=turn;setTimeout(function(){if(mine===turn)start();},5000);}",
      "  function put(text){",
      "    var got=new DOMParser().parseFromString(text,'text/html');",
      "    m.replaceChildren.apply(m,Array.from(got.body.childNodes));",
      "  }",
      "  function listen(){",
      "    stop();",
      "    src=new EventSource(view);",
      "    src.onopen=function(){clearTimeout(late);late=null;show('open');};",
      "    src.addEventListener('next',function(e){put(JSON.parse(e.data).html);});",
      "    src.addEventListener('trouble',lost);",
      "    src.onerror=function(){",
      "      if(src&&src.readyState===2){stop();var mine=turn;setTimeout(function(){if(mine===turn)start();},1000);}",
      "      else if(!late)late=setTimeout(lost,15000);",
      "    };",
      "  }",
      "  function start(){",
      "    var mine=turn;",
      "    fetch(d.inside,{cache:'no-store'}).then(function(r){",
      "      if(mine!==turn)return;",
      "      if(r.status===401){stop();show('locked');}",
      "      else if(r.ok)listen();",
      "      else lost();",
      "    }).catch(function(){if(mine===turn)lost();});",
      "  }",
      "  function opening(){",
      "    var k='openings',n=Number(localStorage.getItem(k)||0)+1;",
      "    localStorage.setItem(k,String(n));",
      "    fetch(d.inside+'?opening='+n,{cache:'no-store'}).then(function(r){",
      "      if(r.status===401)localStorage.setItem(k,String(n-1));",
      "    }).catch(function(){}).then(start);",
      "  }",
      "  document.querySelectorAll('[data-seam=view]').forEach(function(b){",
      "    b.addEventListener('click',function(){",
      "      view=b.dataset.value;clear();",
      "      document.querySelectorAll('[data-seam=view]').forEach(function(o){if(o===b)o.setAttribute('aria-current','true');else o.removeAttribute('aria-current');});",
      "      stop();start();",
      "    });",
      "  });",
      "  document.addEventListener('entered',function(){stop();start();});",
      "  document.addEventListener('left',function(){stop();start();});",
      "  opening();",
      "}",
      "document.querySelectorAll('[data-seam=live]').forEach(live);"
    ]
  )
end

@doc """
rows: the closed table of browser code: each name with its text.

    first(first(rows)) #=> :install
"""
def rows()
  [
    [:install, install_seam],
    [:ink, ink_seam],
    [:upload, upload_seam],
    [:place, place_seam],
    [:engine, engine_seam],
    [:door, door_seam],
    [:passkey, passkey_seam],
    [:devices, devices_seam],
    [:live, live_seam]
  ]
end

@doc """
seam_names: The closed table of browser code, by name.

    seam_names #=> [:install, :ink, :upload, :place, :engine, :door, :passkey, :devices, :live]
"""
def seam_names()
  map(first, rows)
end

@doc """
seam: The browser code of one row of the table, refusing a name it does not hold.

    contains?(seam(:install), "serviceWorker") #=> true
"""
def seam(name)
  found = find_first((r) -> first(r) == name, rows)
  if found.nil?
    raise(:bad_option, "seam #{to_s(name)} is not in the table")
  end
  found[1]
end

@doc """
loader: The page's one script: the install row and the rows asked for, in table order. A row that speaks to a door brings the door with it.

    contains?(loader([:install]), "'use strict'") #=> true
    contains?(loader([:devices]), "function door(") #=> true
"""
def loader(names)
  speaks = any?((n) -> member?(n, %i[passkey devices]), names)
  all = if speaks and not member?(:door, names)
    cons(:door, names)
  else
    names
  end
  each_known = map(seam, all)
  join(append(["'use strict';"], each_known), line_break)
end

@doc """
background_of: a theme's background as hex.

    background_of(gamen::theme({background: "#2e3440"}, :dark)) #=> "#2e3440"
"""
def background_of(theme)
  hex(theme[:tokens][:background])
end

@doc """
manifest: A web app manifest as JSON text, its colours from the theme.

    contains?(manifest({name: "x", icons: []}, gamen::theme({background: "#2e3440"}, :dark)), "standalone") #=> true
"""
def manifest(spec, theme)
  checked(spec, %i[name short_name start icons])
  json_stringify(
    {
      "name" => spec[:name],
      "short_name" => spec[:short_name] or spec[:name],
      "start_url" => spec[:start] or "/",
      "scope" => "/",
      "display" => "standalone",
      "background_color" => background_of(theme),
      "theme_color" => background_of(theme),
      "icons" => map(
        fn(i)
          {
            "src" => i[:src],
            "sizes" => "#{to_s(i[:size])}x#{to_s(i[:size])}",
            "type" => "image/png",
            "purpose" => "any"
          }
        end,
        spec[:icons]
      )
    }
  )
end

@doc """
worker: The service worker's text. Pages come from the network and fall back to the offline page; the shell is cached by version; anything else, and every write, never touches the cache, so a document is not left behind in a browser.

    contains?(worker({version: "v", shell: [], offline: "/o"}), "shell-v") #=> true
"""
def worker(spec)
  checked(spec, %i[version shell offline])
  version = spec[:version]
  shell = json_stringify(spec[:shell])
  offline = json_stringify(spec[:offline])
  cache = json_stringify("shell-#{version}")
  unlines(
    [
      "'use strict';",
      "const CACHE=#{cache};",
      "const SHELL=#{shell};",
      "const OFFLINE=#{offline};",
      "self.addEventListener('install',function(e){",
      "  e.waitUntil(caches.open(CACHE).then(function(c){return c.addAll(SHELL);}).then(function(){return self.skipWaiting();}));",
      "});",
      "self.addEventListener('activate',function(e){",
      "  e.waitUntil(caches.keys().then(function(names){",
      "    return Promise.all(names.filter(function(n){return n!==CACHE;}).map(function(n){return caches.delete(n);}));",
      "  }).then(function(){return self.clients.claim();}));",
      "});",
      "self.addEventListener('fetch',function(e){",
      "  var r=e.request;",
      "  if(r.method!=='GET')return;",
      "  var u=new URL(r.url);",
      "  if(u.origin!==location.origin)return;",
      "  if(r.mode==='navigate'){",
      "    e.respondWith(fetch(r).catch(function(){return caches.match(OFFLINE);}));",
      "    return;",
      "  }",
      "  if(SHELL.indexOf(u.pathname)>=0){",
      "    e.respondWith(caches.match(u.pathname).then(function(hit){return hit||fetch(r);}));",
      "  }",
      "});"
    ]
  )
end

@doc """
page_policy: The page security policy an installable page needs on top of a base.

    contains?(page_policy("default-src 'none'"), "worker-src 'self'") #=> true
"""
def page_policy(base)
  "#{base}; script-src 'self'; connect-src 'self'; manifest-src 'self'; worker-src 'self'"
end

@doc """
engine_policy: The page security policy a page that runs the engine needs on top of a base: its own script, its own fetches, and wasm compiled from them.

    contains?(engine_policy("default-src 'none'"), "script-src 'self' 'wasm-unsafe-eval'") #=> true
    contains?(engine_policy("default-src 'none'"), "unsafe-inline") #=> false
"""
def engine_policy(base)
  "#{base}; script-src 'self' 'wasm-unsafe-eval'; connect-src 'self'"
end

@doc """
spec_fixture: a worker declaration for the tests.

    spec_fixture[:version] #=> "v1"
"""
def spec_fixture()
  {version: "v1", shell: %w[/app.js /offline], offline: "/offline"}
end

test "the table is closed: every row has code, an unknown one is refused alone"
  assert every?((n) -> length(seam(n)) > 0, seam_names)
  r = seam(:nope) rescue :refused
  assert r == :refused
  assert contains?(loader([:ink]), "getCoalescedEvents")
  assert contains?(loader([]), "getCoalescedEvents") == false
end

test "no row reaches for code from elsewhere or evaluates text"
  all = loader(seam_names)
  assert every?(
    (bad) -> contains?(all, bad) == false,
    [
      "eval(",
      "new Function",
      "innerHTML",
      "document.write",
      "importScripts",
      "http://",
      "https://"
    ]
  )
end

test "the engine row runs the program with no import and puts no text into the page as markup"
  e = seam(:engine)
  assert contains?(e, "WebAssembly.instantiate(got[0],{})")
  assert contains?(e, "blue_run_bundle")
  assert contains?(e, "parseFromString")
  assert contains?(loader([:engine]), "data-seam=engine")
  assert contains?(loader([]), "blue_run_bundle") == false
end

test "the worker never caches a write or an unlisted path, and names its version"
  w = worker(spec_fixture)
  assert contains?(w, "shell-v1")
  assert contains?(w, "if(r.method!=='GET')return")
  assert contains?(w, "cache.put") == false
  assert contains?(w, "[\"/app.js\",\"/offline\"]")
end

test "the manifest takes its colours from the theme, not from a literal"
  t = gamen::theme({background: "#2e3440"}, :dark)
  m = json_parse(manifest({name: "x", icons: [{src: "/i.png", size: 192}]}, t))
  assert json_get(m, :theme_color) == background_of(t)
  assert json_get(m, :display) == "standalone"
  assert json_get(m, :short_name) == "x"
  assert raised(() -> manifest({name: "x", icons: [], stray: 1}, t)) != nil
end

test "a passkey is asked for as the server says, and a code is only ever read from the address"
  p = seam(:passkey)
  d = seam(:door)
  assert contains?(d, "Object.assign({},q.options")
  assert contains?(d, "location.hash") == false
  assert contains?(p, "location.hash")
  assert contains?(p, "history.replaceState")
  map(
    (s) -> assert contains?(seam(s), "localStorage") == false,
    %i[door passkey devices]
  )
end

test "what a page is told is shown as text, and never read as a page"
  map(
    (s) -> assert contains?(seam(s), "innerHTML") == false,
    %i[door passkey devices]
  )
end

test "a door is brought once, before what speaks to it"
  text = loader(%i[install passkey devices])
  assert size(split(text, "function door(")) == 2
  assert contains?(split(text, "function door(")[0], "function passkey(") ==
    false
end

test "a live mount keeps nothing but the number of its openings"
  l = seam(:live)
  assert size(split(l, "localStorage.setItem(k,")) == 3
  assert size(split(l, "localStorage.")) == 4
  assert contains?(l, "if(state!=='open')clear()")
  assert contains?(l, "sessionStorage") == false
  assert contains?(l, "addEventListener('trouble',lost)")
  assert contains?(l, "function lost(){stop();away();")
  assert contains?(l, "caches") == false
end
