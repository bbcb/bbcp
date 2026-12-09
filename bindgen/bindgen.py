#! /usr/bin/env python3
#
# bindgen: make BlackBox interface modules (bindings) for Unix-like
# operating systems (GNU/Linux, FreeBSD, OpenBSD, NetBSD).
#
# Each module has one template (mod/<Module>.t) for all operating systems.
# The tool reads the facts that change between operating systems and
# machines (values of constants, sizes of types, layouts of records) from
# the C headers of the host. It must run on the target operating system.
#
# See README.md for the template language.
#
# Python 3.10 or later, standard library only.

from __future__ import annotations

from dataclasses import dataclass, field
import argparse
import os
import platform
import re
import shutil
import subprocess
import sys
import tempfile

import txt2odc

HERE = os.path.dirname(os.path.abspath(__file__))
MOD_DIR = os.path.join(HERE, 'mod')
OS_DIR = os.path.join(HERE, 'os')
OUT_DIR = os.path.join(HERE, 'out')
ROOT_DIR = os.path.dirname(HERE)

MACHINE = '@@machine@@'	# replaced when the targets are merged

class BindgenError (Exception):
	pass

def warn (msg: str) -> None:
	print(f"warning: {msg}", file=sys.stderr)

# ---------------------------------------------------------------- config

@dataclass
class Target:
	machine: str
	bits: int
	cflags: list[str]
	pkgpath: str | None

	@property
	def ptrsize (self) -> int:
		return self.bits // 8

@dataclass
class Conf:
	sub: str
	osname: str | None
	targets: list[Target]
	libs: dict[str, str]
	modules: list[str]
	ldl: list[str]

def read_conf (sub: str) -> Conf:
	path = os.path.join(OS_DIR, f"{sub}.conf")
	if not os.path.exists(path):
		raise BindgenError(f"{path}: not found")
	conf = Conf(sub=sub, osname=None, targets=[], libs={}, modules=[], ldl=[])
	with open(path, encoding='utf-8') as fh:
		for n, line in enumerate(fh, 1):
			line = line.split('#', 1)[0].strip()
			if not line:
				continue
			key, _, rest = line.partition(' ')
			rest = rest.strip()
			if key == 'subsystem':
				if rest != sub:
					raise BindgenError(f"{path}:{n}: subsystem {rest} # {sub}")
			elif key == 'osname':
				conf.osname = rest
			elif key == 'target':
				a = rest.split()
				if len(a) < 2:
					raise BindgenError(f"{path}:{n}: target <machine> <bits> [cflags] [pkgpath=...]")
				t = Target(machine=a[0], bits=int(a[1]), cflags=[], pkgpath=None)
				for x in a[2:]:
					if x.startswith('pkgpath='):
						t.pkgpath = x[len('pkgpath='):]
					else:
						t.cflags.append(x)
				conf.targets.append(t)
			elif key == 'lib':
				a = rest.split()
				if len(a) != 2:
					raise BindgenError(f"{path}:{n}: lib <name> <soname>")
				conf.libs[a[0]] = a[1]
			elif key == 'modules':
				conf.modules.extend(rest.split())
			elif key == 'ldl':
				conf.ldl.extend(rest.split())
			else:
				raise BindgenError(f"{path}:{n}: unknown key: {key}")
	if not conf.targets:
		raise BindgenError(f"{path}: no targets")
	if conf.osname is None:
		u = os.uname()
		conf.osname = f"{u.sysname} {u.release.split('-')[0]}"
	return conf

def detect_sub () -> str:
	s = platform.system()
	m = {'Linux': 'Lin', 'FreeBSD': 'Fbsd', 'OpenBSD': 'Obsd', 'NetBSD': 'Nbsd'}
	if s not in m:
		raise BindgenError(f"unknown operating system: {s}")
	return m[s]

# ---------------------------------------------------------------- numbers

def mkset (x: int) -> str:
	# set representation of a non-negative integer, e.g. {0,2..4}
	assert x >= 0
	r: list[str] = []
	i = 0
	while x != 0:
		if x & 1:
			j = i
			while (x >> (j - i + 1)) & 1:
				j += 1
			n = j - i + 1
			if n == 1:
				r.append(str(i))
			elif n == 2:
				r.append(f"{i},{i + 1}")
			else:
				r.append(f"{i}..{j}")
			x >>= n
			i += n
		else:
			x >>= 1
			i += 1
	return '{' + ','.join(r) + '}'

def hexlit (x: int, suffix: str) -> str:
	s = f"{x:X}"
	if s[0] in 'ABCDEF':
		s = '0' + s
	return s + suffix

_lit_re = re.compile(r'^\(*\s*(0[xX][0-9a-fA-F]+|0[0-7]*|[1-9][0-9]*)([uUlL]*)\s*\)*$')

def parse_c_literal (s: str) -> tuple[int, str] | None:
	# returns (value, radix) where radix is 'x', 'o' or 'd'
	m = _lit_re.match(s.strip())
	if m is None:
		return None
	t = s.strip()
	if t.count('(') != t.count(')'):
		return None
	lit = m.group(1)
	if lit[:2] in ('0x', '0X'):
		return int(lit, 16), 'x'
	if lit[0] == '0':
		return int(lit, 8), 'o'
	return int(lit), 'd'

def fmt_value (v: int, t: str, radix: str = 'd', bits: int = 32) -> str:
	# format integer v as Component Pascal constant of kind t.
	# ulong: an unsigned C value (for example an ioctl request); on a
	# 64-bit target a value >= 2^31 stays positive (LONGINT).
	if t == 'set':
		if -0x80000000 <= v < 0:
			v &= 0xFFFFFFFF
		if not 0 <= v <= 0xFFFFFFFF:
			raise BindgenError(f"value {v} does not fit into SET")
		return mkset(v)
	if t == 'char':
		if not 0 <= v <= 0xFFFF:
			raise BindgenError(f"value {v} does not fit into CHAR")
		return hexlit(v, 'X')
	if t == 'ulong' and bits == 64 and v >= 0x80000000:
		return hexlit(v, 'L') if radix == 'x' else str(v)
	if t in ('int', 'ulong'):
		if radix == 'x' and 0 <= v <= 0xFFFFFFFF:
			return hexlit(v, 'H')
		if -0x80000000 <= v <= 0x7FFFFFFF:
			return str(v)
		if 0x80000000 <= v <= 0xFFFFFFFF:
			return hexlit(v, 'H')
		if radix == 'x' and v >= 0:
			return hexlit(v, 'L')
		return str(v)
	raise BindgenError(f"unknown constant kind: {t}")

# ---------------------------------------------------------------- template expansion

_dir_line_re = re.compile(r'^\s*@@(if|elif|else|endif|include)\b\s*(.*?)\s*@@\s*$')

@dataclass
class Ctx:
	conf: Conf
	target: Target | None	# None: --parse-only for all targets

def cond_true (ctx: Ctx, cond: str, where: str) -> bool:
	for term in cond.split():
		m = re.match(r'^(os|machine|bits)(!?=)(.+)$', term)
		if m is None:
			raise BindgenError(f"{where}: bad condition: {term}")
		key, op, vals = m.group(1), m.group(2), m.group(3).split('|')
		if key == 'os':
			cur = ctx.conf.sub
		elif ctx.target is None:
			continue
		elif key == 'machine':
			cur = ctx.target.machine
		else:
			cur = str(ctx.target.bits)
		ok = cur in vals
		if op == '!=':
			ok = not ok
		if not ok:
			return False
	return True

def subst_inline (ctx: Ctx, line: str, where: str) -> str:
	def repl (m: re.Match) -> str:
		a = m.group(1).split()
		if a == ['sub']:
			return ctx.conf.sub
		if a == ['osname']:
			return ctx.conf.osname or ''
		if a == ['machine']:
			return MACHINE
		if len(a) == 2 and a[0] == 'lib':
			if a[1] not in ctx.conf.libs:
				raise BindgenError(f"{where}: lib {a[1]}: not set in os/{ctx.conf.sub}.conf")
			return ctx.conf.libs[a[1]]
		return m.group(0)
	return re.sub(r'@@((?:sub|osname|machine|lib\s+\w+))@@', repl, line)

def expand (ctx: Ctx, path: str, depth: int = 0) -> str:
	# expand @@if@@, @@include@@ and inline substitutions
	if depth > 8:
		raise BindgenError(f"{path}: include depth")
	if not os.path.exists(path):
		raise BindgenError(f"{os.path.relpath(path, HERE)}: not found")
	with open(path, encoding='ascii') as fh:
		lines = fh.read().split('\n')
	out: list[str] = []
	# stack of [active, done, parent_active]
	stack: list[list[bool]] = []
	active = True
	for n, line in enumerate(lines, 1):
		where = f"{os.path.relpath(path, HERE)}:{n}"
		m = _dir_line_re.match(line)
		if m:
			d, arg = m.group(1), m.group(2)
			if d == 'if':
				c = active and cond_true(ctx, arg, where)
				stack.append([c, c, active])
				active = c
			elif d == 'elif':
				if not stack:
					raise BindgenError(f"{where}: @@elif@@ without @@if@@")
				top = stack[-1]
				c = top[2] and not top[1] and cond_true(ctx, arg, where)
				top[0] = c
				top[1] = top[1] or c
				active = c
			elif d == 'else':
				if not stack:
					raise BindgenError(f"{where}: @@else@@ without @@if@@")
				top = stack[-1]
				c = top[2] and not top[1]
				top[0] = c
				top[1] = True
				active = c
			elif d == 'endif':
				if not stack:
					raise BindgenError(f"{where}: @@endif@@ without @@if@@")
				top = stack.pop()
				active = top[2]
			elif d == 'include':
				if active:
					name = subst_inline(ctx, arg, where).replace('{sub}', ctx.conf.sub)
					out.append(expand(ctx, os.path.join(MOD_DIR, name), depth + 1))
			continue
		if active:
			out.append(subst_inline(ctx, line, where))
	if stack:
		raise BindgenError(f"{path}: @@if@@ without @@endif@@")
	return '\n'.join(out)

# ---------------------------------------------------------------- directives

@dataclass
class Directive:
	kind: str	# const, types, record, assert, setup, errnocase
	opts: dict[str, list[str]]
	body: str	# list part (const, types), record fields, assert expression
	indent: str
	where: str
	head: str = ''	# record: Name*

_block_re = re.compile(r'@@(const|types|assert|setup|errnocase|record)\b(.*?)@@', re.S)

def split_opts (s: str) -> dict[str, list[str]]:
	# k=v tokens, v may be quoted with "..."
	opts: dict[str, list[str]] = {}
	for m in re.finditer(r'(\w+)=("([^"]*)"|\S+)', s):
		v = m.group(3) if m.group(3) is not None else m.group(2)
		opts.setdefault(m.group(1), []).append(v)
	return opts

def opt_list (opts: dict[str, list[str]], key: str) -> list[str]:
	r: list[str] = []
	for v in opts.get(key, []):
		r.extend(x for x in v.split(',') if x)
	return r

