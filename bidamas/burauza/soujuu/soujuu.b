@moduledoc """
burauza/soujuu (操縦, at the controls) — a real browser, driven: started with nobody in it, told where to go, asked what it shows, and closed.

It is for a test that needs the page as a person's browser runs it. `started`
opens one on a directory of its own and answers its `tab`; `go` opens an
address; `settles` waits for what the page is to show, and says what it showed
instead; `device` gives the browser something that keeps passkeys, so a sign-in
can be walked with nobody at the machine. Everything else a browser can be told
is `told`, in the words of the Chrome DevTools Protocol.

    framed([129, 2, 104, 105]) #=> ["hi", []]
"""

use("baito", %i[bytes_int int_bytes])
use("eigyou/tsuushin", %i[ws_frame ws_upgrade_ok])
use("jisho", [:merge])
use("kyohi", [:raised])
use("moji", %i[lines trim])
use("retsu", %i[first is_empty size])

def flags(dir)
  [
    "--headless=new",
    "--remote-debugging-port=0",
    "--user-data-dir=#{dir}",
    "--no-first-run",
    "--no-default-browser-check",
    "--disable-gpu",
    "--disable-dev-shm-usage"
  ]
end

def tries(ms)
  ms / 5
end

@doc """
waited: what `f` answers once it answers something, asked again every five milliseconds, and nil when `ms` pass first. Whatever else the program does has its turn in between.

    waited(() -> 3, 10) #=> 3
    waited(() -> nil, 5) #=> nil
"""
def waited(f, ms)
  again(f, tries(ms))
end

def again(f, left)
  out = f()
  if not out.nil? or left <= 0
    out
  else
    sleep_ms(4)
    sleep_for(1)
    again(f, left - 1)
  end
end

@doc """
framed: the first whole message in the bytes a browser sent, as its text and the bytes after it, or nil while part of it is still on the way. A message that is not text reads as "".

    framed([129, 2, 104]) #=> nil
    framed([137, 0, 129, 1, 97]) #=> ["", [129, 1, 97]]
"""
def framed(bytes)
  have = size(bytes)
  if have >= 2
    short = bytes[1] % 128
    head = if short == 127
      10
    elsif short == 126
      4
    else
      2
    end
    if have >= head
      long = if head == 2
        short
      else
        bytes_int(bytes, 2, head - 2, :big)
      end
      if have >= head + long
        body = take(long, drop(head, bytes))
        text = if bytes[0] % 16 == 1
          bytes_text(body)
        else
          ""
        end
        [text, drop(head + long, bytes)]
      end
    end
  end
end

def crlf()
  unlines(["\r"])
end

def asking(path)
  join(
    [
      "GET #{path} HTTP/1.1",
      "Host: localhost",
      "Upgrade: websocket",
      "Connection: Upgrade",
      "Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==",
      "Sec-WebSocket-Version: 13",
      "",
      ""
    ],
    crlf
  )
end

def more_of(t)
  got = tcp_read(t[:conn], 65536)
  if got.nil?
    raise(:closed, "the browser went away")
  elsif not is_empty(got)
    cell_put(t[:held], append(cell_get(t[:held]), got))
    true
  end
end

def head_read(t)
  more_of(t)
  held = bytes_text(cell_get(t[:held]))
  if contains?(held, "#{crlf}#{crlf}")
    held
  end
end

@doc """
patience: how long, in milliseconds, a browser may take to `start`, to take a `line`, to `answer`, and to `show` what is waited for. A tab carries its own under `patience`.

    patience[:show] #=> 5000
"""
def patience()
  {start: 60000, line: 5000, answer: 20000, show: 5000}
end

@doc """
opened: a line to a browser, by the address and the path it gives.
"""
def opened(address, path)
  t = {
    conn: tcp_connect(address, 5000),
    next: cell(0),
    held: cell([]),
    tab: {},
    patience:
  }
  tcp_write(t[:conn], asking(path))
  head = waited(() -> head_read(t), t[:patience][:line])
  if head.nil? or not ws_upgrade_ok(head)
    raise(:handshake_failed, "the browser did not take the line")
  end
  at = size(text_bytes(first(split(head, "#{crlf}#{crlf}")))) + 4
  cell_put(t[:held], drop(at, cell_get(t[:held])))
  t
end

def message(t)
  got = framed(cell_get(t[:held]))
  if got.nil?
    more_of(t)
    nil
  else
    cell_put(t[:held], got[1])
    got[0]
  end
end

