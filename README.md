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

## The interface

<table>
<tr>
<td width="50%"><img src="media/fresh.png" alt="the notebook as you open it"></td>
<td width="50%"><img src="media/training.png" alt="training in progress"></td>
</tr>
<tr>
<td>What you open. Looks like a text file with some underlined words.</td>
<td>Click one. Epoch 189, the spiral is starting to curl.</td>
</tr>
<tr>
<td><img src="media/kernel.png" alt="the Kernel tree unfolded"></td>
<td><img src="media/code.png" alt="backprop and Adam in HolyC"></td>
</tr>
<tr>
<td>Unfold <code>+] Kernel</code> at the bottom: the whole engine lives in the same file.</td>
<td>Backprop and Adam, in HolyC, in the editor, one scroll below the buttons.</td>
</tr>
</table>

- **Task / Hidden / Rate / Speed** pick the setup, `[>this<]` is the chosen one.
- **TRAIN / PAUSE**, **STEP** one epoch, **RESET** the weights, **SAVE** it all into the file.
- The green line is live status, the map shows what the net thinks of every
  point of the plane, the chart is loss (red, log scale) and accuracy (green).
- **Last run** is what SAVE baked in, so you know what you are looking at after a reboot.

## Three toys

![blobs, circles, spirals](media/tasks.png)

Blobs (a straight line will do), circles (needs a hidden layer), spirals (the
hard one, ~490 epochs).

## How the trick works

- **The file is the program.** Buttons are DolDoc `$MA$` macros. The first
  click `#include`s the very file you are looking at into the kernel task.
- **The plots are a sprite.** One bitmap sprite sits in the document and the
  worker overwrites its pixels in place, ~23 times a second. The editor just
  redraws what it thinks is a picture.
- **Training runs on the second core**, so the editor never stutters.
- **SAVE rewrites the file's own source**: weights go out as raw 64-bit
  patterns inside `HnStateLoad()`, which compiles back in next time.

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
