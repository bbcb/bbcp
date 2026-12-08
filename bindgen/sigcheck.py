#
# sigcheck: compare the signatures of the external procedures of a module
# with the C prototypes.
#
# The C prototypes come from the C compiler:
#	gcc: -aux-info (the prototypes of all functions in the headers)
#	clang: -Xclang -ast-dump (FunctionDecl lines)
# The headers are the headers of the directives of the module and the
# headers of the option siginc= of @@setup@@.
#
# For each procedure, the check compares the number of parameters, and the
# size and kind (integer, real, pointer) of each parameter and of the result.
# A difference gives a warning.

from __future__ import annotations

import os
import re
import subprocess

import bindgen as bg

def compiler_kind (cc: str) -> str:
	try:
		o = subprocess.run([cc, '--version'], capture_output=True, text=True).stdout
	except OSError:
		return ''
	if 'clang' in o:
		return 'clang'
	if 'Free Software Foundation' in o or 'gcc' in o.lower():
		return 'gcc'
	return ''

def split_top (s: str) -> list[str]:
	# split at the commas that are not in parentheses or brackets
	r, depth, cur = [], 0, []
	for c in s:
		if c in '([':
			depth += 1
		elif c in ')]':
			depth -= 1
		if c == ',' and depth == 0:
			r.append(''.join(cur).strip())
			cur = []
		else:
			cur.append(c)
	if ''.join(cur).strip():
		r.append(''.join(cur).strip())
	return r

def split_function_type (s: str) -> tuple[str, list[str]] | None:
	# "int (const char *, int, ...)" -> ("int", ["const char *", "int", "..."])
	s = s.strip()
	if not s.endswith(')'):
		return None
	depth = 0
	for i in range(len(s) - 1, -1, -1):
		if s[i] == ')':
			depth += 1
		elif s[i] == '(':
			depth -= 1
			if depth == 0:
				ret = s[:i].strip()
				params = split_top(s[i + 1:-1])
				if '(' in ret:
					return None	# returns a function pointer
				if params == ['void']:
					params = []
				return ret, params
	return None

def prototypes (pr: bg.Prober, env: bg.Env, names: set[str]) -> dict[str, tuple[str, list[str]]]:
	kind = compiler_kind(pr.cc)
	src = os.path.join(pr.tmp, 'sig.c')
	with open(src, 'w') as fh:
		fh.write(pr.head(env))
	res: dict[str, tuple[str, list[str]]] = {}
	if kind == 'gcc':
		aux = os.path.join(pr.tmp, 'sig.aux')
		subprocess.run([pr.cc, '-w', *pr.flags(env), f'-aux-info', aux, '-c', src, '-o', os.devnull],
			capture_output=True, text=True)
		if not os.path.exists(aux):
			return res
		for line in open(aux, encoding='utf-8', errors='replace'):
			m = re.match(r'^/\*.*?\*/\s*(?:extern\s+|static\s+)?(.*?)\s*;\s*$', line)
			if m is None:
				continue
			decl = m.group(1)
			# "ret name (params)": the name is before the last parameter list
			f = split_function_type(decl)
			if f is None:
				continue
			ret, params = f
			mm = re.match(r'^(.*?)\b([A-Za-z_]\w*)$', ret)
			if mm is None or mm.group(2) not in names:
				continue
			res[mm.group(2)] = (mm.group(1).strip(), params)
	elif kind == 'clang':
		o = subprocess.run([pr.cc, '-w', *pr.flags(env), '-fsyntax-only', '-Xclang', '-ast-dump', src],
			capture_output=True, text=True).stdout
		for m in re.finditer(r"FunctionDecl 0x[0-9a-f]+ (?:parent 0x[0-9a-f]+ )?(?:prev 0x[0-9a-f]+ )?<[^>]*> \S+ (?:(?:used|referenced|implicit|invalid) )*([A-Za-z_]\w*) '([^']*)'", o):
			if m.group(1) in names and m.group(1) not in res:
				# 'void (int) __attribute__((noreturn))'
				f = split_function_type(re.sub(r'\s*__attribute__\(\(.*\)\)\s*$', '', m.group(2)))
				if f is not None:
					res[m.group(1)] = f
	return res