def answer_to(t, n)
  said = message(t)
  if not said.nil? and said != ""
    m = json_read(said)
    if m["id"] == n
      m
    else
      answer_to(t, n)
    end
  end
end

@doc """
told: what the browser answers when it is told to do something, by the protocol's own `method` and `params`. What it refuses is raised in its own words.
"""
def told(t, method, params)
  n = cell_get(t[:next]) + 1
  cell_put(t[:next], n)
  tcp_write(
    t[:conn],
    ws_frame(
      json_stringify(merge({id: n, method:, params:}, t[:tab])),
      [1, 2, 3, 4]
    )
  )
  m = waited(() -> answer_to(t, n), t[:patience][:answer])
  if m.nil?
    raise(:timeout, "the browser did not answer #{method}")
  elsif has?(m, "error")
    raise(:refused, "#{method}: #{m["error"]["message"]}")
  end
  m["result"]
end

@doc """
shows: what a line of JavaScript answers in the page, a promise waited for. What it throws is raised.
"""
def shows(t, script)
  out = told(
    t,
    "Runtime.evaluate",
    {
      expression: script,
      awaitPromise: true,
      returnByValue: true,
      userGesture: true
    }
  )
  if has?(out, "exceptionDetails")
    e = out["exceptionDetails"]
    raise(:script, (e["exception"] or {})["description"] or e["text"])
  end
  out["result"]["value"]
end

@doc """
settles: whether the page comes to show what is `wanted`, asked again until it does. What it showed last is raised when it never does.
"""
def settles(t, script, wanted)
  last = cell(nil)
  same = fn()
    cell_put(last, shows(t, script))
    if cell_get(last) == wanted
      true
    end
  end
  if waited(same, t[:patience][:show]).nil?
    raise(
      :not_shown,
      "#{script} is #{json_stringify(cell_get(last))}, not #{json_stringify(wanted)}"
    )
  end
  true
end

@doc """
go: opens an address as a visit of its own, and waits until the page is whole. An address nobody answers at is raised, never shown.
"""
def go(t, address)
  told(t, "Page.navigate", {url: "about:blank"})
  settles(t, "location.href", "about:blank")
  went = told(t, "Page.navigate", {url: address})
  if has?(went, "errorText")
    raise(:not_reached, "#{address}: #{went["errorText"]}")
  end
  settles(t, "location.href!=='about:blank'&&document.readyState", "complete")
end

@doc """
device: gives the tab something that keeps passkeys and checks its holder by itself, and answers its name. `told` with the protocol's `WebAuthn` words changes it.
"""
def device(t)
  told(t, "WebAuthn.enable", {})
  options = {
    protocol: "ctap2",
    transport: "internal",
    hasResidentKey: true,
    hasUserVerification: true,
    isUserVerified: true,
    automaticPresenceSimulation: true
  }
  told(t, "WebAuthn.addVirtualAuthenticator", {options:})["authenticatorId"]
end

def door_of(dir)
  path = path_join(dir, "DevToolsActivePort")
  if path_exists(path)
    said = lines(read_file(path))
    if size(said) >= 2 and said[1] != ""
      ["127.0.0.1:#{said[0]}", said[1]]
    end
  end
end

def page_of(t)
  all = told(t, "Target.getTargets", {})["targetInfos"]
  pages = filter((p) -> p["type"] == "page", all)
  if not is_empty(pages)
    first(pages)["targetId"]
  end
end

@doc """
beside: a program started beside this one, as its words, with `env` added to what it is told and all it says put in the file `log`. Answers its number, for `kill`.
"""
def beside(words, env, log)
  line = "log=$1; shift; \"$@\" >\"$log\" 2>&1 & echo $!"
  trim(exec_with_env(env, *append(["sh", "-c", line, "sh", log], words)).stdout)
end

@doc """
letters: where a machine that says nothing of its fonts is to look for them, as fontconfig reads it: the fonts under each of `shared`, the machine's shared directories parted by colons. A browser with no font at all ends when a page has words on it.

    contains?(letters("/a:/b", "/t"), "<dir>/b/fonts</dir>") #=> true
"""
def letters(shared, dir)
  place = (d) -> "<dir>#{replace(d, "&", "&amp;")}/fonts</dir>"
  dirs = map(place, filter((d) -> d != "", split(shared, ":")))
  unlines(
    append(
      ["<fontconfig>"],
      dirs,
      ["<cachedir>#{dir}/fonts</cachedir>", "</fontconfig>"]
    )
  )
end

