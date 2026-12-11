// Host build of the notebook core. Trains a task exactly like the
// TempleOS worker does and writes the final frame as a PPM image.
//
//   reference                       train every task, print a summary
//   reference TASK HIDDEN LR EPOCHS OUT.ppm [CSV]

#include <stdio.h>
#include <stdlib.h>
#include <time.h>

#include "Shim.h"

#include "../notebook/Core/Config.HC"
#include "../notebook/Core/Rng.HC"
#include "../notebook/Core/Data.HC"
#include "../notebook/Core/Mlp.HC"
#include "../notebook/Core/Train.HC"
#include "../notebook/Core/Raster.HC"
#include "../notebook/Core/Frame.HC"
#include "../notebook/Core/Presets.HC"
#include "../notebook/Core/Snapshot.HC"

static const unsigned char palette[16][3] = {
  {0x00, 0x00, 0x00}, {0x00, 0x00, 0xAA}, {0x00, 0xAA, 0x00}, {0x00, 0xAA, 0xAA},
  {0xAA, 0x00, 0x00}, {0xAA, 0x00, 0xAA}, {0xAA, 0x55, 0x00}, {0xAA, 0xAA, 0xAA},
  {0x55, 0x55, 0x55}, {0x55, 0x55, 0xFF}, {0x55, 0xFF, 0x55}, {0x55, 0xFF, 0xFF},
  {0xFF, 0x55, 0x55}, {0xFF, 0x55, 0xFF}, {0xFF, 0xFF, 0x55}, {0xFF, 0xFF, 0xFF},
};

static const char *task_names[HN_TASKS] = {"blobs", "circles", "spirals"};

static void write_ppm(const char *path) {
  FILE *f = fopen(path, "wb");
  if (!f) {
    perror(path);
    exit(1);
  }
  fprintf(f, "P6\n%d %d\n255\n", HN_FRAME_W, HN_FRAME_H);
  for (int i = 0; i < HN_FRAME_W * HN_FRAME_H; i++)
    fwrite(palette[hn_frame[i] & 15], 1, 3, f);
  fclose(f);
}

// Trains until the epoch budget runs out; returns the first epoch
// at which accuracy reached 100%, or -1.
static long train(int task, int hidden, double lr, long epochs, FILE *csv) {
  long solved = -1;
  HnTrainReset(task, hidden, lr, HN_SEED);
  for (long e = 0; e < epochs; e++) {
    HnTrainEpoch();
    if (csv)
      fprintf(csv, "%ld,%.6f,%.4f\n", hn_epoch, hn_loss, hn_acc);
    if (solved < 0 && hn_acc >= 1.0)
      solved = hn_epoch;
  }
  HnTrainMeasure();
  HnFrameDraw();
  return solved;
}

static double seconds_since(struct timespec t0) {
  struct timespec t1;
  clock_gettime(CLOCK_MONOTONIC, &t1);
  return (t1.tv_sec - t0.tv_sec) + (t1.tv_nsec - t0.tv_nsec) / 1e9;
}

static int run_all(void) {
  printf("%-8s %6s %6s %7s %9s %7s %8s %9s\n", "task", "hidden", "lr", "epochs",
         "loss", "acc", "solved", "us/epoch");
  for (int task = 0; task < HN_TASKS; task++) {
    struct timespec t0;
    char path[64];
    int hidden = HnPresetHidden(task);
    double lr = HnPresetLr(task);
    long epochs = HnPresetEpochs(task);
    clock_gettime(CLOCK_MONOTONIC, &t0);
    long solved = train(task, hidden, lr, epochs, NULL);
    double us = seconds_since(t0) * 1e6 / epochs;
    snprintf(path, sizeof path, "build/%s.ppm", task_names[task]);
    write_ppm(path);
    printf("%-8s %6d %6.3f %7ld %9.5f %6.1f%% %8ld %9.1f\n", task_names[task], hidden,
           lr, epochs, hn_loss, hn_acc * 100, solved, us);
  }
  return 0;
}

int main(int argc, char **argv) {
  if (argc == 1)
    return run_all();
  if (argc < 6) {
    fprintf(stderr, "usage: %s TASK HIDDEN LR EPOCHS OUT.ppm [CSV]\n", argv[0]);
    return 2;
  }
  FILE *csv = NULL;
  if (argc > 6 && !(csv = fopen(argv[6], "w"))) {
    perror(argv[6]);
    return 1;
  }
  long solved = train(atoi(argv[1]), atoi(argv[2]), atof(argv[3]), atol(argv[4]), csv);
  write_ppm(argv[5]);
  printf("loss %.5f acc %.1f%% solved at %ld\n", hn_loss, hn_acc * 100, solved);
  if (csv)
    fclose(csv);
  return 0;
}