def c_class (t: str, ps: int, info: dict[str, tuple[int, int]]) -> tuple[str, int] | None:
	# (kind, size) of a C parameter type: kind is ptr, int, float or rec
	t = t.strip()
	if '*' in t or '[' in t:
		return ('ptr', ps)
	if t not in info:
		return None
	size, cls = info[t]
	if cls == 5:
		return ('ptr', size)
	if cls == 8:
		return ('float', size)
	if cls in (12, 13):
		return ('rec', size)
	return ('int', size)

def ob_class (ts: bg.TypeSpace, mod: bg.Module, p: bg.Param) -> list[tuple[str, int, str]]:
	# (kind, size, note) of each argument word of an Oberon parameter group
	ps = ts.ptrsize
	t = p.typ
	r = ts_resolve(mod, t)
	if p.mode in ('VAR', 'IN', 'OUT'):
		if isinstance(r, bg.TArray) and not r.lens and r.flag != 'untagged':
			return [('ptr', ps, ''), ('int', ps, 'length of a tagged open array')]
		if isinstance(r, bg.TRecord) and r.flag is None:
			return [('ptr', ps, ''), ('ptr', ps, 'type tag of a tagged record')]
		return [('ptr', ps, '')]
	if isinstance(r, bg.TArray) and not r.lens:
		return [('ptr', ps, '')]
	info = ts.info(mod, t)
	kind = {'float': 'float', 'ptr': 'ptr', 'rec': 'rec', 'arr': 'rec'}.get(info.kind, 'int')
	return [(kind, info.size, '')]

def ts_resolve (mod: bg.Module, t: object) -> object:
	n = 0
	while isinstance(t, bg.TName) and t.mod is None and t.name in mod.types and n < 20:
		t = mod.types[t.name].val
		n += 1
	return t

def type_name (t: object) -> str:
	return bg.type_text(t)

def compatible (o: tuple[str, int], c: tuple[str, int], ps: int, result: bool) -> str | None:
	# returns the reason of a difference, or None
	ok, os_ = o
	ck, cs = c
	word = lambda k, s: k == 'ptr' or (k == 'int' and s == ps)
	if (ok == 'float') != (ck == 'float'):
		return 'real and integer'
	if ok == 'float':
		return None if os_ == cs else 'size'
	if ok == 'rec' or ck == 'rec':
		return None if os_ == cs else 'size'
	if word(ok, os_) and word(ck, cs):
		return None
	if result:
		# a smaller Oberon result is a truncation of the C result
		return None if os_ <= max(cs, 4) else 'size'
	# integer arguments use words of at least 4 bytes
	if max(os_, 4) == max(cs, 4):
		return None if os_ >= cs or os_ == 4 else 'narrow'
	return 'size'

