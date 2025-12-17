classdef (Sealed) pool < async.core.queue
	properties (GetAccess = public, SetAccess = immutable)
		Mode(1,1)			string {mustBeMember(Mode, ["process", "thread", "deferred", "debug"])} = "deferred"
		Async(1,1)			logical
		Debug(1,1)			logical
	end

	properties (GetAccess = public, SetAccess = private, Dependent)
		NumWorkers(1,1)		double {mustBeInteger, mustBeNonnegative}
	end

	properties (GetAccess = ?async.core.task, SetAccess = private, Transient)
		poolHandle			= []
	end

	properties (GetAccess = private, SetAccess = immutable)
		desiredNumWorkers
	end

	properties (Access = public, Constant)
		ProcessSupport		= ~isempty(ver('parallel'))
		ThreadSupport		= ~verLessThan('matlab', '9.11') %#ok<VERLESSMATLAB>
		DeferredSupport		= ~verLessThan('matlab', '9.11') %#ok<VERLESSMATLAB>
	end

	methods (Access = public, Static)
		function pool = get (arg)
			arguments
				arg.Debug(1,1)			logical = false
				arg.AllowThreads(1,1)	logical = false
				arg.AllowProcesses(1,1)	logical = true
				arg.NumProcesses(1,1)	double {mustBeInteger, mustBeNonnegative} = 0
				arg.NumThreads(1,1)		double {mustBeInteger, mustBeNonnegative} = 0
			end

			if arg.Debug
				pool = async.pool.DebugPool;
				return
			end

			pool = async.pool.empty;
			if arg.AllowThreads
				try
					pool = async.pool.ThreadPool(NumThreads=arg.NumThreads);
				catch
				end
			end
			if isempty(pool) && arg.AllowProcesses
				try
					pool = async.pool.ProcessPool(NumProcesses=arg.NumProcesses);
				catch
				end
			end
			if isempty(pool)
				try
					pool = async.pool.DeferredPool;
				catch
				end
			end
			if isempty(pool)
				error("No async execution modality is currently available.");
			end
		end

		function pool = ProcessPool (arg)
			arguments
				arg.NumProcesses(1,1)		double {mustBeInteger, mustBeNonnegative} = 0
			end

			persistent currentProcessPool
			if isempty(currentProcessPool) || ~isvalid(currentProcessPool)
				if async.pool.ProcessSupport
					pool = createProcessPool(arg.NumProcesses);
					currentProcessPool = async.pool("process", pool, arg.NumProcesses);
				else
					error("Process-backed async execution requires MATLAB Parallel Toolbox.");
				end
			end
			pool = currentProcessPool;
		end

		function pool = ThreadPool (arg)
			arguments
				arg.NumThreads(1,1)		double {mustBeInteger, mustBeNonnegative} = 0
			end

			persistent currentThreadPool
			if isempty(currentThreadPool) || ~isvalid(currentThreadPool)
				if async.pool.ThreadSupport
					pool = createThreadPool(arg.NumThreads);
					currentThreadPool = async.pool("thread", pool, arg.NumThreads);
				else
					error("Thread-based async execution requires MATLAB R2021b or newer.");
				end
			end
			pool = currentThreadPool;
		end

		function pool = DeferredPool
			persistent currentDeferredPool
			if isempty(currentDeferredPool) || ~isvalid(currentDeferredPool)
				if async.pool.DeferredSupport
					currentDeferredPool = async.pool("deferred", parallel.Pool.empty, 1);
				else
					error("Deferred execution requires MATLAB R2021b or newer.");
				end
			end
			pool = currentDeferredPool;
		end

		function pool = DebugPool
			persistent currentDebugPool
			if isempty(currentDebugPool) || ~isvalid(currentDebugPool)
				currentDebugPool = async.pool("debug", parallel.Pool.empty, 1);
			end
			pool = currentDebugPool;
		end
	end

	methods (Access = private)
		function this = pool (mode, pool, numWorkers)
			this.Mode = mode;
			this.Async = any(mode == ["process", "thread"]);
			this.Debug = mode == "debug";
			this.poolHandle = pool;
			this.desiredNumWorkers = numWorkers;
		end
	end

	methods
		function n = get.NumWorkers (this)
			if isempty(this.poolHandle)
				n = 1;
			elseif isvalid(this.poolHandle)
				n = this.poolHandle.NumWorkers;
			else
				n = 0;
			end
		end
	end

	methods (Access = ?async.core.task)
		function future = queueTask (this, task)
			startQueue(this);
			addTask(this, task);

			receiveQueue = parallel.pool.DataQueue;
			afterEach(receiveQueue, @task.onMessageReceived);

			if this.Debug
				channel = async.channel(task.Name, false, receiveQueue);
				L = log.logger.Current;
				debugLogger = async.logger(task.Name);
				debugLogger.Level = "Debug";
				dbstop if error
				results = task.taskFunction(task.taskArguments{:}, channel);
				dbclear all
				log.logger.setCurrent(L);
				future = parfeval(this.poolHandle, @runEmptyTask, 2, results);
			else
				future = parfeval(this.poolHandle, @runAsyncTask, 2, task.taskFunction, task.Name, this.Async, receiveQueue, task.taskArguments{:});
			end

			afterEach(future, @task.taskCompleted, 0, 'PassFuture', true);
		end
	end

	methods (Access = protected)
		function taskStateChanged (this, task)
			if task.State >= async.state.Finished
				removeTask(this, task);
			else
				taskStateChanged@async.core.queue(this, task);
			end
		end
	end

	methods (Access = private)
		function startQueue (this)
			if this.NumWorkers == 0
				% Pool has been shut down, start a new one
				if this.Mode == "process"
					this.poolHandle = createProcessPool(this.desiredNumWorkers);
				else
					this.poolHandle = createThreadPool(this.desiredNumWorkers);
				end
			end
		end
	end