def extract_directives (text: str, where: str) -> tuple[str, list[Directive]]:
	# replace each directive with a placeholder line \x00<n>\x00
	dirs: list[Directive] = []
	out: list[str] = []
	pos = 0
	while True:
		m = _block_re.search(text, pos)
		if m is None:
			out.append(text[pos:])
			break
		kind, arg = m.group(1), m.group(2)
		line_start = text.rfind('\n', 0, m.start()) + 1
		pre = text[line_start:m.start()]
		if pre.strip() == '':
			indent = pre
			out.append(text[pos:line_start])
		else:
			indent = ''
			out.append(text[pos:m.start()])
		lineno = text.count('\n', 0, m.start()) + 1
		w = f"{where}:{lineno}"
		end = m.end()
		if kind == 'record':
			e = text.find('@@endrecord@@', end)
			if e < 0:
				raise BindgenError(f"{w}: @@record@@ without @@endrecord@@")
			body = text[end:e]
			end = e + len('@@endrecord@@')
			hm = re.match(r'\s*([A-Za-z_]\w*[*-]?)\s*(.*)$', arg, re.S)
			if hm is None:
				raise BindgenError(f"{w}: @@record Name[*] c=\"ctype\"@@")
			d = Directive(kind, split_opts(hm.group(2)), body, indent, w, head=hm.group(1))
		elif kind in ('const', 'types', 'errnocase'):
			o, sep, lst = arg.partition(':')
			if not sep:
				raise BindgenError(f"{w}: @@{kind} options: list@@")
			d = Directive(kind, split_opts(o), lst, indent, w)
		elif kind == 'assert':
			o, sep, e = arg.partition(':')
			if not sep:
				o, e = '', arg
			d = Directive(kind, split_opts(o), e.strip(), indent, w)
		else:
			d = Directive(kind, split_opts(arg), '', indent, w)
		out.append(f"\x00{len(dirs)}\x00")
		dirs.append(d)
		# drop the rest of the line if it is empty
		nl = text.find('\n', end)
		rest = text[end:] if nl < 0 else text[end:nl]
		if rest.strip() == '':
			pos = len(text) if nl < 0 else nl
		else:
			pos = end
	return ''.join(out), dirs

# ---------------------------------------------------------------- C probes

@dataclass(frozen=True)
class Env:
	# include environment of one probe
	incs: tuple[str, ...]
	defs: tuple[str, ...]
	pkgs: tuple[str, ...]

class Prober:
	def __init__ (self, cc: str, conf: Conf, target: Target, verbose: bool) -> None:
		self.cc = cc
		self.conf = conf
		self.target = target
		self.verbose = verbose
		self.tmp = tempfile.mkdtemp(prefix='bindgen-')
		self._pkg: dict[tuple[str, ...], list[str]] = {}
		self._macros: dict[Env, dict[str, str]] = {}
		self._fmacros: dict[Env, set[str]] = {}
		self._glib32_warned = False

	def close (self) -> None:
		shutil.rmtree(self.tmp, ignore_errors=True)

	def pkg_cflags (self, pkgs: tuple[str, ...]) -> list[str]:
		if not pkgs:
			return []
		if pkgs not in self._pkg:
			env = dict(os.environ)
			if self.target.pkgpath:
				old = env.get('PKG_CONFIG_PATH')
				env['PKG_CONFIG_PATH'] = self.target.pkgpath + (':' + old if old else '')
			try:
				o = subprocess.check_output(['pkg-config', '--cflags', *pkgs], env=env, text=True)
			except (OSError, subprocess.CalledProcessError) as e:
				raise BindgenError(f"pkg-config --cflags {' '.join(pkgs)}: {e}")
			self._pkg[pkgs] = self.glibconfig32(o.split())
		return self._pkg[pkgs]

	# 64-bit glibconfig.h -> 32-bit glibconfig.h
	GLIB32 = [
		(r'\btypedef signed long gint64;', 'typedef signed long long gint64;'),
		(r'\btypedef unsigned long guint64;', 'typedef unsigned long long guint64;'),
		(r'\(val##L\)', '(val##LL)'), (r'\(val##UL\)', '(val##ULL)'),
		(r'G_GINT64_MODIFIER "l"', 'G_GINT64_MODIFIER "ll"'),
		(r'G_GINT64_FORMAT "li"', 'G_GINT64_FORMAT "lli"'),
		(r'G_GUINT64_FORMAT "lu"', 'G_GUINT64_FORMAT "llu"'),
		(r'(#define GLIB_SIZEOF_(VOID_P|LONG|SIZE_T|SSIZE_T)\s+)8', r'\g<1>4'),
	]

	def glibconfig32 (self, flags: list[str]) -> list[str]:
		"""A 32-bit target on a 64-bit host can have only the 64-bit glibconfig.h
		(NetBSD/amd64: pkgsrc has no i386 GLib). Then use a copy with the 32-bit
		types in front of it. The other GLib headers are the same for both."""
		if self.target.bits != 32:
			return flags
		for f in flags:
			if not f.startswith('-I'):
				continue
			path = os.path.join(f[2:], 'glibconfig.h')
			if not os.path.isfile(path):
				continue
			with open(path) as fh:
				text = fh.read()
			if not re.search(r'#define GLIB_SIZEOF_VOID_P\s+8', text):
				return flags
			for a, b in self.GLIB32:
				text, n = re.subn(a, b, text)
				if n == 0:
					raise BindgenError(f"{path}: cannot make the 32-bit glibconfig.h: no {a}")
			d = os.path.join(self.tmp, 'glib32')
			os.makedirs(d, exist_ok=True)
			with open(os.path.join(d, 'glibconfig.h'), 'w') as fh:
				fh.write(text)
			if not self._glib32_warned:
				warn(f"{self.target.machine}: {path} is for 64 bits; using a 32-bit copy")
				self._glib32_warned = True
			return [f"-I{d}"] + flags
		return flags

	def flags (self, env: Env) -> list[str]:
		a = list(self.target.cflags) + self.pkg_cflags(env.pkgs)
		a += [f"-D{d}" for d in env.defs]
		return a

	def head (self, env: Env) -> str:
		return ''.join(f"#include <{i}>\n" for i in env.incs)

	def macros (self, env: Env) -> dict[str, str]:
		# object-like macros: name -> raw value
		if env not in self._macros:
			src = os.path.join(self.tmp, 'm.c')
			with open(src, 'w') as fh:
				fh.write(self.head(env))
			o = self.run([self.cc, *self.flags(env), '-dM', '-E', src])
			d: dict[str, str] = {}
			f: set[str] = set()
			for line in o.splitlines():
				if line.startswith('#define '):
					x = line[len('#define '):].split(None, 1)
					if x and '(' in x[0]:
						f.add(x[0].split('(', 1)[0])
					elif x and not x[0].startswith('__'):
						d[x[0]] = x[1].strip() if len(x) == 2 else ''
			self._macros[env] = d
			self._fmacros[env] = f
		return self._macros[env]

	def function_macros (self, env: Env) -> set[str]:
		# the names of the function-like macros
		self.macros(env)
		return self._fmacros[env]

	def expand_names (self, env: Env, names: list[str]) -> dict[str, str]:
		# full macro expansion of each name; all macros of env are expanded
		# in one run, and the result is kept
		if not names:
			return {}
		if not hasattr(self, '_exp'):
			self._exp: dict[Env, dict[str, str]] = {}
		if env not in self._exp:
			self._exp[env] = self._expand(env, sorted(self.macros(env)))
		cache = self._exp[env]
		miss = [n for n in names if n not in cache]
		if miss:
			cache.update(self._expand(env, miss))
		return {n: cache[n] for n in names if n in cache}

	def _expand (self, env: Env, names: list[str]) -> dict[str, str]:
		if not names:
			return {}
		src = os.path.join(self.tmp, 'e.c')
		with open(src, 'w') as fh:
			fh.write(self.head(env))
			for i, n in enumerate(names):
				fh.write(f"\n@@@{i}@@@ {n}\n")
		# some macros do not expand without errors (for example _Pragma);
		# the output of the other names is correct
		o = self.run([self.cc, '-w', *self.flags(env), '-E', '-P', src], check=False)
		r: dict[str, str] = {}
		for line in o.splitlines():
			m = re.match(r'^@@@(\d+)@@@\s?(.*)$', line)
			if m:
				r[names[int(m.group(1))]] = m.group(2).strip()
		return r

	def run (self, args: list[str], check: bool = True) -> str:
		if self.verbose:
			print(' '.join(args), file=sys.stderr)
		p = subprocess.run(args, stdin=subprocess.DEVNULL, capture_output=True, text=True)
		if check and p.returncode != 0:
			raise BindgenError(f"command failed: {' '.join(args)}\n{p.stderr}")
		return p.stdout

	def compile_run (self, env: Env, decls: str, body: list[tuple[int, str]], extra: list[str] | None = None) -> tuple[dict[int, str], set[int]]:
		# body: (id, C statement). Returns id -> output text, and the
		# ids of the statements that do not compile.
		# A statement that does not compile is removed, then compile again.
		bad: set[int] = set()
		while True:
			lines = [
				'#include <stdio.h>', '#include <stddef.h>', '#include <stdint.h>',
				self.head(env),
				'#define BGV(x) (__builtin_classify_type(x) == 5 ? (long long)(intptr_t)(x) : (long long)(x))',
				decls,
				'int main (void) {',
			]
			ln = len('\n'.join(lines).split('\n')) + 1
			lmap: dict[int, int] = {}
			for i, st in (x for x in body if x[0] not in bad):
				for part in st.split('\n'):
					lmap[ln] = i
					lines.append(f'\t{part}' if not part.startswith('#') else part)
					ln += 1
			lines.append('\treturn 0;\n}\n')
			src = os.path.join(self.tmp, 'p.c')
			exe = os.path.join(self.tmp, 'p')
			with open(src, 'w') as fh:
				fh.write('\n'.join(lines))
			args = [self.cc, '-w', *self.flags(env), src, '-o', exe, *(extra or [])]
			if self.verbose:
				print(' '.join(args), file=sys.stderr)
			p = subprocess.run(args, stdin=subprocess.DEVNULL, capture_output=True, text=True)
			if p.returncode == 0:
				break
			newbad = set()
			for m in re.finditer(r'^[^:\n]*p\.c:(\d+):(?:\d+:)?\s*(?:fatal\s+)?error', p.stderr, re.M):
				ln = int(m.group(1))
				if ln in lmap:
					newbad.add(lmap[ln])
			if not newbad:
				raise BindgenError(f"probe does not compile:\n{p.stderr}")
			bad |= newbad
		o = subprocess.run([exe], stdin=subprocess.DEVNULL, capture_output=True, text=True)
		if o.returncode != 0:
			raise BindgenError(f"probe failed: {o.stderr}")
		res: dict[int, str] = {}
		for line in o.stdout.splitlines():
			m = re.match(r'^(\d+) (.*)$', line)
			if m:
				res[int(m.group(1))] = m.group(2)
		return res, bad

def protect_members (expr: str, st: str) -> str:
	# member names after the first one of a path must not expand as macros
	# (glibc: #define si_pid _sifields._kill.si_pid)
	path = expr.split('|', 1)[1] if '|' in expr else expr.split('->', 1)[-1].rstrip(')')
	names = [x for x in re.findall(r'[A-Za-z_]\w*', path)[1:]]
	if not names:
		return st
	pre = ''.join(f'#pragma push_macro("{n}")\n#undef {n}\n' for n in names)
	post = ''.join(f'\n#pragma pop_macro("{n}")' for n in reversed(names))
	return pre + st + post

