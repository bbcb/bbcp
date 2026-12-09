#! /usr/bin/env python3
#
# Unit tests for bindgen (no C compiler is necessary).
#
#	python3 -m unittest discover -s test

import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))

import bindgen as bg
import txt2odc

def conf (sub='Lin', bits=(32, 64)):
	targets = [bg.Target('i386' if b == 32 else 'amd64', b, [], None) for b in bits]
	return bg.Conf(sub, 'TestOS', targets, {'c': 'libc.so.6'}, [], [])

class FakeReq:
	# results of C probes for the record layout tests
	def __init__ (self, values):
		self.res = values
		self.bad = set()

	def get (self, i, what):
		return self.res[i]

class Numbers (unittest.TestCase):
	def test_mkset (self):
		self.assertEqual(bg.mkset(0), '{}')
		self.assertEqual(bg.mkset(1), '{0}')
		self.assertEqual(bg.mkset(0b110), '{1,2}')
		self.assertEqual(bg.mkset(0b1011101), '{0,2..4,6}')
		self.assertEqual(bg.mkset(0x80000000), '{31}')

	def test_literal (self):
		self.assertEqual(bg.parse_c_literal('0x5421'), (0x5421, 'x'))
		self.assertEqual(bg.parse_c_literal('010'), (8, 'o'))
		self.assertEqual(bg.parse_c_literal('(1024)'), (1024, 'd'))
		self.assertEqual(bg.parse_c_literal('9600U'), (9600, 'd'))
		self.assertIsNone(bg.parse_c_literal('(-1)'))
		self.assertIsNone(bg.parse_c_literal('FOO'))
		self.assertIsNone(bg.parse_c_literal('(1 << 2)'))

	def test_format (self):
		self.assertEqual(bg.fmt_value(5, 'int'), '5')
		self.assertEqual(bg.fmt_value(-1, 'int'), '-1')
		self.assertEqual(bg.fmt_value(0x5421, 'int', 'x'), '5421H')
		self.assertEqual(bg.fmt_value(0xFF08, 'int', 'x'), '0FF08H')
		self.assertEqual(bg.fmt_value(0x80000000, 'int'), '80000000H')
		self.assertEqual(bg.fmt_value(0x8004667E, 'ulong', 'd', 64), '2147772030')
		self.assertEqual(bg.fmt_value(0x8004667E, 'ulong', 'd', 32), '8004667EH')
		self.assertEqual(bg.fmt_value(6, 'set'), '{1,2}')
		self.assertEqual(bg.fmt_value(-0x80000000, 'set'), '{31}')
		self.assertEqual(bg.fmt_value(0x41, 'char'), '41X')
		with self.assertRaises(bg.BindgenError):
			bg.fmt_value(1 << 33, 'set')