def check (pr: bg.Prober, conf: bg.Conf, target: bg.Target, mod: bg.Module, gen: bg.ModuleGen) -> list[str]:
	syms = [(n, c) for n, c in bg.proc_symbols(mod)]
	if not syms:
		return []
	ts: bg.TypeSpace = gen.typespace
	ps = target.ptrsize
	# environment: the headers of all directives (without asm/ headers)
	text = bg.expand(bg.Ctx(conf, target), gen.path)
	_, dirs = bg.extract_directives(text, gen.where)
	incs: list[str] = []
	defs: list[str] = []
	pkgs: list[str] = []
	aliases: list[str] = []
	for d in dirs:
		for k, lst in (('inc', incs), ('siginc', incs), ('def', defs), ('pkg', pkgs), ('sigalias', aliases)):
			for v in bg.opt_list(d.opts, k):
				if v not in lst and not v.startswith('asm/'):
					lst.append(v)
	env = bg.Env(tuple(incs), tuple(defs), tuple(pkgs))
	if not incs:
		return []
	# the C name of the prototype: sigalias=symbol:name, or a macro that is
	# the name of a function (FreeBSD: #define inet_addr __inet_addr)
	pname: dict[str, str] = {}
	for a in aliases:
		k, _, v = a.partition(':')
		if v:
			pname[k] = v
	macros = pr.macros(env)
	for _, c in syms:
		if c not in pname and bg._ident_re.match(macros.get(c, '')):
			pname[c] = macros[c]
	# NetBSD: a new version of a function has the name __<name><version>
	# (__stat50); the prototype has the name <name>
	for _, c in syms:
		m = re.match(r'^__([A-Za-z]\w*?)\d+$', c)
		if c not in pname and m:
			pname[c] = m.group(1)
	protos = prototypes(pr, env, {pname.get(c, c) for _, c in syms} | {c for _, c in syms})
	if not protos:
		return [f"{mod.name}: no C prototypes found (C compiler: {pr.cc}): signature check skipped"]
	# sizes and classes of the C parameter types
	ctypes = set()
	for ret, params in protos.values():
		for t in [ret] + params:
			t = t.strip()
			if t and t not in ('void', '...') and '*' not in t and '[' not in t:
				ctypes.add(t)
	req = bg.Requests()
	ids = {}
	for t in sorted(ctypes):
		ids[t] = (req.add(env, 'S', t), req.add(env, 'A', f'__builtin_classify_type(*({t} *)0)'))
	req.run(pr)
	info = {t: (req.res[a], req.res[b]) for t, (a, b) in ids.items() if a in req.res and b in req.res}
	warns: list[str] = []
	missing: list[str] = []
	for d in mod.decls:
		if d.kind != 'proc':
			continue
		p: bg.ProcDecl = d.val
		cname = p.strings[-1] if p.strings else d.name
		if cname not in protos:
			cname = pname.get(cname, cname)
		if cname not in protos:
			if cname not in pr.function_macros(env):
				missing.append(d.name)
			continue
		cret, cparams = protos[cname]
		var = '...' in cparams
		cfix = [x for x in cparams if x != '...']
		try:
			words: list[tuple[str, int, str, str]] = []
			for prm in p.params:
				for n in prm.names:
					for k, s, note in ob_class(ts, mod, prm):
						words.append((k, s, note, n))
		except bg.BindgenError:
			continue
		where = f"{mod.name}.{d.name}"
		for k, s, note, n in words:
			if note:
				warns.append(f"{where}: parameter {n}: {note} is passed too")
		if (len(words) != len(cfix) and not var) or len(words) < len(cfix):
			warns.append(f"{where}: {len(words)} argument words, C {cname} has {len(cfix)} parameters{' and ...' if var else ''}")
			continue
		for i, cp in enumerate(cfix):
			k, s, note, n = words[i]
			cc = c_class(cp, ps, info)
			if cc is None:
				continue
			why = compatible((k, s), cc, ps, False)
			if why is not None and why != 'narrow':
				warns.append(f"{where}: parameter {n}: Oberon {k} {s} bytes, C '{cp}' {cc[0]} {cc[1]} bytes ({why})")
		# result
		if p.result is not None:
			if cret == 'void':
				warns.append(f"{where}: Oberon has a result, C {cname} returns void")
			else:
				try:
					oi = ts.info(mod, p.result)
				except bg.BindgenError:
					continue
				ok = {'float': 'float', 'ptr': 'ptr', 'rec': 'rec', 'arr': 'rec'}.get(oi.kind, 'int')
				cc = c_class(cret, ps, info)
				if cc is not None:
					why = compatible((ok, oi.size), cc, ps, True)
					if why is not None:
						warns.append(f"{where}: result: Oberon {ok} {oi.size} bytes, C '{cret}' {cc[0]} {cc[1]} bytes ({why})")
	if missing:
		warns.append(f"{mod.name}: no C prototype for: {', '.join(missing)}")
	return warns