class Requests:
	# probe requests of one module for one target, grouped by Env
	def __init__ (self) -> None:
		self.items: dict[Env, list[tuple[int, str, str]]] = {}	# id, kind, expr
		self.n = 0
		self.res: dict[int, int] = {}
		self.bad: set[int] = set()
		self.text: dict[int, str] = {}

	def add (self, env: Env, kind: str, expr: str) -> int:
		# kind: V (value), S (sizeof type), Z (sizeof expression), O (offsetof), A (assert)
		self.n += 1
		self.items.setdefault(env, []).append((self.n, kind, expr))
		return self.n

	def run (self, pr: Prober) -> None:
		for env, items in self.items.items():
			body: list[tuple[int, str]] = []
			for i, kind, expr in items:
				if kind == 'V':
					st = f'printf("{i} %lld\\n", BGV({expr}));'
				elif kind == 'S':
					st = f'printf("{i} %lu\\n", (unsigned long)sizeof({expr}));'
				elif kind == 'Z':
					st = f'printf("{i} %lu\\n", (unsigned long)sizeof({expr}));'
				elif kind == 'O':
					t, path = expr.split('|', 1)
					st = f'printf("{i} %lu\\n", (unsigned long)offsetof({t}, {path}));'
				elif kind == 'A':
					st = f'printf("{i} %d\\n", (int)({expr}));'
				else:
					raise AssertionError(kind)
				if kind in ('O', 'Z'):
					st = protect_members(expr, st)
				body.append((i, st))
			res, bad = pr.compile_run(env, '', body)
			self.bad |= bad
			for i, v in res.items():
				self.res[i] = int(v)

	def get (self, i: int, what: str) -> int:
		if i in self.bad:
			raise BindgenError(f"{what}: does not compile")
		if i not in self.res:
			raise BindgenError(f"{what}: no result")
		return self.res[i]

# ---------------------------------------------------------------- Component Pascal tokens and parser

class Tok:
	__slots__ = ('kind', 'val', 'pos')

	def __init__ (self, kind: str, val: str, pos: int) -> None:
		self.kind = kind	# id, num, str, sym, eof
		self.val = val
		self.pos = pos

	def __repr__ (self) -> str:
		return f"{self.kind}:{self.val}"

_num_re = re.compile(r'[0-9][0-9A-Fa-f]*(?:\.[0-9]*(?:[ED][+-]?[0-9]+)?|[HXL])?')

def tokenize (s: str) -> list[Tok]:
	r: list[Tok] = []
	i, n = 0, len(s)
	while i < n:
		c = s[i]
		if c in ' \t\r\n\x00':
			i += 1
		elif s.startswith('(*', i):
			depth = 1
			i += 2
			while i < n and depth > 0:
				if s.startswith('(*', i):
					depth += 1
					i += 2
				elif s.startswith('*)', i):
					depth -= 1
					i += 2
				else:
					i += 1
		elif c.isalpha() or c == '_':
			j = i + 1
			while j < n and (s[j].isalnum() or s[j] == '_'):
				j += 1
			r.append(Tok('id', s[i:j], i))
			i = j
		elif c.isdigit():
			m = _num_re.match(s, i)
			assert m is not None
			r.append(Tok('num', m.group(0), i))
			i = m.end()
		elif c in '"\'':
			j = s.find(c, i + 1)
			if j < 0:
				j = n - 1
			r.append(Tok('str', s[i + 1:j], i))
			i = j + 1
		elif s.startswith((':=', '..', '<=', '>='), i):
			r.append(Tok('sym', s[i:i + 2], i))
			i += 2
		else:
			r.append(Tok('sym', c, i))
			i += 1
	r.append(Tok('eof', '', n))
	return r

def cp_number (v: str) -> int | float:
	if v[-1] in 'HL':
		return int(v[:-1], 16)
	if v[-1] == 'X':
		return int(v[:-1], 16)
	if '.' in v:
		return float(v.replace('D', 'E'))
	return int(v)

# type AST
@dataclass
class TName:
	mod: str | None
	name: str

@dataclass
class TArray:
	lens: list[list[Tok]]	# empty: open array
	elem: object
	flag: str | None

@dataclass
class TPointer:
	base: object
	flag: str | None

@dataclass
class TProc:
	params: list['Param']
	result: object | None
	flag: str | None

@dataclass
class Field:
	names: list[tuple[str, str]]	# (name, mark)
	typ: object

@dataclass
class TRecord:
	flag: str | None
	fields: list[Field]
	base: object | None = None

@dataclass
class Param:
	mode: str	# '', VAR, IN, OUT
	flag: str | None
	names: list[str]
	typ: object

@dataclass
class Decl:
	kind: str	# const, type, var, proc
	name: str
	mark: str
	val: object	# const: tokens, type: type AST, proc: ProcDecl
	pos: int

@dataclass
class ProcDecl:
	flag: str | None
	strings: list[str]
	params: list[Param]
	result: object | None

@dataclass
class Module:
	name: str
	lib: str | None
	imports: dict[str, str]	# alias -> module
	decls: list[Decl]
	consts: dict[str, Decl] = field(default_factory=dict)
	types: dict[str, Decl] = field(default_factory=dict)
	procs: dict[str, Decl] = field(default_factory=dict)

class ParseError (BindgenError):
	pass

class Parser:
	def __init__ (self, text: str, where: str) -> None:
		self.text = text
		self.toks = tokenize(text)
		self.i = 0
		self.where = where

	@property
	def t (self) -> Tok:
		return self.toks[self.i]

	def err (self, msg: str) -> ParseError:
		ln = self.text.count('\n', 0, self.t.pos) + 1
		ctx = self.text.split('\n')[ln - 1] if ln - 1 < len(self.text.split('\n')) else ''
		return ParseError(f"{self.where}:{ln}: {msg} (at {self.t.val!r})\n\t{ctx.strip()}")

	def next (self) -> Tok:
		t = self.toks[self.i]
		self.i += 1
		return t

	def is_ (self, val: str) -> bool:
		return self.t.kind in ('sym', 'id') and self.t.val == val

	def accept (self, val: str) -> bool:
		if self.is_(val):
			self.i += 1
			return True
		return False

	def expect (self, val: str) -> None:
		if not self.accept(val):
			raise self.err(f"{val!r} expected")

	def ident (self) -> str:
		if self.t.kind != 'id':
			raise self.err("identifier expected")
		return self.next().val

	def mark (self) -> str:
		if self.t.kind == 'sym' and self.t.val in ('*', '-'):
			return self.next().val
		return ''

	def sysflag (self) -> str | None:
		if self.accept('['):
			v = self.next().val
			while not self.is_(']'):
				if self.t.kind == 'eof':
					raise self.err("']' expected")
				self.next()
			self.expect(']')
			return v
		return None

	def expr_until (self, stops: set[str]) -> list[Tok]:
		r: list[Tok] = []
		depth = 0
		while True:
			t = self.t
			if t.kind == 'eof':
				raise self.err("unexpected end")
			if depth == 0 and t.kind in ('sym', 'id') and t.val in stops:
				return r
			if t.val in ('(', '[', '{') and t.kind == 'sym':
				depth += 1
			elif t.val in (')', ']', '}') and t.kind == 'sym':
				depth -= 1
			r.append(self.next())

	def qualident (self) -> TName:
		a = self.ident()
		if self.is_('.'):
			self.next()
			return TName(a, self.ident())
		return TName(None, a)

	def type_ (self) -> object:
		if self.accept('ARRAY'):
			flag = self.sysflag()
			lens: list[list[Tok]] = []
			if not self.is_('OF'):
				lens.append(self.expr_until({',', 'OF'}))
				while self.accept(','):
					lens.append(self.expr_until({',', 'OF'}))
			self.expect('OF')
			return TArray(lens, self.type_(), flag)
		if self.accept('POINTER'):
			flag = self.sysflag()
			self.expect('TO')
			return TPointer(self.type_(), flag)
		if self.accept('PROCEDURE'):
			flag = self.sysflag()
			params, result = self.formals()
			return TProc(params, result, flag)
		if self.accept('RECORD'):
			flag = self.sysflag()
			base = None
			if self.accept('('):
				base = self.qualident()
				self.expect(')')
			fields = self.fieldlists()
			self.expect('END')
			return TRecord(flag, fields, base)
		if self.is_('ABSTRACT') or self.is_('EXTENSIBLE') or self.is_('LIMITED'):
			self.next()
			return self.type_()
		return self.qualident()

	def fieldlists (self) -> list[Field]:
		fields: list[Field] = []
		while not self.is_('END'):
			if self.accept(';'):
				continue
			names = [(self.ident(), self.mark())]
			while self.accept(','):
				names.append((self.ident(), self.mark()))
			self.expect(':')
			fields.append(Field(names, self.type_()))
		return fields

	def formals (self) -> tuple[list[Param], object | None]:
		params: list[Param] = []
		result = None
		if self.accept('('):
			while not self.is_(')'):
				if self.accept(';'):
					continue
				mode = ''
				if self.t.kind == 'id' and self.t.val in ('VAR', 'IN', 'OUT'):
					mode = self.next().val
				flag = self.sysflag()
				names = [self.ident()]
				while self.accept(','):
					names.append(self.ident())
				self.expect(':')
				params.append(Param(mode, flag, names, self.type_()))
			self.expect(')')
			if self.accept(':'):
				result = self.type_()
		return params, result

	def module (self) -> Module:
		self.expect('MODULE')
		name = self.ident()
		lib = None
		if self.accept('['):
			if self.t.kind == 'str':
				lib = self.t.val
			while not self.is_(']'):
				self.next()
			self.expect(']')
		self.expect(';')
		imports: dict[str, str] = {}
		if self.accept('IMPORT'):
			while True:
				a = self.ident()
				m = a
				if self.accept(':='):
					m = self.ident()
				imports[a] = m
				if not self.accept(','):
					break
			self.expect(';')
		decls: list[Decl] = []
		section = ''
		while True:
			if self.is_('END') and self.toks[self.i + 1].kind == 'id':
				break
			if self.t.kind == 'eof':
				raise self.err("END expected")
			if self.t.kind == 'id' and self.t.val in ('CONST', 'TYPE', 'VAR'):
				section = self.next().val
				continue
			if self.accept('PROCEDURE'):
				pos = self.t.pos
				flag = self.sysflag()
				if self.accept('^'):
					pass
				pname = self.ident()
				pmark = self.mark()
				strings: list[str] = []
				if self.accept('['):
					while not self.is_(']'):
						t = self.next()
						if t.kind == 'str':
							strings.append(t.val)
						elif t.kind == 'eof':
							raise self.err("']' expected")
					self.expect(']')
				params, result = self.formals()
				self.expect(';')
				decls.append(Decl('proc', pname, pmark, ProcDecl(flag, strings, params, result), pos))
				section = ''
				continue
			if self.accept(';'):
				continue
			pos = self.t.pos
			if section == 'CONST':
				n = self.ident()
				mk = self.mark()
				self.expect('=')
				e = self.expr_until({';'})
				if not e:
					raise self.err("expression expected")
				decls.append(Decl('const', n, mk, e, pos))
				self.expect(';')
			elif section == 'TYPE':
				n = self.ident()
				mk = self.mark()
				self.expect('=')
				decls.append(Decl('type', n, mk, self.type_(), pos))
				self.expect(';')
			elif section == 'VAR':
				names = [(self.ident(), self.mark())]
				while self.accept(','):
					names.append((self.ident(), self.mark()))
				self.expect(':')
				t = self.type_()
				for n, mk in names:
					decls.append(Decl('var', n, mk, t, pos))
				self.expect(';')
			else:
				raise self.err("declaration expected")
		self.expect('END')
		self.ident()
		self.expect('.')
		mod = Module(name, lib, imports, decls)
		for d in decls:
			if d.kind == 'const':
				mod.consts[d.name] = d
			elif d.kind == 'type':
				mod.types[d.name] = d
			elif d.kind == 'proc':
				mod.procs[d.name] = d
		return mod

def parse_module (text: str, where: str) -> Module:
	return Parser(text, where).module()

