# Lesson 00-03 scratch files

Code from lesson 00-03 (GPU setup and cloud), `../docs/en.md`. Each file
started as an exact copy of one of the lesson's code blocks.

This lesson has no `ai-scripted/` folder, so `scratch/run-steps.sh 00 03`
finds no steps. The lesson is about using a GPU, and my machine doesn't have
one, so its main step can't run locally. On my machine the benchmark can only
time the CPU, so I ran it on Google Colab instead (see below).

## Files

| File | Lesson section | Changed from the lesson? |
|---|---|---|
| `00-no-gpu-no-problem.py` | No GPU? No problem. | Yes: adds `import torch` |
| `01-gpu-vs-cpu-benchmark.py` | Build It: GPU vs CPU benchmark | No |
| `01-google-collab-T4-output.out` | Option 2: Google Colab | Output from my Colab run, not code |

### 00-no-gpu-no-problem.py

Picks the device that PyTorch code should run on: `cuda` if PyTorch can see an
NVIDIA GPU, otherwise `cpu`. It then prints the choice. Later lessons use the
same line so that their code runs on either kind of machine.

The lesson shows this snippet without an import, so running it on its own
failed with `NameError: name 'torch' is not defined`. An `import torch` line
at the top fixes that.

Run from the repository root:

```bash
.venv/bin/python phases/00-setup-and-tooling/03-gpu-setup-and-cloud/scratch/00-no-gpu-no-problem.py
```

On my machine it prints `Using: cpu`, because I have no NVIDIA GPU.

### 01-gpu-vs-cpu-benchmark.py

Multiplies two random 5000 x 5000 matrices and times it:

1. On the CPU, and prints the time.
2. If a GPU is available, copies both matrices to it, multiplies them there,
   and prints the GPU time and how many times faster it was.

`torch.cuda.synchronize()` is called before and after the GPU multiply. GPU
work runs in the background, so without it the timer would stop before the
multiply had finished.

Without a GPU, only the CPU line is printed.

## Running step 01 on Google Colab

I have no GPU, so the benchmark could only show the CPU time on my machine.
To see the comparison, I ran it on Google Colab, as the lesson suggests under
"Option 2: Google Colab":

1. Open [colab.research.google.com](https://colab.research.google.com) and
   create a new notebook.
2. Choose **Runtime > Change runtime type > T4 GPU**.
3. Run `!nvidia-smi` in a cell to check that the GPU is there.
4. Paste the benchmark code into a cell and run it.

Colab already has PyTorch installed with GPU support, so nothing needs to be
installed first. The free T4 GPU isn't always available. If Colab says no GPU
is free, try again later.

## 01-google-collab-T4-output.out

A record of the Colab session: each cell's code followed by what it printed,
with lines of `=` between them.

**Cell #01** is `!nvidia-smi`. Its table shows one Tesla T4 with 15360 MiB of
memory, nothing running on it, NVIDIA driver 580.82.07 and CUDA 13.0.

**Cell #02** is the lesson's `code/gpu_check.py`, copied unchanged, rather
than `01-gpu-vs-cpu-benchmark.py`. It runs the same CPU-versus-GPU matrix
multiply, with three differences:

- It first prints the PyTorch version, the GPU's name and memory, and its
  compute capability.
- It uses 4000 x 4000 matrices instead of 5000 x 5000.
- It ends with the largest model that fits in the GPU's memory at fp16
  (2 bytes per parameter), the rule of thumb from the lesson.

What it printed:

```text
PyTorch version: 2.14.1+cu130
CUDA available: True
MPS (Apple Silicon) available: False
CUDA version: 13.0
GPU: Tesla T4
Memory: 15.6 GB
Compute capability: 7.5

=== CPU vs GPU Benchmark ===

CPU matrix multiply (4000x4000): 1.212s
GPU matrix multiply (4000x4000): 0.046s
Speedup: 26x

Estimated max model size (fp16): ~8B parameters
```

The T4 did the multiply about 26 times faster than Colab's CPU. The exact
times change from run to run, and the first GPU operation in a session
includes some start-up work, so a second run is usually a little faster.

PyTorch's 15.6 GB is a little less than the 15360 MiB that `nvidia-smi`
lists, which is about 16.1 GB (1 MiB is 1,048,576 bytes; PyTorch's GB here is
1,000,000,000 bytes). PyTorch reports the memory it can actually use, which
leaves out a part the driver keeps for itself. Dividing 15.6 GB by 2 bytes per
parameter gives about 7.8 billion parameters, printed as ~8B. That covers the weights only; running a
model also needs memory for activations, so the real limit is lower.
