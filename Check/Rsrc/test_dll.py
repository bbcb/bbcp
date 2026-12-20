"""Call the AMD64 BlackBox DLL from 64-bit Python on Windows."""

import argparse
import ctypes as ct
import sys
from pathlib import Path


class Weights(ct.Structure):
    _fields_ = [("a", ct.c_double), ("b", ct.c_float)]


class Sample(ct.Structure):
    _fields_ = [("count", ct.c_int32), ("total", ct.c_int64)]


def expect(actual, expected, label):
    if actual != expected:
        raise AssertionError(f"{label}: expected {expected!r}, got {actual!r}")


def run(dll):
    callback_type = ct.WINFUNCTYPE(ct.c_int32, ct.c_int32, ct.c_int32)

    dll.MixValues.argtypes = (
        ct.c_int64, ct.POINTER(Weights), ct.c_int32, ct.POINTER(ct.c_double)
    )
    dll.MixValues.restype = None
    dll.WeightedSum.argtypes = (ct.c_int32,) * 6
    dll.WeightedSum.restype = ct.c_int64
    dll.Accumulate.argtypes = (
        ct.POINTER(Sample), ct.c_int32, ct.POINTER(ct.c_int64)
    )
    dll.Accumulate.restype = None
    dll.ScaleBuffer.argtypes = (ct.POINTER(ct.c_int32), ct.c_int32, ct.c_int32)
    dll.ScaleBuffer.restype = ct.c_int64
    dll.ApplyTransform.argtypes = (callback_type, ct.c_int32, ct.c_int32)
    dll.ApplyTransform.restype = ct.c_int32

    expect((ct.sizeof(Weights), Weights.b.offset), (16, 8), "Weights layout")
    expect((ct.sizeof(Sample), Sample.total.offset), (16, 8), "Sample layout")

    wide = 2**40 + 11
    weights = Weights(0.25, -1.5)
    result = ct.c_double()
    dll.MixValues(wide, ct.byref(weights), -3, ct.byref(result))
    expect(result.value, wide + 4.75, "MixValues")
    expect((weights.a, weights.b), (0.25, -1.5), "IN weights")

    expect(dll.WeightedSum(1, -2, 3, -4, 500_000_000, -6), 2_499_999_954,
           "WeightedSum with stack arguments")

    sample = Sample(7, 2**40)
    total = ct.c_int64()
    dll.Accumulate(ct.byref(sample), -17, ct.byref(total))
    expect((sample.count, sample.total, total.value), (8, 2**40 - 17, 2**40 - 17),
           "Accumulate")
    dll.Accumulate(ct.byref(sample), 2, ct.byref(total))
    expect((sample.count, sample.total, total.value), (9, 2**40 - 15, 2**40 - 15),
           "Accumulate again")

    values = (ct.c_int32 * 5)(4, -1, 7, 2, 99)
    expect(dll.ScaleBuffer(values, 4, -3), -36, "ScaleBuffer result")
    expect(list(values), [-12, 3, -21, -6, 99], "ScaleBuffer contents and sentinel")
    expect(dll.ScaleBuffer(None, 0, 5), 0, "Empty buffer")
    large = (ct.c_int32 * 2)(1_500_000_000, 1_500_000_000)
    expect(dll.ScaleBuffer(large, 2, 1), 3_000_000_000, "64-bit sum")

    seen = []

    @callback_type
    def transform(value, context):
        seen.append((value, context))
        return value * 2 + context

    expect(dll.ApplyTransform(transform, -6, 23), 11, "ApplyTransform result")
    expect(seen, [(-6, 23)], "ApplyTransform arguments")
    expect(dll.ApplyTransform(callback_type(), 7, 99), 7, "Null callback")


def main():
    default_dll = "CheckAMD64Dll.dll"
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dll", nargs="?", type=Path, default=default_dll)
    args = parser.parse_args()

    if sys.platform != "win32" or ct.sizeof(ct.c_void_p) != 8:
        parser.error("Use 64-bit Windows Python.")
    run(ct.WinDLL(str(args.dll.resolve(strict=True))))
    print("PASS: MixValues, WeightedSum, Accumulate, ScaleBuffer, ApplyTransform")


if __name__ == "__main__":
    main()
