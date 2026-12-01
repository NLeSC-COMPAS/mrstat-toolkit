# NeuralBloch.jl

NeuralBloch.jl runs the NeuralBloch network on NVIDIA GPUs with TensorRT.
The network is a surrogate for the simulation of MR signals.
From T₁, T₂ and B₁ of each voxel, it predicts the signal and its derivatives
with respect to T₁ and T₂, the signal alone, or the signal's coefficients in
the network's low-rank basis. Each comes from its own TensorRT engine, which
computes only that.

The trained network comes as a model bundle. The bundle has an ONNX file for
each of these three predictions, the RF tables of the training sequence, and
a card that describes them. The `export_bundle` script of NeuralBloch writes
the bundle. The package does not install a bundle. On your machine, the
package does these steps automatically:

1. **Compile.** g++ compiles the C++ code of the package (`csrc/`) against
   your TensorRT. This occurs one time for each TensorRT version.
2. **Build.** A subprocess builds a TensorRT engine for your GPU from each
   ONNX file. This occurs one time for each GPU model and engine setting.
3. **Predict.** `predict!` runs the engine for what you ask on your GPU
   arrays. It writes the results directly into output arrays that you own,
   without copies.

A cache keeps the results of steps 1 and 2. You can delete the cache at any
time. For more information, see [`architecture.md`](architecture.md).

## Requirements

- Linux on x86_64, an NVIDIA GPU with a working driver, and Julia 1.12.
- TensorRT, the CUDA runtime headers and g++, from the NVIDIA CUDA
  repository. On Debian or Ubuntu, run:

  ```sh
  sudo apt-get install libnvinfer11 libnvonnxparsers11 libnvinfer-headers-dev \
      libnvonnxparsers-dev cuda-cudart-dev-13-3 cuda-crt-13-3 g++
  ```

  On RHEL or Fedora, use `dnf` and the `-devel` names, and `gcc-c++`.
  Replace `13-3` with the CUDA version of your TensorRT packages (look for
  `+cuda13.3` in `apt-cache policy libnvinfer11`).

The package does not install these packages for you. To examine your system,
run `NeuralBloch.versioninfo()`. It shows the install command for each
missing package.

### Without root access

If you cannot use `sudo`, install TensorRT and the CUDA runtime headers from
conda-forge into a folder that you own, and point the package at that folder
with the environment variable `TENSORRT_ROOT`. The package looks in
`$TENSORRT_ROOT/include`, `$TENSORRT_ROOT/targets/x86_64-linux/include` and
`$TENSORRT_ROOT/lib` before the system directories. You need no
`LD_LIBRARY_PATH`. The compiled code records where the libraries are.

