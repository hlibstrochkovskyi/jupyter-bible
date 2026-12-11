// Sizes, ids and colours shared by the TempleOS notebook and the host build.
//
// Everything under Core/ is written in the common subset of HolyC and C:
// no ?:, no continue, no casts, no function macros, locals at the top of
// each function, and parentheses around every shift or bit operation
// (HolyC binds << and & tighter than + and *).
// Give every global scalar an initializer: JIT-compiled globals in
// TempleOS start with whatever was in memory, only AOT ones are zeroed.

#define HN_PI		3.14159265358979

#define HN_TASK_BLOBS	0
#define HN_TASK_CIRCLES	1
#define HN_TASK_SPIRALS	2
#define HN_TASKS	3

#define HN_MAX_POINTS	256
#define HN_MAX_HIDDEN	16
#define HN_MAX_PARAMS	337	// hidden^2 + 5*hidden + 1 for hidden=16
#define HN_HISTORY	144	// one loss sample per chart column

// Frame layout: decision map on the left, loss chart on the right.
// Width stays a multiple of 8 because TempleOS bitmaps are 8-aligned.
#define HN_FRAME_W	288
#define HN_FRAME_H	136
#define HN_MAP_X	4
#define HN_MAP_Y	4
#define HN_MAP_SIZE	128
#define HN_MAP_CELLS	64	// map is computed at 64x64 and drawn 2x
#define HN_MAP_RANGE	1.2	// map shows [-range, range] on both axes
#define HN_MAP_TINT	11	// max dither level of 16, keeps points readable
#define HN_CHART_X	140
#define HN_CHART_Y	4
#define HN_CHART_W	HN_HISTORY
#define HN_CHART_H	128
#define HN_CHART_LOSS_MIN	0.0001

// TempleOS palette indices.
#define HN_BLACK	0
#define HN_BLUE		1
#define HN_GREEN	2
#define HN_CYAN		3
#define HN_RED		4
#define HN_PURPLE	5
#define HN_BROWN	6
#define HN_LTGRAY	7
#define HN_DKGRAY	8
#define HN_LTBLUE	9
#define HN_LTGREEN	10
#define HN_LTCYAN	11
#define HN_LTRED	12
#define HN_LTPURPLE	13
#define HN_YELLOW	14
#define HN_WHITE	15
