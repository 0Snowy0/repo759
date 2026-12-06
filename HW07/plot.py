import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt


def load(path, ncols):
  """Read whitespace-separated rows with ncols numbers, skipping broken lines."""
  rows = []
  with open(path) as f:
    for line in f:
      parts = line.split()
      if len(parts) != ncols:
        print(f"{path}: skipping line {line.strip()!r}")
        continue
      rows.append([float(p) for p in parts])
  return rows


def plot_task1(block_dims, outfile):
  plt.figure(figsize=(7, 5))
  styles = {32: "-", 16: "--"}
  for bd in block_dims:
    rows = load(f"task1_{bd}.dat", 4)
    ns = [r[0] for r in rows]
    for col, name, marker in ((1, "int", "o"), (2, "float", "s"), (3, "double", "^")):
      plt.plot(ns, [r[col] for r in rows], styles.get(bd, "-"), marker=marker,
               label=f"{name}, block_dim = {bd}")
  plt.xscale("log", base=2)
  plt.yscale("log")
  plt.xlabel("n")
  plt.ylabel("Time (ms)")
  plt.title("Tiled matmul time vs n")
  plt.grid(True, which="both", alpha=0.3)
  plt.legend()
  plt.tight_layout()
  plt.savefig(outfile)
  plt.close()
  print(f"Wrote {outfile}")


def plot_task2(threads_list, outfile):
  plt.figure(figsize=(7, 5))
  for threads in threads_list:
    rows = load(f"task2_{threads}.dat", 2)
    plt.plot([r[0] for r in rows], [r[1] for r in rows], marker="o",
             label=f"threads_per_block = {threads}")
  plt.xscale("log", base=2)
  plt.yscale("log")
  plt.xlabel("N")
  plt.ylabel("Time (ms)")
  plt.title("Reduction (first add during load) time vs N")
  plt.grid(True, which="both", alpha=0.3)
  plt.legend()
  plt.tight_layout()
  plt.savefig(outfile)
  plt.close()
  print(f"Wrote {outfile}")


plot_task1([32, 16], "task1.pdf")
plot_task2([1024, 256], "task2.pdf")