This example uses [pixi](https://pixi.sh). Any conda-compatible tool works
the same way.

1. Choose the CUDA version. Your GPU driver limits it. Run `nvidia-smi` and
   read the CUDA version in the top right (`CUDA Version` or
   `CUDA UMD Version`), for example 13.3. Use exactly that major and minor
   version, as `13.3.*`. With `13.*` or `12.*`, pixi installs the newest
   CUDA of that major, which can be newer than your driver. A TensorRT for
   CUDA 13 does not run on a driver for CUDA 12.x at all.

2. Make a folder with this `pixi.toml`:

   ```toml
   [workspace]
   name = "tensorrt"
   channels = ["conda-forge"]
   platforms = ["linux-64"]

   [dependencies]
   cuda-version = "13.3.*"        # from step 1
   libnvinfer = "11.*"
   libnvinfer-devel = "11.*"
   libnvonnxparser = "11.*"
   libnvonnxparser-devel = "11.*"
   cuda-cudart-dev = "*"
   ```

3. Install the packages, and set `TENSORRT_ROOT` to the environment:

   ```sh
   cd /path/to/that/folder
   pixi install
   export TENSORRT_ROOT=$PWD/.pixi/envs/default
   ```

   Add the `export` line to your `~/.bashrc` so that each new Julia session
   finds TensorRT. Do not start Julia through `pixi run` or `pixi shell`.
   They are not necessary, and they can put conda's compiler on the `PATH`.

4. Start Julia and run `NeuralBloch.versioninfo()`. It must show the
   folder of `TENSORRT_ROOT` for the TensorRT library, the ONNX parser, the
   TensorRT headers and the CUDA headers.

The package uses the system g++ (8 or newer). If your system has no g++,
add `gxx = "*"` to the dependencies and put `$TENSORRT_ROOT/bin` on the
`PATH`.

## Installation

The package is not in the Julia General registry. Add it with the URL or
the local path of its git repository. You also need CUDACore.jl for GPU
arrays.

```julia
using Pkg
Pkg.add(url = "/path/to/NeuralBloch.jl")
Pkg.add("CUDACore")
```

After that, the package does not need the network. If your GPU nodes do not
have internet access, run `Pkg.add` (or `Pkg.instantiate`) on a login node
that shares the Julia depot.

You also need a model bundle. To generate it, run these commands in
[`python/neuralbloch`](../../python/neuralbloch/README.md). The training needs
an NVIDIA GPU.

```sh
uv run neuralbloch generate
uv run neuralbloch train
uv run neuralbloch export-onnx
uv run neuralbloch export-bundle
```

The last command writes the bundle to `outputs/bundle`. Give this folder to
`Model`.

## Quick start

This example shows the complete workflow. Run it as one script.

```julia
using NeuralBloch, CUDACore

# 1. Make the engine. The first time, this compiles the C++ code and builds
#  the engines. After that, it uses the cache.
engine = Engine(Model("/path/to/bundle"))

# Optional: check the model
NeuralBloch.ntr(engine)             # 600 readouts for each voxel
NeuralBloch.rank(engine)            # 16 basis coefficients for each voxel
NeuralBloch.batchprofile(engine)    # (min = 1, opt = 14400, max = 40000) voxels in each call
NeuralBloch.sequence(engine)        # the FISP3D sequence of the training data

# 2. Make the inputs: one GPU vector of Float32 for each parameter.
#    T₁ and T₂ are in seconds. B₁ is relative to nominal.
p = (T₁ = CuArray(Float32[1.0, 0.8, 2.0]),
     T₂ = CuArray(Float32[0.1, 0.05, 0.3]),
     B₁ = CuArray(Float32[1.0, 0.95, 1.1]))

# 3. Predict into new arrays. The target says what to compute.
out = predict(engine, p)                                # (; signal, ∂T₁, ∂T₂), each 600×3
sig = predict(engine, p; target = :signal)              # (; signal) only, much faster
coef = predict(engine, p; target = :coeffs)       # (; coeffs), 16×3
signal = Array(out.signal)                              # Copy to the CPU. This waits for the GPU.

# 4. Or predict into the existing arrays again and again.
out = outputs(engine, 3)                                # or outputs(engine, 3; target = :signal)
for iteration in 1:10
    predict!(out, engine, p)                            # Writes into out.
end

# 5. Release the GPU memory now. If you do not do this, the garbage collector releases it later.
close(engine)
```

Notes:

- The signal and its derivatives are each a `CuMatrix{ComplexF32}`, indexed
  `[readout, voxel]`, at unit proton density. ∂T₁ and ∂T₂ are per second.
  They are not scaled.
- The coefficients are a `CuMatrix{Float32}`, indexed `[coefficient, voxel]`.
  They are the coordinates of the signal in the rank-16 basis of the network.
  The bundle does not include the basis.
- `predict!` calculates what its outputs ask for: `(; signal, ∂T₁, ∂T₂)` in
  any order, `(; signal)` or `(; coeffs)`.
- The input can be any object with the properties `T₁`, `T₂` and `B₁`.
- For more information about a function, use the Julia help, for example
  `?predict!`.

## Accuracy and speed

The reference is the simulation that made the training data: the FISP3D EPG
simulation of BlochSimulators.jl, with exact forward-sensitivity derivatives.
Against this reference, the normalized mean absolute error over the training
domain is 1.21 % for the signal, 0.70 % for ∂T₁ and 1.15 % for ∂T₂.

On an RTX 2080 Ti, `predict!` takes these times:

| Voxels | Signal and derivatives | Signal | Coefficients |
|---|---|---|---|
| 14400 | 1.28 ms | 0.29 ms | 0.13 ms |
| 40000 | 3.47 ms | 0.79 ms | 0.37 ms |

These values are for `fisp600-rank16` version 0.1.0-beta.1. To measure a
model on your machine, use `scripts/validate.jl`.

## Development

Run the tests:

```sh
julia --project -e 'using Pkg; Pkg.test()'
```

The tests skip the parts that the machine cannot run, for example the GPU
tests. Set `NEURALBLOCH_TEST_ALL=1` to make each skip a failure.

### Replace the golden data

The tests use the model bundle in `test/golden_data`. To replace it, do these
steps:

1. Set a new `model_version` in `python/neuralbloch/config/export.yaml`.
2. Commit all changes, because the card records the commit. Then generate a
   bundle (refer to [Installation](#installation)).
3. Replace the contents of `test/golden_data` with the contents of
   `outputs/bundle`.
4. Update the values that change with the model:

   | File | Values |
   |---|---|
   | `test/test_model.jl` | Version, ONNX hashes, domain, `upstream` (the commit) and `checkpoint_epoch` |
   | `test/test_predict.jl` | Domain |
   | `test/golden.toml` | Write it again with `julia --project=scripts scripts/golden.jl`. This needs a GPU and TensorRT. |

5. Run the tests with `NEURALBLOCH_TEST_ALL=1`.

### Versions and families

A family is a contract for callers. A new version of a family must obey these
rules:

- The readouts, rank, sequence, RF tables and domain constraint do not change.
- The training domain is the same or larger.
- The [semantic version](https://semver.org) is higher, for example
  0.1.0-beta.1, then 0.1.0-beta.2, then 0.1.0.

The parts of the version have these meanings:

- PATCH: the same weights, with a new export.
- MINOR: new weights or a larger domain.
- MAJOR: 0 until the family is stable.

A model with different readouts, rank or sequence is a new family.
