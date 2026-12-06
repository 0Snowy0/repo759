#include "matmul.cuh"

// Tiled matrix multiplication C = AB (one thread per element of C).
//
// Each block computes one block_dim x block_dim tile of C. It walks along the
// shared dimension one tile at a time: every thread loads one element of A and
// one element of B into shared memory, the block syncs, and then every thread
// does block_dim multiply-adds out of shared memory instead of global memory.
// Each global value is therefore read block_dim times less often than in the
// naive kernel from HW06.
//
// n does not have to be a multiple of block_dim: elements that fall outside the
// matrix are loaded as 0, so they add nothing to the dot product, and threads
// outside C skip the final store (but still help load tiles and hit every
// __syncthreads()).
//
// A, B, and C are row-major n x n matrices in device memory.
// Uses dynamically allocated shared memory of 2 * block_dim^2 * sizeof(T).
template <typename T>
__global__ void matmul_kernel(const T *A, const T *B, T *C, unsigned int n) {
  // One raw buffer shared by all template types; aligned for the largest (double).
  extern __shared__ __align__(sizeof(double)) unsigned char smem[];
  const unsigned int bd = blockDim.x;
  T *As = reinterpret_cast<T *>(smem);  // tile of A: bd x bd
  T *Bs = As + bd * bd;                 // tile of B: bd x bd

  const unsigned int tx = threadIdx.x;
  const unsigned int ty = threadIdx.y;
  const unsigned int row = blockIdx.y * bd + ty;
  const unsigned int col = blockIdx.x * bd + tx;

  T sum = 0;
  const unsigned int num_tiles = (n + bd - 1) / bd;
  for (unsigned int t = 0; t < num_tiles; t++) {
    const unsigned int a_col = t * bd + tx;  // column of A this thread loads
    const unsigned int b_row = t * bd + ty;  // row of B this thread loads

    As[ty * bd + tx] = (row < n && a_col < n) ? A[(size_t)row * n + a_col] : T(0);
    Bs[ty * bd + tx] = (b_row < n && col < n) ? B[(size_t)b_row * n + col] : T(0);
    __syncthreads();  // tiles fully loaded before anyone reads them

    for (unsigned int k = 0; k < bd; k++) {
      sum += As[ty * bd + k] * Bs[k * bd + tx];
    }
    __syncthreads();  // everyone done reading before the next tile overwrites
  }

  if (row < n && col < n) {
    C[(size_t)row * n + col] = sum;
  }
}

// Makes one call to matmul_kernel with a 2D configuration of
// block_dim x block_dim threads per block, then syncs for timing.
template <typename T>
static void matmul_launch(const T *A, const T *B, T *C, unsigned int n,
                          unsigned int block_dim) {
  dim3 block(block_dim, block_dim);
  unsigned int grid_dim = (n + block_dim - 1) / block_dim;
  dim3 grid(grid_dim, grid_dim);
  size_t shmem = 2 * (size_t)block_dim * block_dim * sizeof(T);
  matmul_kernel<T><<<grid, block, shmem>>>(A, B, C, n);
  cudaDeviceSynchronize();
}

__host__ void matmul_1(const int *A, const int *B, int *C, unsigned int n,
                       unsigned int block_dim) {
  matmul_launch<int>(A, B, C, n, block_dim);
}

__host__ void matmul_2(const float *A, const float *B, float *C, unsigned int n,
                       unsigned int block_dim) {
  matmul_launch<float>(A, B, C, n, block_dim);
}

__host__ void matmul_3(const double *A, const double *B, double *C,
                       unsigned int n, unsigned int block_dim) {
  matmul_launch<double>(A, B, C, n, block_dim);
}