class Template (unittest.TestCase):
	def expand (self, text, sub='Lin', bits=32):
		c = conf(sub)
		t = [x for x in c.targets if x.bits == bits][0]
		with tempfile.NamedTemporaryFile('w', suffix='.t', delete=False) as fh:
			fh.write(text)
		try:
			return bg.expand(bg.Ctx(c, t), fh.name)
		finally:
			os.remove(fh.name)

	def test_conditions (self):
		src = 'a\n@@if os=Lin bits=64@@\nb\n@@elif os=Lin@@\nc\n@@else@@\nd\n@@endif@@\ne'
		self.assertEqual(self.expand(src, 'Lin', 64), 'a\nb\ne')
		self.assertEqual(self.expand(src, 'Lin', 32), 'a\nc\ne')
		self.assertEqual(self.expand(src, 'Fbsd', 64), 'a\nd\ne')
		self.assertEqual(self.expand('@@if os!=Lin|Fbsd@@\nx\n@@endif@@', 'Fbsd'), '')

	def test_inline (self):
		self.assertEqual(self.expand('MODULE @@sub@@Libc ["@@lib c@@"]; @@osname@@'),
			'MODULE LinLibc ["libc.so.6"]; TestOS')
		with self.assertRaises(bg.BindgenError):
			self.expand('@@lib nolib@@')

	def test_unbalanced (self):
		with self.assertRaises(bg.BindgenError):
			self.expand('@@if os=Lin@@\nx')
		with self.assertRaises(bg.BindgenError):
			self.expand('@@endif@@')

	def test_directives (self):
		text = 'CONST\n\t\t@@const t=set inc=a.h,b.h: X*, Y%*, -YZ@@\n\tTYPE\n\t@@record R* c="struct r"@@\n\t\ta: INTEGER;\n\t@@endrecord@@\nEND'
		out, dirs = bg.extract_directives(text, 'x')
		self.assertEqual([d.kind for d in dirs], ['const', 'record'])
		self.assertEqual(dirs[0].indent, '\t\t')
		self.assertEqual(bg.opt_list(dirs[0].opts, 'inc'), ['a.h', 'b.h'])
		self.assertEqual(bg.split_items(dirs[0].body), ['X*', 'Y%*', '-YZ'])
		self.assertEqual(dirs[1].head, 'R*')
		self.assertEqual(dirs[1].opts['c'], ['struct r'])
		self.assertEqual(out, 'CONST\n\x000\x00\n\tTYPE\n\x001\x00\nEND')
		filled = bg.ModuleGen.fill(out, {0: None, 1: '\tR* = INTEGER;'})
		self.assertEqual(filled, 'CONST\n\tTYPE\n\tR* = INTEGER;\nEND')

	def test_glob (self):
		self.assertTrue(bg.glob_match('SIG%', 'SIGINT'))
		self.assertFalse(bg.glob_match('SIG%', 'XSIGINT'))
		self.assertTrue(bg.glob_match('B1%', 'B110'))

MODULE = '''MODULE LinX ["libx.so"];
	IMPORT SYSTEM, L := LinLibc;
	CONST
		N* = 4; M = N * 2 + 1; S* = {0, 2..3}; H* = 0FFH;
	TYPE
		P* = POINTER [untagged] TO ARRAY [untagged] OF SHORTCHAR;
		A* = ARRAY [untagged] N OF INTEGER;
		R* = RECORD [untagged] a*: SHORTCHAR; b*: INTEGER; c: SHORTINT END;
		U* = RECORD [union] x*: LONGINT; y*: SHORTCHAR END;
		R8* = RECORD [align8] a*: INTEGER; b*: LONGINT END;
		Q* = RECORD [untagged] a*: INTEGER; b*: LONGINT; s: ARRAY [untagged] M OF BYTE END;
	PROCEDURE [ccall] f* (x: INTEGER; VAR y: R; IN z: ARRAY OF CHAR): P;
	PROCEDURE [ccall16] g* ["real_g"] (VAR [nil] p: SYSTEM.ADDRESS);
END LinX.'''

