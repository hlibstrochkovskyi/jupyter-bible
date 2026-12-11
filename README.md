# jupyter-bible

A neural network that trains inside a text file. In TempleOS.

![demo](media/demo.gif)

Open `HolyNotebook.DD` in the TempleOS editor. Click `[ TRAIN ]` in the middle
of the text. A tiny MLP learns to untangle two spirals right there between
the lines, in 16 colours, while the loss chart crawls down. Hit `[ SAVE ]`,
close the file, reboot the machine, open it again. The picture is still there,
and so are the weights, because they were written back into the file as
HolyC source.

Inside TempleOS there is no browser, no Python, no libraries. Just the one file.

## Three toys

![blobs, circles, spirals](media/tasks.png)

Blobs (a straight line will do), circles (needs a hidden layer), spirals (the
hard one, ~490 epochs). Plus knobs for hidden size, learning rate and speed,
and STEP / RESET for when you want to watch it think one epoch at a time.

## How the trick works

- **The file is the program.** Buttons are DolDoc `$MA$` macros. The first
  click `#include`s the very file you are looking at into the kernel task;
  the code lives in a collapsed `Kernel` tree at the bottom.
- **The plots are a sprite.** One bitmap sprite sits in the document and the
  worker overwrites its pixels in place, ~23 times a second. The editor just
  redraws what it thinks is a picture.
- **Training runs on the second core**, so the editor never stutters.
- **SAVE rewrites the file's own source**: weights go out as raw 64-bit
  patterns inside `HnStateLoad()`, which compiles back in next time.

![after a reboot](media/baked.png)

## Things TempleOS taught us

- `$MA$` buttons close the document by default. Ask for `$MA-X$`.
- Global variables start with whatever was in RAM. Only AOT globals are zeroed.
- The HolyC lexer reads one token ahead, so a command right after the
  `#include` that defines it is "undefined". Wrap it in `ExePrint`.
- It cannot read files from an ISO9660 CD. Files go in on a FAT32 disk.
- Screenshots of planar VGA come out striped with half-written bit planes.
  The demo recorder reads the finished frame straight out of guest RAM instead.

## Run it

```sh
make preview      # train all three toys on the host, same code, PNGs in build/
make install      # put TempleOS 5.03 at vm/TempleOS.ISO first
make vm           # boot it (QEMU in Docker if the host has none, VNC :5900)
make push         # copy a fresh notebook in, then Ed("HolyNotebook.DD");
make demo         # replay the scene and record build/demo.mp4
```

The math in `notebook/Core` is written in the slice of HolyC that is also C,
so `host/` compiles it with gcc and checks it before it ever touches the VM.
`notebook/Temple` is the TempleOS glue, `tools/` builds the one file and
drives the VM.
