classdef (Sealed) pool < async.core.queue
	properties (GetAccess = public, SetAccess = immutable)
		Mode(1,1)			string {mustBeMember(Mode, ["process", "thread", "deferred"])} = "deferred"
		Async(1,1)			logical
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
				arg.AllowThreads(1,1)	logical = false
				arg.AllowProcesses(1,1)	logical = true
				arg.NumProcesses(1,1)	double {mustBeInteger, mustBeNonnegative} = 0
				arg.NumThreads(1,1)		double {mustBeInteger, mustBeNonnegative} = 0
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
	end

	methods (Access = private)
		function this = pool (mode, pool, numWorkers)
			this.Mode = mode;
			this.Async = any(mode == ["process", "thread"]);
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

	methods (Access = protected)
		function addTask (this, task)
			startQueue(this);
			addTask@async.core.queue(this, task);
		end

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