class Parser (unittest.TestCase):
	def test_module (self):
		m = bg.parse_module(MODULE, 'm')
		self.assertEqual(m.name, 'LinX')
		self.assertEqual(m.lib, 'libx.so')
		self.assertEqual(m.imports, {'SYSTEM': 'SYSTEM', 'L': 'LinLibc'})
		self.assertEqual(set(m.consts), {'N', 'M', 'S', 'H'})
		self.assertEqual(set(m.procs), {'f', 'g'})
		self.assertEqual(m.procs['g'].val.strings, ['real_g'])
		self.assertEqual(bg.proc_symbols(m), [('f', 'f'), ('g', 'real_g')])

	def test_layout (self):
		m = bg.parse_module(MODULE, 'm')
		for bits in (32, 64):
			ts = bg.TypeSpace(bits // 8, {m.name: m})
			self.assertEqual(ts.lookup_const(m, bg.TName(None, 'M')), 9)
			self.assertEqual(ts.lookup_const(m, bg.TName(None, 'S')), 0b1101)
			self.assertEqual(ts.lookup_const(m, bg.TName(None, 'H')), 255)
			info = lambda n: ts.info(m, bg.TName(None, n))
			self.assertEqual(info('P').size, bits // 8)
			self.assertEqual(info('A').size, 16)
			self.assertEqual((info('R').size, info('R').align), (12, 4))
			self.assertEqual(info('U').size, 8)
			# [untagged]: 8-byte fields are aligned to 4
			self.assertEqual(ts.record_layout(m, m.types['Q'].val)[1], [0, 4, 12])
			self.assertEqual(info('Q').size, 24)
			# [align8]: 8-byte fields are aligned to 8
			self.assertEqual(ts.record_layout(m, m.types['R8'].val)[1], [0, 8])
			self.assertEqual(info('R8').size, 16)

	def test_errors (self):
		with self.assertRaises(bg.ParseError):
			bg.parse_module('MODULE X; CONST a = ; END X.', 'm')

class Records (unittest.TestCase):
	def gen (self, body, offsets, sizes, csize, flag='untagged', bits=64):
		# offsets, sizes: C member -> value
		m = bg.parse_module('MODULE LinT; TYPE int = INTEGER; long = LONGINT; END LinT.', 't')
		d = bg.Directive('record', {}, body, '\t\t', 't:1', head='T*')
		fl, tail = bg.RecordParser(body, 't:1').fields(False)
		g = bg.GenRecord('T', '*', 'struct t', bg.Env((), (), ()), bg.RRecord(flag, fl, tail), d)
		req = bg.Requests()
		bg.record_requests(g, req)
		values = {g.size_id: csize}
		for path, (oid, sid) in g.fids.items():
			values[oid] = offsets[path]
			values[sid] = sizes[path]
		ts = bg.TypeSpace(bits // 8, {m.name: m})
		lay = bg.Layouter(ts, m, FakeReq(values), {'T': g})
		lay.layout(g)
		return g

	def test_pads (self):
		g = self.gen('a*: int;\nb*: long; (* comment *)\n', {'a': 0, 'b': 8}, {'a': 4, 'b': 8}, 24)
		self.assertEqual(g.info.size, 24)
		self.assertEqual(g.text, '\t\tT* = RECORD [untagged]\n'
			'\t\t\ta*: int;\n'
			'\t\t\tpad0: ARRAY [untagged] 4 OF BYTE;\n'
			'\t\t\tb*: long; (* comment *)\n'
			'\t\t\tpad1: ARRAY [untagged] 8 OF BYTE;\n'
			'\t\tEND;')

	def test_sort (self):
		# the C order is b, a: the fields are sorted by the C offsets
		g = self.gen('a*: int;\nb*: int;\n', {'a': 4, 'b': 0}, {'a': 4, 'b': 4}, 8)
		self.assertLess(g.text.index('b*'), g.text.index('a*'))

	def test_align8 (self):
		g = self.gen('a*: int;\nb*: long;\n', {'a': 0, 'b': 8}, {'a': 4, 'b': 8}, 16, flag='align8')
		self.assertNotIn('pad', g.text)

	def test_size_error (self):
		with self.assertRaises(bg.BindgenError):
			self.gen('a*: int;\n', {'a': 0}, {'a': 8}, 8)

	def test_offset_error (self):
		# C offset before the Oberon offset
		with self.assertRaises(bg.BindgenError):
			self.gen('a*: long;\nb*: int;\n', {'a': 0, 'b': 4}, {'a': 8, 'b': 4}, 16)

	def test_nested (self):
		body = 'u*: RECORD [union] @ un\n\tx*: int;\n\ty*: long;\nEND;\n'
		g = self.gen(body, {'un': 0, 'un.x': 0, 'un.y': 0}, {'un': 8, 'un.x': 4, 'un.y': 8}, 8)
		self.assertIn('u*: RECORD [union]', g.text)
		self.assertEqual(g.info.size, 8)

class Signatures (unittest.TestCase):
	def test_function_type (self):
		import sigcheck as sc
		self.assertEqual(sc.split_function_type('int (const char *, int, ...)'), ('int', ['const char *', 'int', '...']))
		self.assertEqual(sc.split_function_type('void (void)'), ('void', []))
		self.assertEqual(sc.split_function_type('gulong (gpointer, void (*)(int, int), int)'), ('gulong', ['gpointer', 'void (*)(int, int)', 'int']))
		self.assertIsNone(sc.split_function_type('void (*(int))(int)'))

	def test_compatible (self):
		import sigcheck as sc
		self.assertIsNone(sc.compatible(('ptr', 8), ('int', 8), 8, False))
		self.assertEqual(sc.compatible(('int', 4), ('int', 8), 8, False), 'size')
		self.assertEqual(sc.compatible(('int', 4), ('float', 8), 8, False), 'real and integer')
		self.assertEqual(sc.compatible(('int', 1), ('int', 4), 8, False), 'narrow')
		self.assertIsNone(sc.compatible(('int', 4), ('int', 8), 8, True))
		self.assertEqual(sc.compatible(('int', 8), ('int', 4), 8, True), 'size')

class Order (unittest.TestCase):
	def test_const_before_use (self):
		t = 'MODULE X; TYPE A = ARRAY N OF INTEGER; CONST N = 4; END X.'
		with self.assertRaises(bg.BindgenError):
			bg.check_order(bg.parse_module(t, 'x'), t, 'x')
		t = 'MODULE X; CONST N = 4; N = 5; END X.'
		with self.assertRaises(bg.BindgenError):
			bg.check_order(bg.parse_module(t, 'x'), t, 'x')

GLIBCONFIG64 = """#define G_HAVE_GINT64 1
typedef signed long gint64;
typedef unsigned long guint64;
#define G_GINT64_CONSTANT(val)	(val##L)
#define G_GUINT64_CONSTANT(val)	(val##UL)
#define G_GINT64_MODIFIER "l"
#define G_GINT64_FORMAT "li"
#define G_GUINT64_FORMAT "lu"
#define GLIB_SIZEOF_VOID_P 8
#define GLIB_SIZEOF_LONG   8
#define GLIB_SIZEOF_SIZE_T 8
#define GLIB_SIZEOF_SSIZE_T 8
typedef signed long gssize;
"""

class GlibConfig32 (unittest.TestCase):
	def prober (self, bits):
		c = conf('Nbsd', (bits,))
		return bg.Prober('cc', c, c.targets[0], False)

	def test_copy (self):
		with tempfile.TemporaryDirectory() as d:
			with open(os.path.join(d, 'glibconfig.h'), 'w') as f:
				f.write(GLIBCONFIG64)
			pr = self.prober(32)
			try:
				flags = pr.glibconfig32(['-pthread', '-I' + d])
				self.assertEqual(flags[1:], ['-pthread', '-I' + d])
				with open(os.path.join(flags[0][2:], 'glibconfig.h')) as f:
					t = f.read()
				self.assertIn('typedef signed long long gint64;', t)
				self.assertIn('typedef unsigned long long guint64;', t)
				self.assertIn('#define GLIB_SIZEOF_VOID_P 4', t)
				self.assertIn('#define GLIB_SIZEOF_SSIZE_T 4', t)
				self.assertIn('(val##ULL)', t)
				self.assertIn('typedef signed long gssize;', t)
			finally:
				pr.close()

	def test_unchanged (self):
		with tempfile.TemporaryDirectory() as d:
			with open(os.path.join(d, 'glibconfig.h'), 'w') as f:
				f.write(GLIBCONFIG64)
			for bits, text in ((64, GLIBCONFIG64), (32, GLIBCONFIG64.replace(' 8\n', ' 4\n'))):
				with open(os.path.join(d, 'glibconfig.h'), 'w') as f:
					f.write(text)
				pr = self.prober(bits)
				try:
					self.assertEqual(pr.glibconfig32(['-I' + d]), ['-I' + d])
				finally:
					pr.close()

class Odc (unittest.TestCase):
	def test_roundtrip (self):
		text = 'MODULE LinX;\n\n\t(* comment *)\n\nEND LinX.'
		with tempfile.NamedTemporaryFile(suffix='.odc', delete=False) as fh:
			fh.write(txt2odc.txt2odc(text))
		try:
			self.assertEqual(bg.odc_text(fh.name), text)
		finally:
			os.remove(fh.name)

if __name__ == '__main__':
	unittest.main()