# ---------------------------------------------------------------- types: sizes and layouts

BASIC_SIZE = {
	'BYTE': 1, 'SHORTCHAR': 1, 'BOOLEAN': 1, 'CHAR': 2, 'SHORTINT': 2,
	'INTEGER': 4, 'SET': 4, 'SHORTREAL': 4, 'LONGINT': 8, 'REAL': 8,
}
BASIC_FLOAT = {'SHORTREAL', 'REAL'}

@dataclass
class Info:
	size: int
	align: int	# alignment of the type as a record field (Base before limit)
	kind: str = 'int'	# int, float, ptr, rec, arr

def align_up (x: int, a: int) -> int:
	return (x + a - 1) // a * a

def flag_limit (flag: str | None) -> int:
	if flag == 'noalign':
		return 1
	if flag == 'align2':
		return 2
	if flag == 'align8':
		return 8
	if flag == 'align16':
		return 16
	return 4

class TypeSpace:
	# size and alignment of Component Pascal types, as DevCPV486 and
	# DevCPVamd64 compute them
	def __init__ (self, ptrsize: int, modules: dict[str, Module]) -> None:
		self.ptrsize = ptrsize
		self.modules = modules	# full name -> Module
		self.override: dict[tuple[str, str], Info] = {}	# generated records
		self.hook = None	# function (modname, typename) -> Info | None
		self._busy: set[tuple[str, str]] = set()

	def const_value (self, mod: Module, toks: list[Tok]) -> int:
		return int(self.eval(mod, toks))

	def lookup_const (self, mod: Module, q: TName) -> object:
		m = mod
		if q.mod is not None:
			m = self.modules.get(mod.imports.get(q.mod, q.mod))
			if m is None:
				raise BindgenError(f"module {q.mod}: unknown")
		d = m.consts.get(q.name)
		if d is None:
			raise BindgenError(f"{m.name}.{q.name}: unknown constant")
		return self.eval(m, d.val)

	def eval (self, mod: Module, toks: list[Tok]) -> object:
		p = _Eval(self, mod, toks)
		v = p.expr()
		if p.i != len(toks):
			raise BindgenError(f"bad expression: {' '.join(t.val for t in toks)}")
		return v

	def info (self, mod: Module, t: object) -> Info:
		ps = self.ptrsize
		if isinstance(t, TName):
			if t.mod is None and t.name in BASIC_SIZE:
				s = BASIC_SIZE[t.name]
				return Info(s, s, 'float' if t.name in BASIC_FLOAT else 'int')
			if t.mod is None and t.name == 'ANYPTR':
				return Info(ps, ps, 'ptr')
			if t.mod is not None and mod.imports.get(t.mod, t.mod) == 'SYSTEM':
				if t.name in ('ADDRESS', 'ADRINT', 'PTR'):
					return Info(ps, ps, 'int' if t.name != 'PTR' else 'ptr')
				if t.name == 'BYTE':
					return Info(1, 1)
				raise BindgenError(f"SYSTEM.{t.name}: unknown type")
			m = mod
			if t.mod is not None:
				full = mod.imports.get(t.mod, t.mod)
				m = self.modules.get(full)
				if m is None:
					raise BindgenError(f"module {full}: not known (generate it first)")
			key = (m.name, t.name)
			if key in self.override:
				return self.override[key]
			if self.hook is not None:
				r = self.hook(m.name, t.name)
				if r is not None:
					return r
			d = m.types.get(t.name)
			if d is None:
				raise BindgenError(f"{m.name}.{t.name}: unknown type")
			if key in self._busy:
				raise BindgenError(f"{m.name}.{t.name}: recursive type")
			self._busy.add(key)
			try:
				return self.info(m, d.val)
			finally:
				self._busy.discard(key)
		if isinstance(t, (TPointer, TProc)):
			return Info(ps, ps, 'ptr')
		if isinstance(t, TArray):
			e = self.info(mod, t.elem)
			if not t.lens:
				raise BindgenError("open array has no size")
			n = 1
			for ln in t.lens:
				n *= self.const_value(mod, ln)
			return Info(n * e.size, e.align, 'arr')
		if isinstance(t, TRecord):
			return self.record_layout(mod, t)[0]
		raise BindgenError(f"unknown type: {t}")

	def record_layout (self, mod: Module, r: TRecord) -> tuple[Info, list[int]]:
		# returns Info and the offset of each field name (in order)
		if r.base is not None:
			raise BindgenError("record extension is not supported")
		if r.flag is None:
			raise BindgenError("record without system flag (use [untagged])")
		limit = flag_limit(r.flag)
		union = r.flag == 'union'
		off, align = 0, 1
		offs: list[int] = []
		for f in r.fields:
			fi = self.info(mod, f.typ)
			fa = min(fi.align, limit)
			for _ in f.names:
				if union:
					offs.append(0)
					off = max(off, fi.size)
				else:
					off = align_up(off, fa)
					offs.append(off)
					off += fi.size
			align = max(align, fa)
		return Info(align_up(off, align), align, 'rec'), offs

class _Eval:
	def __init__ (self, ts: TypeSpace, mod: Module, toks: list[Tok]) -> None:
		self.ts, self.mod, self.toks, self.i = ts, mod, toks, 0

	def peek (self) -> str | None:
		return self.toks[self.i].val if self.i < len(self.toks) else None

	def expr (self) -> object:
		sign = 1
		if self.peek() in ('+', '-'):
			sign = -1 if self.toks[self.i].val == '-' else 1
			self.i += 1
		v = self.term()
		if sign < 0:
			v = -v
		while self.peek() in ('+', '-'):
			op = self.toks[self.i].val
			self.i += 1
			w = self.term()
			v = v + w if op == '+' else v - w
		return v

	def term (self) -> object:
		v = self.factor()
		while self.peek() in ('*', 'DIV', 'MOD'):
			op = self.toks[self.i].val
			self.i += 1
			w = self.factor()
			if op == '*':
				v = v * w
			elif op == 'DIV':
				v = v // w
			else:
				v = v % w
		return v

	def factor (self) -> object:
		t = self.toks[self.i] if self.i < len(self.toks) else None
		if t is None:
			raise BindgenError("expression expected")
		if t.kind == 'num':
			self.i += 1
			return cp_number(t.val)
		if t.val == '(':
			self.i += 1
			v = self.expr()
			if self.peek() != ')':
				raise BindgenError("')' expected")
			self.i += 1
			return v
		if t.val == '{':
			# set constant: value as integer
			j = self.i + 1
			v = 0
			while j < len(self.toks) and self.toks[j].val != '}':
				a = self.toks[j]
				if a.kind == 'num':
					lo = int(cp_number(a.val))
					hi = lo
					if j + 2 < len(self.toks) and self.toks[j + 1].val == '..':
						hi = int(cp_number(self.toks[j + 2].val))
						j += 2
					for b in range(lo, hi + 1):
						v |= 1 << b
				j += 1
			self.i = j + 1
			return v
		if t.kind == 'str':
			self.i += 1
			return 0
		if t.kind == 'id':
			self.i += 1
			if t.val == 'SIZE' and self.peek() == '(':
				self.i += 1
				q = self.qual()
				if self.peek() != ')':
					raise BindgenError("')' expected")
				self.i += 1
				return self.ts.info(self.mod, q).size
			if t.val in ('ORD', 'LONG', 'SHORT') and self.peek() == '(':
				self.i += 1
				v = self.expr()
				self.i += 1
				return v
			self.i -= 1
			q = self.qual()
			return self.ts.lookup_const(self.mod, q)
		raise BindgenError(f"bad expression at {t.val!r}")

	def qual (self) -> TName:
		a = self.toks[self.i].val
		self.i += 1
		if self.peek() == '.' and self.i + 1 < len(self.toks) and self.toks[self.i + 1].kind == 'id':
			self.i += 1
			b = self.toks[self.i].val
			self.i += 1
			return TName(a, b)
		return TName(None, a)

# ---------------------------------------------------------------- record directive

@dataclass
class RField:
	names: list[tuple[str, str]]
	typetext: str	# type as written (not a nested record)
	sub: 'RRecord | None'	# nested record
	cpath: str | None	# None: same as the name; '-': not in C
	comment: str
	pre: list[str]	# comment lines before the field

@dataclass
class RRecord:
	flag: str
	fields: list[RField]
	tail: list[str]	# comment lines before END

def _skip_ws (s: str, i: int) -> int:
	while i < len(s) and s[i] in ' \t':
		i += 1
	return i

def _read_comment (s: str, i: int) -> int:
	# s[i:] starts with (*; returns the index after the matching *)
	depth = 0
	while i < len(s):
		if s.startswith('(*', i):
			depth += 1
			i += 2
		elif s.startswith('*)', i):
			depth -= 1
			i += 2
			if depth == 0:
				return i
		else:
			i += 1
	raise BindgenError("comment without end")

class RecordParser:
	# parses the field list of a @@record@@ directive
	def __init__ (self, s: str, where: str) -> None:
		self.s = s
		self.i = 0
		self.where = where

	def err (self, msg: str) -> BindgenError:
		ln = self.s.count('\n', 0, self.i)
		return BindgenError(f"{self.where}+{ln}: record: {msg}")

	def fields (self, nested: bool) -> tuple[list[RField], list[str]]:
		s = self.s
		res: list[RField] = []
		pre: list[str] = []
		while True:
			self.i = _skip_ws(s, self.i)
			if self.i >= len(s):
				if nested:
					raise self.err("END expected")
				return res, pre
			if s[self.i] == '\n':
				self.i += 1
				continue
			if s.startswith('(*', self.i):
				j = _read_comment(s, self.i)
				pre.append(s[self.i:j])
				self.i = j
				continue
			if s[self.i] == ';':
				self.i += 1
				continue
			m = re.compile(r'END\b').match(s, self.i)
			if m:
				if not nested:
					raise self.err("END without RECORD")
				self.i = m.end()
				return res, pre
			res.append(self.field(pre))
			pre = []

	def field (self, pre: list[str]) -> RField:
		s = self.s
		m = re.compile(r'\s*([A-Za-z_]\w*)\s*([*-]?)').match(s, self.i)
		if m is None:
			raise self.err("field name expected")
		names = [(m.group(1), m.group(2))]
		self.i = m.end()
		while True:
			self.i = _skip_ws(s, self.i)
			if self.i < len(s) and s[self.i] == ',':
				m = re.compile(r',\s*([A-Za-z_]\w*)\s*([*-]?)').match(s, self.i)
				if m is None:
					raise self.err("field name expected")
				names.append((m.group(1), m.group(2)))
				self.i = m.end()
			else:
				break
		if self.i >= len(s) or s[self.i] != ':':
			raise self.err(f"':' expected after {names[-1][0]}")
		self.i += 1
		self.i = _skip_ws(s, self.i)
		sub = None
		typetext = ''
		m = re.compile(r'RECORD\s*(\[\s*(\w+)\s*\])?').match(s, self.i)
		cpath = None
		if m:
			self.i = m.end()
			flag = m.group(2) or 'untagged'
			# the C member can follow RECORD [flag]
			mm = re.compile(r'[ \t]*@\s*([-\w.\[\]]+)').match(s, self.i)
			if mm:
				cpath = mm.group(1)
				self.i = mm.end()
			fl, tail = self.fields(True)
			sub = RRecord(flag, fl, tail)
		else:
			# type text up to ';', '@', a comment, or the end of the line
			j = self.i
			depth = 0
			while j < len(s):
				c = s[j]
				if c in '([':
					if s.startswith('(*', j):
						break
					depth += 1
				elif c in ')]':
					depth -= 1
				elif depth == 0 and c in ';@\n':
					break
				j += 1
			typetext = s[self.i:j].strip()
			self.i = j
			if not typetext:
				raise self.err("type expected")
		self.i = _skip_ws(s, self.i)
		if self.i < len(s) and s[self.i] == '@':
			m = re.compile(r'@\s*([-\w.\[\]]+)').match(s, self.i)
			if m is None:
				raise self.err("C member path expected after '@'")
			cpath = m.group(1)
			self.i = m.end()
		self.i = _skip_ws(s, self.i)
		if self.i < len(s) and s[self.i] == ';':
			self.i += 1
		# comments up to the end of the line
		comment = []
		while True:
			self.i = _skip_ws(s, self.i)
			if s.startswith('(*', self.i):
				j = _read_comment(s, self.i)
				comment.append(s[self.i:j])
				self.i = j
			else:
				break
		return RField(names, typetext, sub, cpath, ' '.join(comment), pre)