end

function pool = createProcessPool (numWorkers)
	cpool = gcp('nocreate');
	if isempty(cpool)
		if verLessThan('matlab', '9.13') %#ok<VERLESSMATLAB>
			pool = parpool('local');
		elseif numWorkers == 0
			pool = parpool('Processes');
		else
			pool = parpool('Processes', numWorkers);
		end
	elseif isa(cpool, 'parallel.ProcessPool')
		pool = cpool;
	else
		error("Process pools are not available at the moment because another kind of parallel pool is active.");
	end
end

function pool = createThreadPool (numWorkers)
	if numWorkers > 0
		maxNumCompThreads(numWorkers);
	end
	pool = backgroundPool;
end

function [results, error] = runEmptyTask (results)
	error = MException.empty;
end

function [results, error] = runAsyncTask (taskFcn, name, isAsync, receiveQueue, varargin)
	channel = async.channel(name, isAsync, receiveQueue);
	async.logger(name, receiveQueue);
	log.info('Task started');
	results = [];
	error = MException.empty;
	try
		results = taskFcn(varargin{:}, channel);
		log.info('Task finished');
	catch err
		error = err;
		log.error(errparse(err));
	end
end

function str = errparse (err)
	arguments
		err(1,1)	MException
	end

	str = strings(1, length(err.stack));
	str(1) = "Task failed";
	str(2) = err.message;
	for i=1:length(err.stack)-2
		str(i+2) = sprintf('In: %s at line %d', parseMatlabFileName(err.stack(i).file), err.stack(i).line);
	end
	str = join(str, newline);
end

function name = parseMatlabFileName (file)
	[p, f] = fileparts(string(file));
	p = split(p, filesep);
	j = find(startsWith(p, "+"), 1);
	if isempty(j)
		name = f;
	else
		name = join([extractAfter(p(j:end), 1); f], ".");
	end
end
