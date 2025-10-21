#!/bin/bash

# run_benchmarks.sh
# Script to run all benchmarks in the libSRTP project
#
# This script runs various performance and timing tests available in libSRTP:
# - SRTP throughput tests
# - SRTP rejection timing tests
# - Codec timing tests
# - Cipher throughput tests
# - Cache thrash/array timing tests

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

# Function to check if executable exists
check_executable() {
    local exe=$1
    if [ -f "$exe" ]; then
        return 0
    else
        return 1
    fi
}

# Function to run a benchmark
run_benchmark() {
    local name=$1
    local exe=$2
    shift 2
    local args="$@"

    print_header "$name"

    if ! check_executable "$exe"; then
        print_error "Executable not found: $exe"
        print_warning "Please build the project first"
        echo ""
        return 1
    fi

    echo "Running: $exe $args"
    echo ""

    if $exe $args; then
        echo ""
        print_success "Completed: $name"
        echo ""
        return 0
    else
        echo ""
        print_error "Failed: $name"
        echo ""
        return 1
    fi
}

# Main script
echo ""
print_header "libSRTP Benchmark Suite"
echo ""
echo "This script will run all available benchmarks in the libSRTP project."
echo ""

# Check if any executables exist
if ! check_executable "test/srtp_driver" && \
   ! check_executable "test/srtp_driver.exe" && \
   ! check_executable "crypto/test/cipher_driver" && \
   ! check_executable "crypto/test/cipher_driver.exe"; then
    print_error "No test executables found!"
    echo ""
    echo "Please build the project first using one of:"
    echo "  - Autotools: ./configure && make"
    echo "  - CMake:     cmake -B build && cmake --build build"
    echo "  - Meson:     meson setup build && meson compile -C build"
    echo ""
    exit 1
fi

# Determine executable extension (for Windows compatibility)
EXE=""
if [ -f "test/srtp_driver.exe" ]; then
    EXE=".exe"
fi

# Track results
total_tests=0
passed_tests=0
failed_tests=0

# Run SRTP driver benchmarks
if check_executable "test/srtp_driver$EXE"; then

    # SRTP Throughput Test
    total_tests=$((total_tests + 1))
    if run_benchmark "SRTP Throughput Test" "test/srtp_driver$EXE" -t; then
        passed_tests=$((passed_tests + 1))
    else
        failed_tests=$((failed_tests + 1))
    fi

    # SRTP Rejection Timing Test
    total_tests=$((total_tests + 1))
    if run_benchmark "SRTP Rejection Timing Test" "test/srtp_driver$EXE" -r; then
        passed_tests=$((passed_tests + 1))
    else
        failed_tests=$((failed_tests + 1))
    fi

    # SRTP Codec Timing Test
    total_tests=$((total_tests + 1))
    if run_benchmark "SRTP Codec Timing Test" "test/srtp_driver$EXE" -c; then
        passed_tests=$((passed_tests + 1))
    else
        failed_tests=$((failed_tests + 1))
    fi
else
    print_warning "SRTP driver not found, skipping SRTP benchmarks"
    echo ""
fi

# Run cipher driver benchmarks
if check_executable "crypto/test/cipher_driver$EXE"; then

    # Cipher Throughput Test
    total_tests=$((total_tests + 1))
    if run_benchmark "Cipher Throughput Test" "crypto/test/cipher_driver$EXE" -t; then
        passed_tests=$((passed_tests + 1))
    else
        failed_tests=$((failed_tests + 1))
    fi

    # Cipher Array Timing (Cache Thrash) Test
    total_tests=$((total_tests + 1))
    if run_benchmark "Cipher Array Timing (Cache Thrash) Test" "crypto/test/cipher_driver$EXE" -a; then
        passed_tests=$((passed_tests + 1))
    else
        failed_tests=$((failed_tests + 1))
    fi
else
    print_warning "Cipher driver not found, skipping cipher benchmarks"
    echo ""
fi

# Summary
print_header "Benchmark Summary"
echo ""
echo "Total benchmarks run:  $total_tests"
echo -e "${GREEN}Passed: $passed_tests${NC}"
if [ $failed_tests -gt 0 ]; then
    echo -e "${RED}Failed: $failed_tests${NC}"
fi
echo ""

if [ $failed_tests -eq 0 ] && [ $total_tests -gt 0 ]; then
    print_success "All benchmarks completed successfully!"
    exit 0
elif [ $total_tests -eq 0 ]; then
    print_error "No benchmarks were run!"
    exit 1
else
    print_warning "Some benchmarks failed or were skipped"
    exit 1
fi