def rrecord_text (r: RRecord) -> str:
	# Component Pascal text of the record type (without pads, for parsing)
	parts = [f"RECORD [{r.flag}] "]
	for f in r.fields:
		names = ', '.join(n + mk for n, mk in f.names)
		t = rrecord_text(f.sub) if f.sub is not None else f.typetext
		parts.append(f"{names}: {t}; ")
	parts.append("END")
	return ''.join(parts)

@dataclass
class GenRecord:
	name: str
	mark: str
	ctype: str
	env: Env
	rec: RRecord
	directive: Directive
	# probe ids
	size_id: int = 0
	fids: dict[str, tuple[int, int]] = field(default_factory=dict)	# cpath -> (offset id, size id)
	info: Info | None = None
	text: str = ''

def record_requests (g: GenRecord, req: Requests) -> None:
	g.size_id = req.add(g.env, 'S', g.ctype)
	def walk (r: RRecord, base: str) -> None:
		for f in r.fields:
			for n, _ in f.names:
				if f.cpath == '-':
					continue
				if f.cpath is not None and len(f.names) > 1:
					raise BindgenError(f"{g.directive.where}: '@' with more than one name")
				p = f.cpath if f.cpath is not None else n
				full = f"{base}.{p}" if base else p
				oid = req.add(g.env, 'O', f"{g.ctype}|{full}")
				sid = req.add(g.env, 'Z', f"((({g.ctype} *)0)->{full})")
				g.fids[full] = (oid, sid)
				if f.sub is not None:
					walk(f.sub, full)
	walk(g.rec, '')

class Layouter:
	# lays out generated records: inserts pads, checks against C
	def __init__ (self, ts: TypeSpace, mod: Module, req: Requests, gens: dict[str, GenRecord]) -> None:
		self.ts, self.mod, self.req, self.gens = ts, mod, req, gens
		self.busy: set[str] = set()

	def info_of (self, modname: str, name: str) -> Info | None:
		if modname == self.mod.name and name in self.gens:
			g = self.gens[name]
			if g.info is None:
				self.layout(g)
			return g.info
		return None

	def layout (self, g: GenRecord) -> None:
		if g.name in self.busy:
			raise BindgenError(f"{g.directive.where}: recursive record {g.name}")
		self.busy.add(g.name)
		csize = self.req.get(g.size_id, f"sizeof({g.ctype})")
		info, text = self.lay(g, g.rec, '', 0, csize, g.directive.indent + '\t')
		g.info = info
		hdr = f"{g.directive.indent}{g.name}{g.mark} = RECORD [{g.rec.flag}]"
		g.text = f"{hdr}\n{text}{g.directive.indent}END;"
		self.busy.discard(g.name)

	def tinfo (self, typetext: str, where: str) -> Info:
		p = Parser(typetext, where)
		t = p.type_()
		if p.t.kind != 'eof':
			raise BindgenError(f"{where}: bad type: {typetext}")
		return self.ts.info(self.mod, t)

	def lay (self, g: GenRecord, r: RRecord, base: str, cbase: int, csize: int, indent: str) -> tuple[Info, str]:
		w = f"{g.directive.where}: {g.name}"
		limit = flag_limit(r.flag)
		union = r.flag == 'union'
		out: list[str] = []
		off, align, npad = 0, 1, 0
		used = {n for f in r.fields for n, _ in f.names}

		def pad (n: int) -> str:
			nonlocal npad
			while f"pad{npad}" in used:
				npad += 1
			name = f"pad{npad}"
			used.add(name)
			return f"{indent}{name}: ARRAY [untagged] {n} OF BYTE;\n"

		# runs of names in the order of the C offsets (a struct can have
		# another field order on another machine)
		runs: list[tuple[RField, list[tuple[str, str]]]] = []
		if union:
			runs = [(f, list(f.names)) for f in r.fields]
		else:
			ents = []
			key = -1
			for f in r.fields:
				for n, mk in f.names:
					if f.cpath != '-':
						p = f.cpath if f.cpath is not None else (f.names[0][0] if f.sub is not None else n)
						full = f"{base}.{p}" if base else p
						key = self.req.get(g.fids[full][0], f"offsetof({g.ctype}, {full})")
					ents.append((key, len(ents), f, n, mk))
			ents.sort(key=lambda e: (e[0], e[1]))
			for _, _, f, n, mk in ents:
				if runs and runs[-1][0] is f:
					runs[-1][1].append((n, mk))
				else:
					runs.append((f, [(n, mk)]))
		printed: set[int] = set()
		for f, rnames in runs:
			if id(f) not in printed:
				printed.add(id(f))
				for c in f.pre:
					out.append(f"{indent}{c}\n")
			if f.sub is not None:
				first = f.names[0][0]
				p = f.cpath if f.cpath is not None else first
				full = f"{base}.{p}" if base else p
				if f.cpath == '-':
					raise BindgenError(f"{w}: nested record must have a C member")
				oid, sid = g.fids[full]
				coff = self.req.get(oid, f"offsetof({g.ctype}, {full})") - cbase
				msize = self.req.get(sid, f"sizeof({full})")
				fi, subtext = self.lay(g, f.sub, full, coff + cbase, msize, indent + '\t')
				fa = min(fi.align, limit)
			else:
				fi = self.tinfo(f.typetext, w)
				fa = min(fi.align, limit)
			group: list[tuple[str, str]] = []
			lines: list[str] = []
			for n, mk in rnames:
				if f.cpath == '-':
					coff = None
					msize = None
				elif f.sub is None:
					p = f.cpath if f.cpath is not None else n
					full = f"{base}.{p}" if base else p
					oid, sid = g.fids[full]
					coff = self.req.get(oid, f"offsetof({g.ctype}, {full})") - cbase
					msize = self.req.get(sid, f"sizeof({full})")
				if union:
					o = 0
					if coff not in (None, 0):
						raise BindgenError(f"{w}.{n}: C offset {coff} in union")
				else:
					o = align_up(off, fa)
					if coff is not None and coff != o:
						if coff < o:
							raise BindgenError(f"{w}.{n}: C offset {coff}, Oberon offset {o}")
						if align_up(coff, fa) != coff:
							raise BindgenError(f"{w}.{n}: C offset {coff} is not aligned to {fa}")
						if group:
							lines.append(self.field_line(indent, group, f, None))
							group = []
						lines.append(pad(coff - off))
						o = coff
				if msize is not None and msize != fi.size:
					raise BindgenError(f"{w}.{n}: C size {msize}, Oberon size {fi.size} ({f.typetext or 'RECORD'})")
				group.append((n, mk))
				off = max(off, fi.size) if union else o + fi.size
			align = max(align, fa)
			if f.sub is not None:
				names = ', '.join(n + mk for n, mk in group)
				head = f"{indent}{names}: RECORD [{f.sub.flag}]"
				if f.comment:
					head += ' ' + f.comment
				lines.append(f"{head}\n{subtext}{indent}END;\n")
			else:
				lines.append(self.field_line(indent, group, f, f.comment))
			out.extend(lines)
		for c in r.tail:
			out.append(f"{indent}{c}\n")
		size = align_up(off, align)
		if size != csize:
			if csize < size:
				raise BindgenError(f"{w}: C size {csize}, Oberon size {size}")
			if union:
				out.append(pad(csize))
				size = align_up(csize, align)
			else:
				out.append(pad(csize - off))
				size = align_up(csize, align)
			if size != csize:
				raise BindgenError(f"{w}: C size {csize} is not a multiple of {align}")
		return Info(size, align, 'rec'), ''.join(out)

	@staticmethod
	def field_line (indent: str, group: list[tuple[str, str]], f: RField, comment: str | None) -> str:
		names = ', '.join(n + mk for n, mk in group)
		s = f"{indent}{names}: {f.typetext};"
		if comment:
			s += ' ' + comment
		return s + '\n'

# ---------------------------------------------------------------- one module, one target

_ident_re = re.compile(r'^[A-Za-z_]\w*$')

@dataclass
class ConstItem:
	ob: str
	mark: str
	c: str
	pattern: bool

@dataclass
class Result:
	text: str
	module: Module
	warnings: list[str]
	errnocase: str | None

def env_of (d: Directive, setup: dict[str, list[str]]) -> Env:
	incs = opt_list(setup, 'inc') + opt_list(d.opts, 'inc')
	defs = opt_list(setup, 'def') + opt_list(d.opts, 'def')
	pkgs = opt_list(setup, 'pkg') + opt_list(d.opts, 'pkg')
	return Env(tuple(incs), tuple(defs), tuple(pkgs))

def split_items (s: str) -> list[str]:
	return [x.strip() for x in re.split(r'[,\n]', s) if x.strip()]

def glob_match (pat: str, name: str) -> bool:
	return re.fullmatch(re.escape(pat).replace('%', '.*'), name) is not None

