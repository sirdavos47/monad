
#!/bin/bash

# Error handling and safe execution settings
set -Eeuo pipefail

# Set CTest parallel level
export CTEST_PARALLEL_LEVEL="${CTEST_PARALLEL_LEVEL:-$(nproc)}"

# Run C++/C tests
ctest --output-on-failure --timeout 500 --test-dir build

# Filter for Python tests
PYTEST_ARGS=""
if [[ "${CC:-}" != "clang" || "${CMAKE_BUILD_TYPE:-}" != "RelWithDebInfo" ]]; then
  PYTEST_ARGS="-k 'not test_callgrind and not test_disas'"
fi

# Run tests with pytest-3
pytest-3 --pyargs monad ${PYTEST_ARGS}
# If pytest-3 exit code is 5 (no tests found), do not treat as error
exit_code=$?
if [[ $exit_code -ne 0 && $exit_code -ne 5 ]]; then
  exit $exit_code
fi
