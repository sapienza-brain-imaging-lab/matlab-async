# Async Toolbox

Run MATLAB functions in the background, follow their progress and combine them, with the same code whether they run in separate processes, in threads or one at a time.

## Features

- **Queues of tasks**: schedule functions, wait for them or cancel them
- **Dependencies**: start a task only when others have finished
- **Promises**: call a function when a task finishes or fails
- **Messages**: exchange data with a task while it runs
- **Logs**: collect the messages that each task writes with the Simple Log Toolbox
- **Nodes**: tasks with named inputs and outputs, that can be linked to each other
- **User interface**: a window with the state and the log of each task
- **Monitor**: write the events of a queue to a file, for other programs

## Installation

1. Download the latest `.mltbx` file from the [Releases](https://github.com/sapienza-brain-imaging-lab/matlab-async/releases) page
2. Open the `.mltbx` file in MATLAB to install

This toolbox needs the [Simple Log Toolbox](https://github.com/sapienza-brain-imaging-lab/matlab-simple-log), version 0.2.0 or later. MATLAB R2026b or later installs it automatically. With previous versions of MATLAB, download it from its [Releases](https://github.com/sapienza-brain-imaging-lab/matlab-simple-log/releases) page and install it in the same way.

## Quick Start

A task runs a function that returns a result, and accepts a channel as its last argument, after your own arguments:

```matlab
function total = addValues (values, channel)
	log.info('Adding %d values', numel(values));
	total = sum(values);
end
```

Create a queue, schedule the task and wait for it:

```matlab
queue = async.queue(NumProcesses=2);
task = async.task(@addValues, 1:10);
schedule(task, queue);
wait(queue);

task.State      % Finished
task.Results    % 55
```

If the function fails, the state of the task is `Failed` and `task.Error` tells why.

## Usage

### Where tasks run

Each task runs in the first of these that is allowed and available:

1. **Threads** of the background pool, if both the queue and the task allow them. Tasks do not by default: use `async.task(..., AllowThreads=true)`
2. **Processes** of a parallel pool, with the Parallel Computing Toolbox
3. **MATLAB itself**, one task at a time, when it is idle

To debug your functions, set `queue.Debug = true`: tasks run immediately in MATLAB, that stops where an error occurs.

### Dependencies

```matlab
first = async.task(@prepare);
second = async.task(@analyze);
chain(second, first);             % second starts when first has finished
schedule([first, second], queue);
```

### Promises

```matlab
twice = task.then(@(total) 2 * total);
reason = task.catcherr(@(err) err.message);
```

Both return a promise, whose `Results` are what the function returns, and to which other functions can be chained. `async.promise.all` waits for several tasks.

### Exchanging data with a task

The function can send data through its channel, and receive the data sent to the task:

```matlab
function last = countDown (n, channel)
	for last = n:-1:1
		send(channel, last);
		[~, stop] = poll(channel, 1);    % wait for data, for up to one second
		if stop, return; end
	end
end
```

```matlab
task = async.task(@countDown, 10);
addlistener(task, 'DataReceived', @(~, event) disp(event.Data));
schedule(task, queue);
send(task, "stop");                      % when you want to stop it
```

### Nodes

A node is a task with named inputs and outputs. It starts when all its inputs have a value, assigned with `setInput` or taken from the output of another node.

The function of a node returns nothing, and must accept three arguments:

- `inputs`: a structure with the value of each input
- `outputs`: where to assign the value of each output
- `channel`: the channel to [exchange data](#exchanging-data-with-a-task) with the node while it runs, the same that tasks receive. Write `~` if you do not need it

```matlab
function loadNumbers (inputs, outputs, channel)
	send(channel, "Loading " + inputs.count + " numbers");
	outputs.numbers = 1:inputs.count;
end

function average (inputs, outputs, ~)
	outputs.mean = mean(inputs.numbers);
end
```

```matlab
source = async.node("Load", @loadNumbers, ...
	Inputs=async.node.input("count"), Outputs=async.node.output("numbers"));
result = async.node("Average", @average, ...
	Inputs=async.node.input("numbers"), Outputs=async.node.output("mean"));
addlistener(source, 'DataReceived', @(~, event) disp(event.Data));
setInput(source, "count", 10);
link(result, "numbers", source, "numbers");
schedule([source, result], queue);
wait(queue);

getOutput(result, "mean").Value    % 5.5000
```

### Logs and user interface

```matlab
ui(queue);                     % Open a window that follows the queue
log(task);                     % Print the messages of a task
savelog(queue, "queue.log");   % Save the messages of all tasks as text
save(task, "task.tlog");       % Save the task, with its log
opentlog("task.tlog");         % Open it again
```

### Following a queue from another program

```matlab
async.monitor(queue, "events.jsonl");
```

Each event is a line of JSON: a new state of the queue or of a task, or a message.

## Requirements

- MATLAB R2024b or later
- [Simple Log Toolbox](https://github.com/sapienza-brain-imaging-lab/matlab-simple-log) 0.2.0 or later
- Parallel Computing Toolbox (optional), to run tasks in separate processes

## License

This project is licensed under the BSD 3-Clause License - see the [LICENSE](toolbox/LICENSE) file for details.