class ModuleGen:
	def __init__ (self, conf: Conf, target: Target, name: str, prober: Prober | None, modules: dict[str, Module], verbose: bool = False) -> None:
		self.conf = conf
		self.target = target
		self.name = name
		self.pr = prober
		self.modules = modules
		self.verbose = verbose
		self.path = os.path.join(MOD_DIR, f"{name}.t")
		self.where = os.path.relpath(self.path, HERE)

	def generate (self) -> Result:
		ctx = Ctx(self.conf, self.target)
		text = expand(ctx, self.path)
		text, dirs = extract_directives(text, self.where)
		setup: dict[str, list[str]] = {}
		for d in dirs:
			if d.kind == 'setup':
				for k, v in d.opts.items():
					setup.setdefault(k, []).extend(v)
		warnings: list[str] = []
		pr = self.pr
		assert pr is not None
		req = Requests()

		# constants: decide value source for each item
		done_c: dict[str, str] = {}	# C name -> Oberon name (emitted)
		self.cvals: dict[str, int] = {}	# C name -> value (rendered constants)
		done_ob: set[str] = set()
		const_plan: dict[int, list] = {}
		for k, d in enumerate(dirs):
			if d.kind not in ('const', 'errnocase'):
				continue
			const_plan[k] = self.plan_consts(d, env_of(d, setup), req, done_c, done_ob, d.kind == 'errnocase')

		# types
		type_ids: dict[int, list[tuple[str, str, str, int]]] = {}
		for k, d in enumerate(dirs):
			if d.kind != 'types':
				continue
			env = env_of(d, setup)
			lst = []
			for e in re.split(r'[;\n]', d.body):
				e = e.strip()
				if not e:
					continue
				m = re.match(r'^([A-Za-z_]\w*)([*-]?)\s*=\s*(.+?)(?:\s+as\s+(\w+))?$', e)
				if m is None:
					raise BindgenError(f"{d.where}: bad types entry: {e}")
				lst.append((m.group(1) + m.group(2), m.group(3), m.group(4) or '', req.add(env, 'S', m.group(3))))
			type_ids[k] = lst

		# records
		gens: dict[str, GenRecord] = {}
		for k, d in enumerate(dirs):
			if d.kind != 'record':
				continue
			ct = d.opts.get('c')
			if not ct:
				raise BindgenError(f"{d.where}: @@record@@ needs c=\"C type\"")
			rp = RecordParser(d.body, d.where)
			fl, tail = rp.fields(False)
			flag = (d.opts.get('flag') or ['untagged'])[0]
			name = d.head.rstrip('*-')
			g = GenRecord(name, d.head[len(name):], ct[0], env_of(d, setup), RRecord(flag, fl, tail), d)
			record_requests(g, req)
			gens[name] = g

		# asserts
		assert_ids: dict[int, int] = {}
		for k, d in enumerate(dirs):
			if d.kind == 'assert':
				assert_ids[k] = req.add(env_of(d, setup), 'A', d.body)

		req.run(pr)

		# render constants and types
		rendered: dict[int, str] = {}
		for k, plan in const_plan.items():
			if dirs[k].kind == 'const':
				rendered[k] = self.render_consts(dirs[k], plan, req, warnings)
			else:
				rendered[k] = ''
		for k, lst in type_ids.items():
			d = dirs[k]
			out = []
			for name, ctype, kind, sid in lst:
				size = req.get(sid, f"{d.where}: sizeof({ctype})")
				out.append(f"{d.indent}{name} = {self.map_type(size, kind, d.where, ctype)};")
			rendered[k] = '\n'.join(out)
		for k, d in enumerate(dirs):
			if d.kind == 'assert':
				if req.get(assert_ids[k], f"{d.where}: assert {d.body}") == 0:
					raise BindgenError(f"{d.where}: assert failed: {d.body}")
				rendered[k] = None
			elif d.kind in ('setup',):
				rendered[k] = None
			elif d.kind == 'record':
				g = gens[d.head.rstrip('*-')]
				rendered[k] = f"{d.indent}{g.name}{g.mark} = {rrecord_text(g.rec)};"

		# parse the module with unpadded records, then lay out the records
		text1 = self.fill(text, rendered)
		mod = parse_module(text1, self.where)
		self.modules[mod.name] = mod
		ts = TypeSpace(self.target.ptrsize, self.modules)
		lay = Layouter(ts, mod, req, gens)
		ts.hook = lay.info_of
		for g in gens.values():
			if g.info is None:
				lay.layout(g)
			ts.override[(mod.name, g.name)] = g.info
		for k, d in enumerate(dirs):
			if d.kind == 'record':
				rendered[k] = gens[d.head.rstrip('*-')].text
		final = self.fill(text, rendered)
		mod = parse_module(final, self.where)
		self.modules[mod.name] = mod
		check_order(mod, final, self.where)
		sysname = [a for a, m in mod.imports.items() if m == 'SYSTEM']
		for tk in tokenize(final):
			if tk.kind == 'id' and tk.val == 'SYSTEM' and not sysname:
				raise BindgenError(f"{self.where}: module uses SYSTEM, but does not import it")
		self.typespace = TypeSpace(self.target.ptrsize, self.modules)
		self.typespace.override = ts.override

		ec = None
		for k, d in enumerate(dirs):
			if d.kind == 'errnocase':
				ec = self.errnocase(d, env_of(d, setup), const_plan[k], req)
		return Result(final, mod, warnings, ec)

	@staticmethod
	def fill (text: str, rendered: dict[int, str | None]) -> str:
		# a directive without output does not leave an empty line
		def repl (m: re.Match) -> str:
			v = rendered[int(m.group(1))]
			if not v:
				return ''
			return v + m.group(2)
		return re.sub(r'\x00(\d+)\x00(\n?)', repl, text)

	def map_type (self, size: int, kind: str, where: str, ctype: str) -> str:
		ps = self.target.ptrsize
		if kind == 'addr':
			if size != ps:
				raise BindgenError(f"{where}: {ctype}: size {size} is not the pointer size {ps}")
			return 'SYSTEM.ADDRESS'
		if kind == 'word':
			# SYSTEM.ADDRESS if the size is the pointer size: then the text is
			# the same for 32-bit and 64-bit targets
			if size == ps:
				return 'SYSTEM.ADDRESS'
			kind = ''
		if kind == 'bytes':
			return f"ARRAY [untagged] {size} OF BYTE"
		if kind == 'words':
			if size % ps != 0:
				raise BindgenError(f"{where}: {ctype}: size {size} is not a multiple of {ps}")
			return f"ARRAY [untagged] {size // ps} OF {'INTEGER' if ps == 4 else 'LONGINT'}"
		if kind == 'set':
			# a smaller C type is also a SET (as a parameter); a record
			# field of this type fails the size check
			if size <= 4:
				return 'SET'
			if size % 4 == 0:
				return f"ARRAY [untagged] {size // 4} OF SET"
			raise BindgenError(f"{where}: {ctype}: size {size} for SET")
		if kind not in ('', 'int'):
			raise BindgenError(f"{where}: unknown kind: {kind}")
		m = {1: 'SHORTCHAR', 2: 'SHORTINT', 4: 'INTEGER', 8: 'LONGINT'}
		if size in m:
			return m[size]
		if size % 4 == 0:
			return f"ARRAY [untagged] {size // 4} OF INTEGER"
		return f"ARRAY [untagged] {size} OF SHORTCHAR"

	def plan_consts (self, d: Directive, env: Env, req: Requests, done_c: dict[str, str], done_ob: set[str], errnocase: bool) -> list:
		pr = self.pr
		assert pr is not None
		t = (d.opts.get('t') or ['int'])[0]
		if t not in ('int', 'set', 'char', 'ulong'):
			raise BindgenError(f"{d.where}: t={t}: unknown kind")
		mp = (d.opts.get('map') or [''])[0]
		obp, cp = (mp.split('/', 1) + [''])[:2] if mp else ('', '')
		items: list[ConstItem] = []
		excl: list[str] = []
		for it in split_items(d.body):
			if it.startswith('-'):
				excl.append(it[1:])
				continue
			m = re.match(r'^([A-Za-z_%][\w%]*)([*-]?)(?:\s*=\s*(.+))?$', it)
			if m is None:
				raise BindgenError(f"{d.where}: bad item: {it}")
			ob, mk, c = m.group(1), m.group(2), m.group(3)
			if '%' in ob:
				if c is not None:
					raise BindgenError(f"{d.where}: pattern with '=': {it}")
				cpat = cp + ob[len(obp):] if mp and ob.startswith(obp) else ob
				names = sorted(n for n in pr.macros(env) if glob_match(cpat, n))
				for n in names:
					o = obp + n[len(cp):] if mp and n.startswith(cp) else n
					items.append(ConstItem(o, mk, n, True))
			else:
				if c is None:
					c = cp + ob[len(obp):] if mp and ob.startswith(obp) else ob
				items.append(ConstItem(ob, mk, c.strip(), False))
		items = [x for x in items if not any(glob_match(e, x.c) or glob_match(e, x.ob) for e in excl)]
		macros = pr.macros(env)
		if errnocase:
			plan = []
			for x in items:
				plan.append((x, req.add(env, 'V', x.c)))
			return plan
		# skip names already emitted
		sel: list[ConstItem] = []
		here: set[str] = set()
		for x in items:
			if x.ob in here:
				continue
			here.add(x.ob)
			if x.ob in done_ob:
				if not x.pattern:
					warn(f"{d.where}: {x.ob}: already defined")
				continue
			if x.pattern:
				raw = macros.get(x.c, '')
				if raw == '' or '"' in raw or '{' in raw:
					continue
			sel.append(x)
		expd = pr.expand_names(env, [x.c for x in sel if x.c in macros])
		plan = []
		group_c = {x.c: x.ob for x in sel}
		noalias = (d.opts.get('alias') or ['yes'])[0] == 'no'
		for x in sel:
			raw = macros.get(x.c)
			alias = None
			if not noalias and raw is not None and _ident_re.match(raw) and raw != x.c:
				if raw in done_c or raw in group_c:
					alias = raw
			lit = None
			if alias is None and x.c in expd:
				lit = parse_c_literal(expd[x.c])
			vid = req.add(env, 'V', x.c) if alias is None and lit is None else 0
			plan.append([x, alias, lit, vid])
			done_ob.add(x.ob)
			done_c.setdefault(x.c, x.ob)
		plan.insert(0, ('t', t, done_c))
		return plan

	def render_consts (self, d: Directive, plan: list, req: Requests, warnings: list[str]) -> str:
		_, t, done_c = plan[0]
		entries = plan[1:]
		vals: dict[str, int] = {}
		info: list[tuple[ConstItem, str, int, bool]] = []
		bad: set[str] = set()
		for x, alias, lit, vid in entries:
			if alias is None and lit is None:
				if vid in req.bad:
					if x.pattern:
						bad.add(x.c)
						continue
					raise BindgenError(f"{d.where}: {x.c}: not a constant")
				vals[x.c] = req.get(vid, f"{d.where}: {x.c}")
			elif lit is not None:
				vals[x.c] = lit[0]
		def value_of (c: str, depth: int = 0) -> int | None:
			if depth > 10:
				return None
			if c in vals:
				return vals[c]
			for x, alias, lit, vid in entries:
				if x.c == c and alias is not None:
					return value_of(alias, depth + 1)
			# a constant of an earlier directive
			return self.cvals.get(c)
		out: list[tuple[tuple, str]] = []
		pattern = any(x.pattern for x, *_ in entries)
		emitted_here = {x.c for x, *_ in entries if x.c not in bad}
		for n, (x, alias, lit, vid) in enumerate(entries):
			if x.c in bad:
				continue
			v = value_of(x.c)
			if alias is not None and alias in bad:
				alias = None
			if alias is not None:
				target_ob = done_c.get(alias)
				if target_ob is None or (alias not in emitted_here and alias not in done_c):
					alias = None
			if v is None:
				warnings.append(f"{d.where}: {x.c}: no value")
				continue
			self.cvals[x.c] = v
			if alias is not None:
				s = f"{d.indent}{x.ob}{x.mark} = {done_c[alias]};"
			else:
				radix = lit[1] if lit is not None else 'd'
				s = f"{d.indent}{x.ob}{x.mark} = {fmt_value(v, t, radix, self.target.bits)};"
			key = (v, 1 if alias else 0, x.ob) if x.pattern else (0, 0, n)
			out.append((key, s))
		if pattern:
			# explicit items keep their order before the sorted pattern items
			expl = [s for k, s in out if k[0] == 0 and k[1] == 0 and isinstance(k[2], int)]
			pat = sorted((k, s) for k, s in out if not (k[0] == 0 and k[1] == 0 and isinstance(k[2], int)))
			return '\n'.join(expl + [s for _, s in pat])
		return '\n'.join(s for _, s in out)

	def errnocase (self, d: Directive, env: Env, plan: list, req: Requests) -> str:
		pr = self.pr
		assert pr is not None
		mod = (d.opts.get('mod') or ['Libc'])[0]
		seen: set[int] = set()
		body = []
		names = []
		for x, vid in plan:
			if vid in req.bad:
				continue
			v = req.get(vid, x.c)
			if v in seen:
				continue
			seen.add(v)
			names.append(x.ob)
			body.append((len(body) + 1, f'printf("{len(body) + 1} %s\\n", strerror({x.c}));'))
		env2 = Env(env.incs + ('string.h',), env.defs, env.pkgs)
		res, bad = pr.compile_run(env2, '', body)
		out = []
		for i, n in enumerate(names, 1):
			s = res.get(i, '')
			if len(s) > 1 and s[1].lower() == s[1]:
				s = s[0].lower() + s[1:]
			out.append(f'| {mod}.{n}: s := "{n}, {s}"')
		return '\n'.join(out) + '\n'