@doc """
fonts_of: what a browser on `dir` is told of the fonts: nothing where the machine has said it itself, in the file `said`.
"""
def fonts_of(dir, said, shared)
  if path_exists(said)
    []
  else
    path = path_join(dir, "fonts.conf")
    write_file(path, letters(shared, dir))
    [["FONTCONFIG_FILE", path]]
  end
end

@doc """
started: a browser of its own on `dir`, which it fills, and its one tab. `program` is the browser's command and what else it is to be told, such as `--no-sandbox` where the machine already confines it. `may_take` changes the `patience` it is given.
"""
def started(program, dir, may_take)
  waits = merge(patience, may_take)
  mkdir_p(dir)
  log = path_join(dir, "browser.log")
  fonts = fonts_of(
    dir,
    getenv("FONTCONFIG_FILE", "/etc/fonts/fonts.conf"),
    getenv("XDG_DATA_DIRS", "/usr/share")
  )
  pid = beside(
    append(program, flags(dir), ["about:blank"]),
    cons(["HOME", dir], fonts),
    log
  )
  door = waited(() -> door_of(dir), waits[:start])
  if door.nil?
    raise(:not_started, "the browser did not start: #{read_file(log)}")
  end
  t = opened(door[0], door[1])
  target = waited(() -> page_of(t), waits[:answer])
  held = told(t, "Target.attachToTarget", {targetId: target, flatten: true})
  tab = merge(t, {pid:, patience: waits, tab: {sessionId: held["sessionId"]}})
  told(tab, "Page.enable", {})
  told(tab, "Emulation.setFocusEmulationEnabled", {enabled: true})
  tab
end

@doc """
closed: ends a browser that was started.
"""
def closed(t)
  tcp_close(t[:conn])
  exec_capture("kill", t[:pid])
  nil
end

def line_of(text)
  body = text_bytes(text)
  n = size(body)
  if n < 126
    append([129, n], body)
  else
    append([129, 126], int_bytes(n, 2, :big), body)
  end
end

def asked_for(wire)
  got = waited(
    fn()
      bytes = tcp_read(wire, 65536)
      if bytes.nil?
        []
      elsif not is_empty(bytes)
        bytes
      end
    end,
    2000
  )
  got or []
end

def playing(wire, answers)
  if is_empty(answers)
    asked_for(wire)
    tcp_close(wire)
  else
    asked_for(wire)
    map((b) -> tcp_write(wire, b), first(answers))
    playing(wire, drop(1, answers))
  end
end

def hello()
  text_bytes(
    "HTTP/1.1 101 Switching Protocols#{crlf}Upgrade: websocket#{crlf}#{crlf}"
  )
end

def a_browser(answers)
  me = self
  spawn(
    fn()
      l = tcp_listen("127.0.0.1:0")
      send(me, [:port, tcp_port(l)])
      wire = waited(() -> tcp_accept(l), 2000)
      playing(wire, answers)
    end
  )
  receive(%i[port _], 2000)[1]
end

def a_tab(answers)
  opened("127.0.0.1:#{a_browser(cons([hello], answers))}", "/devtools/page/1")
end

def answers_with(n, result)
  [line_of(json_stringify({id: n, result:}))]
end

test "a message is read when it is whole, whatever its length"
  long = join(map((_i) -> "x", range(300)), "")
  whole = line_of(long)
  assert framed(whole) == [long, []]
  assert framed(take(200, whole)).nil?
  assert framed(append(line_of("a"), line_of("b"))) == ["a", line_of("b")]
  huge = append([129, 127, 0, 0, 0, 0, 0, 0, 0, 2], text_bytes("ok"))
  assert framed(huge) == ["ok", []]
  assert framed([129]).nil?
  assert framed([129, 126]).nil?
  assert framed([137, 1, 0, 129, 1, 97]) == ["", [129, 1, 97]]
end

test "a browser is told a thing, and its answer is found among what else it says", {
  kind: :integration,
  allow: %i[clock network process]
}
  said = line_of("{\"id\":1,\"result\":{\"result\":{\"value\":7}}}")
  t = a_tab(
    [
      [line_of("{\"method\":\"Page.loaded\"}"), take(9, said), drop(9, said)],
      [line_of("{\"id\":2,\"error\":{\"message\":\"no such thing\"}}")],
      [
        line_of("{\"id\":3,\"result\":{\"result\":{},\"exceptionDetails\":{\"text\":\"Uncaught\"}}}")
      ]
    ]
  )
  assert shows(t, "3+4") == 7
  assert raised(() -> told(t, "Page.none", {})) == :refused
  assert raised(() -> shows(t, "throw 1")) == :script
  assert raised(() -> told(t, "Page.enable", {})) == :closed
