// Lets notebook/Core/*.HC compile as C on the host.
// Maps HolyC types and kernel math routines onto their C counterparts.

#ifndef HN_SHIM_H
#define HN_SHIM_H

#include <math.h>
#include <stdint.h>
#include <string.h>

typedef void U0;
typedef uint8_t U8;
typedef int64_t I64;
typedef uint64_t U64;
typedef double F64;
typedef int64_t Bool;

#define TRUE 1
#define FALSE 0

static inline F64 Exp(F64 x) { return exp(x); }
static inline F64 Ln(F64 x) { return log(x); }
static inline F64 Sqrt(F64 x) { return sqrt(x); }
static inline F64 Sin(F64 x) { return sin(x); }
static inline F64 Cos(F64 x) { return cos(x); }
static inline F64 Abs(F64 x) { return fabs(x); }
static inline F64 ToF64(I64 x) { return (F64)x; }
static inline I64 ToI64(F64 x) { return (I64)x; }
static inline U8 *MemCpy(void *dst, const void *src, I64 n) { return memcpy(dst, src, n); }

#endif