def const_refs (t: object) -> list[str]:
	# names of the local constants in the array lengths of a type
	r: list[str] = []
	if isinstance(t, TArray):
		for ln in t.lens:
			r += [x.val for i, x in enumerate(ln) if x.kind == 'id' and not (i > 0 and ln[i - 1].val == '.') and not (i + 1 < len(ln) and ln[i + 1].val == '.')]
		r += const_refs(t.elem)
	elif isinstance(t, TRecord):
		for f in t.fields:
			r += const_refs(f.typ)
	elif isinstance(t, TPointer):
		r += const_refs(t.base)
	return r

def check_order (mod: Module, text: str, where: str) -> None:
	# the compiler does not accept a constant before its declaration
	seen: dict[str, int] = {}
	for d in mod.decls:
		if d.name in seen:
			ln = text.count('\n', 0, d.pos) + 1
			raise BindgenError(f"{where}: {d.name} (line {ln} of the output) is declared two times")
		seen[d.name] = d.pos
	pos = {d.name: d.pos for d in mod.decls if d.kind == 'const'}
	for d in mod.decls:
		names: list[str] = []
		if d.kind == 'const':
			names = [x.val for x in d.val if x.kind == 'id']
		elif d.kind in ('type', 'var'):
			names = const_refs(d.val)
		for n in names:
			if n in pos and pos[n] > d.pos:
				ln = text.count('\n', 0, d.pos) + 1
				raise BindgenError(f"{where}: {d.name} (line {ln} of the output) uses the constant {n} before its declaration")

# ---------------------------------------------------------------- symbol check

def proc_symbols (mod: Module) -> list[tuple[str, str]]:
	# (Oberon name, C symbol) of each external procedure
	r = []
	for d in mod.decls:
		if d.kind == 'proc':
			p: ProcDecl = d.val
			if p.flag in ('ccall', 'ccall16') or mod.lib is not None:
				r.append((d.name, p.strings[-1] if p.strings else d.name))
	return r

def check_symbols (pr: Prober, conf: Conf, mod: Module) -> list[str]:
	if mod.lib is None:
		return []
	syms = proc_symbols(mod)
	if not syms:
		return []
	body = [(0, f'h = dlopen("{mod.lib}", RTLD_LAZY | RTLD_GLOBAL); if (h == NULL) {{ printf("0 %s\\n", dlerror()); return 0; }}')]
	for i, (_, c) in enumerate(syms, 1):
		body.append((i, f'printf("{i} %d\\n", dlsym(h, "{c}") != NULL);'))
	env = Env(('dlfcn.h',), (), ())
	res, bad = pr.compile_run(env, '', [(0, 'void *h;')] + body, extra=conf.ldl)
	if 0 in res:
		return [f"{mod.name}: {mod.lib}: cannot load ({res[0]}): symbol check skipped"]
	w = []
	for i, (ob, c) in enumerate(syms, 1):
		if res.get(i) != '1':
			w.append(f"{mod.name}.{ob}: symbol {c} not found in {mod.lib}")
	return w

# ---------------------------------------------------------------- generation driver

def out_dir (*parts: str) -> str:
	p = os.path.join(OUT_DIR, *parts)
	os.makedirs(p, exist_ok=True)
	return p

def write_text (path: str, text: str) -> None:
	with open(path, 'w', encoding='ascii') as fh:
		fh.write(text)

def write_odc (path: str, text: str) -> None:
	with open(path, 'wb') as fh:
		fh.write(txt2odc.txt2odc(text))

def generate (conf: Conf, cc: str, only: list[str] | None, verbose: bool, symbols: bool, signatures: bool) -> int:
	mods = [m for m in conf.modules if only is None or m in only]
	if only:
		for m in only:
			if m not in conf.modules:
				raise BindgenError(f"{m}: not in os/{conf.sub}.conf")
	# the modules before the last selected module are also made (but not
	# written), because a module can use the types of the modules it imports
	last = max(conf.modules.index(m) for m in mods) if mods else -1
	todo = conf.modules[:last + 1]
	texts: dict[str, dict[str, str]] = {}	# module -> machine -> text
	nwarn = 0
	for t in conf.targets:
		print(f"== {conf.sub} {t.machine} ({t.bits}-bit)")
		pr = Prober(cc, conf, t, verbose)
		modules: dict[str, Module] = {}
		try:
			for name in todo:
				if not os.path.exists(os.path.join(MOD_DIR, f"{name}.t")):
					if name in mods:
						warn(f"mod/{name}.t: not found")
						nwarn += 1
					continue
				g = ModuleGen(conf, t, name, pr, modules, verbose)
				res = g.generate()
				if name not in mods:
					continue
				d = out_dir(conf.sub, t.machine)
				write_text(os.path.join(d, f"{name}.txt"), res.text.replace(MACHINE, t.machine))
				if res.errnocase is not None:
					write_text(os.path.join(d, 'strerrnocase.txt'), res.errnocase)
				texts.setdefault(name, {})[t.machine] = res.text
				w = list(res.warnings)
				if symbols:
					w += check_symbols(pr, conf, res.module)
				if signatures and os.path.exists(os.path.join(HERE, 'sigcheck.py')):
					import sigcheck
					w += sigcheck.check(pr, conf, t, res.module, g)
				for x in w:
					warn(x)
				nwarn += len(w)
				print(f"   {name}")
		finally:
			pr.close()
	# merge the targets
	manifest = []
	for name, bym in texts.items():
		prim = conf.targets[0]
		dirs = ['Mod']
		ptext = bym[prim.machine]
		final = {'Mod': ptext}
		if len(conf.targets) > 1:
			sec = conf.targets[1]
			stext = bym[sec.machine]
			if stext == ptext:
				final['Mod'] = ptext.replace(MACHINE, f"{prim.machine}/{sec.machine}")
			else:
				final['Mod'] = ptext.replace(MACHINE, prim.machine)
				final['Mod64'] = stext.replace(MACHINE, sec.machine)
				dirs.append('Mod64')
		else:
			final['Mod'] = ptext.replace(MACHINE, prim.machine)
		for dd, tx in final.items():
			od = out_dir(conf.sub, dd)
			write_text(os.path.join(od, f"{name}.txt"), tx)
			write_odc(os.path.join(od, f"{name}.odc"), tx)
		manifest.append(f"{name} {' '.join(dirs)}")
	if only is None:
		write_text(os.path.join(out_dir(conf.sub), 'manifest'), '\n'.join(manifest) + '\n')
	else:
		path = os.path.join(out_dir(conf.sub), 'manifest')
		old = {}
		if os.path.exists(path):
			for line in open(path):
				a = line.split()
				if a:
					old[a[0]] = line.strip()
		for line in manifest:
			old[line.split()[0]] = line
		write_text(path, '\n'.join(old[m] for m in conf.modules if m in old) + '\n')
	print(f"output: {os.path.relpath(out_dir(conf.sub), ROOT_DIR)} ({nwarn} warnings)")
	return 0

def parse_only (conf: Conf, only: list[str] | None) -> int:
	# check template syntax for each target, without C probes
	nerr = 0
	for t in conf.targets:
		ctx = Ctx(conf, t)
		modules: dict[str, Module] = {}
		for name in conf.modules:
			if only and name not in only:
				continue
			path = os.path.join(MOD_DIR, f"{name}.t")
			where = os.path.relpath(path, HERE)
			try:
				text = expand(ctx, path)
				text, dirs = extract_directives(text, where)
				rendered: dict[int, str | None] = {}
				for k, d in enumerate(dirs):
					if d.kind == 'const':
						lst = []
						for it in split_items(d.body):
							m = re.match(r'^([A-Za-z_%][\w%]*)([*-]?)', it)
							if it.startswith('-') or m is None or '%' in it:
								continue
							lst.append(f"{d.indent}{m.group(1)}{m.group(2)} = 0;")
						rendered[k] = '\n'.join(lst)
					elif d.kind == 'types':
						lst = []
						for e in re.split(r'[;\n]', d.body):
							m = re.match(r'^\s*([A-Za-z_]\w*[*-]?)\s*=', e)
							if m:
								lst.append(f"{d.indent}{m.group(1)} = INTEGER;")
						rendered[k] = '\n'.join(lst)
					elif d.kind == 'record':
						fl, tail = RecordParser(d.body, d.where).fields(False)
						rendered[k] = f"{d.indent}{d.head} = {rrecord_text(RRecord('untagged', fl, tail))};"
					else:
						rendered[k] = None
				ftext = ModuleGen.fill(text, rendered)
				mod = parse_module(ftext, where)
				check_order(mod, ftext, where)
				modules[mod.name] = mod
				print(f"ok: {conf.sub} {t.machine} {name}")
				# compare the exported names with the committed module
				pats = []
				for d in dirs:
					if d.kind == 'const':
						mp = (d.opts.get('map') or [''])[0]
						obp = mp.split('/', 1)[0] if mp else ''
						for it in split_items(d.body):
							if '%' in it and not it.startswith('-'):
								pats.append(it.split('=')[0].rstrip('*-'))
				dd = 'Mod64' if t is not conf.targets[0] and os.path.exists(os.path.join(ROOT_DIR, conf.sub, 'Mod64', f"{name}.odc")) else 'Mod'
				old = os.path.join(ROOT_DIR, conf.sub, dd, f"{name}.odc")
				if os.path.exists(old):
					om = parse_module(odc_text(old), old)
					onames = {x.name for x in om.decls if x.mark and x.kind != 'var'}
					nnames = {x.name for x in mod.decls if x.mark and x.kind != 'var'}
					removed = sorted(n for n in onames - nnames if not any(glob_match(pt, n) for pt in pats))
					added = sorted(nnames - onames)
					for n in removed:
						u = used_by(om.name, n)
						print(f"   - {n}" + (f"  USED BY: {', '.join(u)}" if u else ''))
						if u:
							nerr += 1
					for n in added:
						print(f"   + {n}")
			except BindgenError as e:
				print(f"error: {conf.sub} {t.machine} {name}: {e}", file=sys.stderr)
				nerr += 1
	return 1 if nerr else 0

# ---------------------------------------------------------------- .odc reading and check

def odc_text (path: str) -> str:
	# text of a BlackBox document that holds one module.
	# Characters outside ASCII are stored as two bytes: low byte, then
	# (high byte + 128); read the bytes from the end to decode them.
	with open(path, 'rb') as fh:
		data = fh.read()
	start = data.find(b'MODULE ')
	if start < 0:
		raise BindgenError(f"{path}: no MODULE")
	ends = list(re.finditer(rb'END [A-Za-z_][A-Za-z0-9_]*\.', data[start:]))
	if not ends:
		raise BindgenError(f"{path}: no END")
	x = data[start:start + ends[-1].end()]
	y: list[str] = []
	hi = None
	for c in reversed(x):
		if hi is None:
			if c == 13:
				y.append('\n')
			elif c == 186:
				y.append('°')
			elif c == 2:
				pass
			elif c > 128:
				hi = c
			else:
				y.append(chr(c))
		else:
			y.append(chr(((hi + 128) % 256) * 256 + c))
			hi = None
	return ''.join(reversed(y))

