# Async Package

MATLAB® package for managing asynchronous and parallel operations.

## Overview

The async package provides a flexible framework for executing tasks asynchronously using different execution modes:
- Process pools (requires Parallel Toolbox)
- Thread pools (requires MATLAB R2020a+)
- Background pools (requires MATLAB R2021b+)
- Deferred execution (requires MATLAB R2021b+)
- Synchronous execution
For more information about modes of parallel execution in MATLAB®, please consult the official MATLAB® documentation.

The package allows to define and submit asynchronous tasks with a simple, concise, and mode-independent API, including chaining multiple tasks with a promise-like syntax. 

## Components

- `queue.m` - Task queue management
- `task.m` - Async task representation
- `worker.m` - Parallel execution worker
- `promise.m` - Async result handling
- `future.m` - Deferred operations
- `state.m` - Task state management
- `event.m` - Async events

## Usage

Basic example:
```matlab
% Create queue with thread execution
q = async.queue("thread");

% Submit async task
task = q.run(@myFunction, arg1, arg2);

% Get results if available
results = task.Result;
```

## Requirements

- MATLAB R2019b or later
- Parallel Computing Toolbox (optional)
- macOS, Windows or Linux