end

test "what is waited for is given its time and no more", {
  kind: :integration,
  allow: [:clock]
}
  n = cell(0)
  third = fn()
    cell_put(n, cell_get(n) + 1)
    if cell_get(n) == 3
      :there
    end
  end
  assert waited(third, 1000) == :there
  assert waited(() -> nil, 10).nil?
end

test "a browser is started on a directory of its own, and its one tab is found and closed", {
  kind: :integration,
  allow: %i[clock environment filesystem network process]
}
  dir = temp_dir("browser")
  port = a_browser(
    [
      [hello],
      answers_with(
        1,
        {targetInfos: [{type: "other"}, {type: "page", targetId: "T"}]}
      ),
      answers_with(2, {sessionId: "S"}),
      answers_with(3, {}),
      answers_with(4, {}),
      answers_with(5, {}),
      answers_with(6, {authenticatorId: "A"})
    ]
  )
  says = "printf '%s\\n/devtools/browser/x\\n' #{port} >\"$HOME/DevToolsActivePort\""
  assert door_of(dir).nil?
  write_file(path_join(dir, "DevToolsActivePort"), unlines(["1"]))
  assert door_of(dir).nil?
  t = started(["sh", "-c", says], dir, {})
  assert t[:tab] == {sessionId: "S"}
  assert device(t) == "A"
  assert closed(t).nil?
end

test "a machine that says nothing of its fonts is told where they are, and one that does is left alone", {
  kind: :integration,
  allow: [:filesystem]
}
  dir = temp_dir("fonts")
  said = path_join(dir, "said.conf")
  told_of = fonts_of(dir, said, "/a&b::/c")
  assert map(first, told_of) == ["FONTCONFIG_FILE"]
  file = read_file(first(told_of)[1])
  assert file == letters("/a&b::/c", dir)
  assert contains?(file, "<dir>/a&amp;b/fonts</dir>")
  assert not contains?(file, "<dir>/fonts</dir>")
  write_file(said, "")
  assert fonts_of(dir, said, "/c") == []
end

test "a page is waited for, and what it showed instead is said", {
  kind: :integration,
  allow: %i[clock network process]
}
  value = (n, v) -> answers_with(n, {result: {value: v}})
  t = a_tab(
    [
      answers_with(1, {}),
      value(2, "about:blank"),
      answers_with(3, {}),
      value(4, "loading"),
      value(5, "complete"),
      answers_with(6, {}),
      value(7, "about:blank"),
      answers_with(8, {errorText: "net::ERR_CONNECTION_REFUSED"})
    ]
  )
  assert go(t, "http://h/")
  assert raised(() -> go(t, "http://h/")) == :not_reached
  assert raised(() -> settles(a_tab([value(1, 1)]), "1", 2)) == :closed
end

test "the stand-in for a browser these tests speak to says its lines and closes", {
  kind: :integration,
  allow: %i[clock network process]
}
  l = tcp_listen("127.0.0.1:0")
  conn = tcp_connect("127.0.0.1:#{tcp_port(l)}", 2000)
  tcp_write(conn, text_bytes("asked"))
  playing(waited(() -> tcp_accept(l), 2000), [[text_bytes("told")]])
  net_wait([[conn, :read]], 2000)
  assert bytes_text(tcp_read(conn, 100)) == "told"
end

test "a browser that does not start, take the line, answer or show the thing is given its time and no more", {
  kind: :integration,
  allow: %i[clock environment filesystem network process]
}
  dir = temp_dir("browser")
  assert raised(() -> started(["true"], dir, {start: 10})) == :not_started
  no = [text_bytes("HTTP/1.1 400 Bad Request#{crlf}#{crlf}")]
  assert raised(() -> opened("127.0.0.1:#{a_browser([no])}", "/")) ==
    :handshake_failed
  hurried = fn(answers)
    merge(a_tab(answers), {patience: {line: 10, answer: 1000, show: 5}})
  end
  value = (n) -> answers_with(n, {result: {value: 1}})
  slow = hurried([value(1), value(2), value(3)])
  assert raised(() -> settles(slow, "1", 2)) == :not_shown
  assert page_of(hurried([answers_with(1, {targetInfos: []})])).nil?
  silent = merge(a_tab([[line_of("{\"id\":9}")], []]), {patience: {answer: 10}})
  assert raised(() -> told(silent, "Page.enable", {})) == :timeout
end