def norm_ws (s: str) -> str:
	return re.sub(r'\s+', ' ', s).strip()

def type_text (t: object) -> str:
	if isinstance(t, TName):
		return f"{t.mod}.{t.name}" if t.mod else t.name
	if isinstance(t, TPointer):
		return f"POINTER{f' [{t.flag}]' if t.flag else ''} TO {type_text(t.base)}"
	if isinstance(t, TArray):
		lens = ', '.join(' '.join(x.val for x in ln) for ln in t.lens)
		return f"ARRAY{f' [{t.flag}]' if t.flag else ''} {lens + ' ' if lens else ''}OF {type_text(t.elem)}"
	if isinstance(t, TProc):
		return f"PROCEDURE{f' [{t.flag}]' if t.flag else ''} {params_text(t.params, t.result)}"
	if isinstance(t, TRecord):
		fs = '; '.join(f"{', '.join(n + m for n, m in f.names)}: {type_text(f.typ)}" for f in t.fields)
		return f"RECORD [{t.flag}] {fs} END"
	return str(t)

def params_text (params: list[Param], result: object | None) -> str:
	ps = []
	for p in params:
		mode = p.mode + ' ' if p.mode else ''
		fl = f"[{p.flag}] " if p.flag else ''
		for n in p.names:
			ps.append(f"{mode}{fl}{type_text(p.typ)}")
	r = f"({'; '.join(ps)})"
	if result is not None:
		r += f": {type_text(result)}"
	return r

def resolved (mod: Module, t: object, bits: int, depth: int = 0) -> object:
	# follow local type aliases to the base type; SYSTEM.ADDRESS is the
	# integer type of the pointer size
	while isinstance(t, TName) and depth < 20:
		if t.mod is not None and mod.imports.get(t.mod, t.mod) == 'SYSTEM' and t.name in ('ADDRESS', 'ADRINT'):
			return TName(None, 'INTEGER' if bits == 32 else 'LONGINT')
		if t.mod is None and t.name in mod.types:
			t = mod.types[t.name].val
			depth += 1
			continue
		break
	return t

def sem_text (mod: Module, t: object, ts: TypeSpace | None, bits: int) -> str:
	# text of a type for comparison: aliases are resolved; for a record,
	# only the exported fields with their offsets
	t = resolved(mod, t, bits)
	if isinstance(t, TRecord) and ts is not None:
		try:
			_, offs = ts.record_layout(mod, t)
			size = ts.info(mod, t).size
		except Exception:
			return type_text(t)
		parts = []
		k = 0
		for f in t.fields:
			for n, mk in f.names:
				if mk:
					parts.append(f"{n}{mk}@{offs[k]}: {sem_text(mod, f.typ, ts, bits)}")
				k += 1
		return f"RECORD({size}) {'; '.join(parts)} END"
	if isinstance(t, TArray):
		lens = []
		for ln in t.lens:
			try:
				lens.append(str(ts.const_value(mod, ln)) if ts else ' '.join(x.val for x in ln))
			except Exception:
				lens.append(' '.join(x.val for x in ln))
		return f"ARRAY {', '.join(lens) + ' ' if lens else ''}OF {sem_text(mod, t.elem, ts, bits)}"
	if isinstance(t, TPointer):
		return f"POINTER TO {type_text(t.base)}"
	return type_text(t)

def exports (mod: Module, ts: TypeSpace | None, amd64: bool, bits: int = 32) -> dict[str, str]:
	r: dict[str, str] = {}
	for d in mod.decls:
		if d.mark == '':
			continue
		if d.kind == 'const':
			v: object
			try:
				v = ts.eval(mod, d.val) if ts else None
			except Exception:
				v = None
			if v is None:
				v = ' '.join(t.val for t in d.val)
			r[f"CONST {d.name}"] = str(v)
		elif d.kind == 'type':
			r[f"TYPE {d.name}"] = sem_text(mod, d.val, ts, bits)
		elif d.kind == 'var':
			r[f"VAR {d.name}"] = type_text(d.val)
		elif d.kind == 'proc':
			p: ProcDecl = d.val
			fl = p.flag
			if amd64 and fl == 'ccall16':
				fl = 'ccall'
			s = f"[{fl}] " if fl else ''
			if p.strings:
				s += f"[\"{p.strings[-1]}\"] "
			r[f"PROCEDURE {d.name}"] = s + params_text(p.params, p.result)
	return r

_client_cache: dict[str, list[tuple[str, str]]] = {}

def clients (full: str) -> list[tuple[str, str]]:
	# (path, text) of the modules in the repository that import module full
	if full in _client_cache:
		return _client_cache[full]
	r = []
	key = full.encode('ascii')
	for d in sorted(os.listdir(ROOT_DIR)):
		for sd in ('Mod', 'Mod64'):
			p = os.path.join(ROOT_DIR, d, sd)
			if d == 'bindgen' or not os.path.isdir(p):
				continue
			for f in sorted(os.listdir(p)):
				if not f.endswith('.odc'):
					continue
				fp = os.path.join(p, f)
				with open(fp, 'rb') as fh:
					if key not in fh.read():
						continue
				try:
					t = odc_text(fp)
				except BindgenError:
					continue
				m = re.search(r'\bIMPORT\b(.*?);', re.sub(r'\(\*.*?\*\)', ' ', t, flags=re.S), re.S)
				if m and re.search(r'\b' + full + r'\b', m.group(1)):
					r.append((os.path.relpath(fp, ROOT_DIR), t))
	_client_cache[full] = r
	return r

def used_by (full: str, name: str) -> list[str]:
	# client modules that use full.name (with the alias of the import)
	r = []
	for path, t in clients(full):
		m = re.search(r'\bIMPORT\b(.*?);', re.sub(r'\(\*.*?\*\)', ' ', t, flags=re.S), re.S)
		aliases = {full}
		for a in m.group(1).split(','):
			a = a.strip()
			mm = re.match(r'^(\w+)\s*:=\s*(\w+)$', a)
			if mm and mm.group(2) == full:
				aliases.add(mm.group(1))
		body = re.sub(r'\(\*.*?\*\)', ' ', t, flags=re.S)
		if any(re.search(r'\b' + al + r'\s*\.\s*' + name + r'\b', body) for al in aliases):
			r.append(path)
	return r

def check (conf: Conf) -> int:
	man = os.path.join(OUT_DIR, conf.sub, 'manifest')
	if not os.path.exists(man):
		raise BindgenError(f"{man}: not found: generate first")
	cdir = out_dir(conf.sub, 'check')
	nremoved = 0
	report: list[str] = []
	amd64 = all(t.bits == 64 for t in conf.targets)
	for line in open(man):
		a = line.split()
		if not a:
			continue
		name, dirs = a[0], a[1:]
		for i, dd in enumerate(['Mod', 'Mod64'][:max(len(conf.targets), 1)]):
			gen_dir = dd if dd in dirs else 'Mod'
			gen = os.path.join(OUT_DIR, conf.sub, gen_dir, f"{name}.txt")
			old = os.path.join(ROOT_DIR, conf.sub, dd, f"{name}.odc")
			if not os.path.exists(old):
				old = os.path.join(ROOT_DIR, conf.sub, 'Mod', f"{name}.odc")
			label = f"{conf.sub}/{dd}/{name}"
			if not os.path.exists(old):
				report.append(f"{label}: new module")
				continue
			otext = odc_text(old)
			with open(gen, encoding='ascii') as fh:
				gtext = fh.read()
			bits = conf.targets[min(i, len(conf.targets) - 1)].bits
			try:
				om = parse_module(otext, old)
				gm = parse_module(gtext, gen)
			except BindgenError as e:
				report.append(f"{label}: parse error: {e}")
				continue
			oe = exports(om, ts_for(om, bits), amd64 or bits == 64, bits)
			ge = exports(gm, ts_for(gm, bits), amd64 or bits == 64, bits)
			removed = sorted(k for k in oe if k not in ge)
			added = sorted(k for k in ge if k not in oe)
			changed = sorted(k for k in oe if k in ge and norm_ws(oe[k]) != norm_ws(ge[k]))
			used = {k: used_by(om.name, k.split()[1]) for k in removed}
			nremoved += sum(1 for k in removed if used[k])
			if dd == 'Mod64' and 'Mod64' not in dirs and os.path.exists(os.path.join(ROOT_DIR, conf.sub, 'Mod64', f"{name}.odc")):
				report.append(f"{label}: module is now the same for all targets: install removes the Mod64 copy")
			if removed or added or changed:
				report.append(f"{label}: {len(removed)} removed, {len(added)} added, {len(changed)} changed")
				for k in removed:
					u = f"  USED BY: {', '.join(used[k])}" if used[k] else ''
					report.append(f"  - {k} = {oe[k]}{u}")
				for k in added:
					report.append(f"  + {k} = {ge[k]}")
				for k in changed:
					report.append(f"  ~ {k}: {oe[k]}  ->  {ge[k]}")
			else:
				report.append(f"{label}: same exports")
			o = os.path.join(cdir, f"{dd}_{name}.old.txt")
			write_text(o, otext.encode('ascii', 'replace').decode('ascii'))
			p = subprocess.run(['diff', '-u', '-w', '-B', o, gen], capture_output=True, text=True)
			write_text(os.path.join(cdir, f"{dd}_{name}.diff"), p.stdout)
	text = '\n'.join(report) + '\n'
	write_text(os.path.join(cdir, 'report.txt'), text.encode('ascii', 'replace').decode('ascii'))
	print(text, end='')
	print(f"report: {os.path.relpath(os.path.join(cdir, 'report.txt'), ROOT_DIR)}")
	if nremoved:
		print(f"error: {nremoved} removed exports are used by client modules", file=sys.stderr)
	return 1 if nremoved else 0

def ts_for (mod: Module, bits: int) -> TypeSpace:
	return TypeSpace(bits // 8, {mod.name: mod})

# ---------------------------------------------------------------- main

def main () -> int:
	ap = argparse.ArgumentParser(description='make BlackBox interface modules for Unix-like systems')
	ap.add_argument('command', choices=['gen', 'check', 'parse'], help='gen: generate; check: compare with the committed .odc; parse: check template syntax only')
	ap.add_argument('sub', nargs='?', default='', help='subsystem: Lin, Fbsd, Obsd, Nbsd (default: from the host)')
	ap.add_argument('-m', '--module', action='append', help='generate only this module (more than one is possible)')
	ap.add_argument('--modules', default='', help='generate only these modules (separated by spaces)')
	ap.add_argument('-cc', '--cc', default=os.environ.get('CC', 'cc'), help='C compiler (default: $CC or cc)')
	ap.add_argument('--no-symbols', action='store_true', help='do not check the symbols in the libraries')
	ap.add_argument('--no-signatures', action='store_true', help='do not check the procedure signatures')
	ap.add_argument('-v', '--verbose', action='store_true')
	args = ap.parse_args()
	try:
		if args.modules.split():
			args.module = (args.module or []) + args.modules.split()
		sub = args.sub or detect_sub()
		conf = read_conf(sub)
		if args.command == 'gen':
			return generate(conf, args.cc, args.module, args.verbose, not args.no_symbols, not args.no_signatures)
		if args.command == 'parse':
			return parse_only(conf, args.module)
		return check(conf)
	except BindgenError as e:
		print(f"error: {e}", file=sys.stderr)
		return 2

if __name__ == '__main__':
	# sigcheck imports bindgen: use this module, not a second copy
	sys.modules['bindgen'] = sys.modules['__main__']
	sys.exit(main())
