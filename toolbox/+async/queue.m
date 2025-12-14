classdef (Sealed) queue < async.core.queue
	properties (GetAccess = public, SetAccess = private, Transient)
		State(1,1)					async.state = async.state.Idle
	end

	properties (Access = public)
		AllowProcesses(1,1)			logical = true
		AllowThreads(1,1)			logical = true
		RequestedNumProcesses(1,1)	double {mustBeInteger, mustBeNonnegative} = 0
		RequestedNumThreads(1,1)	double {mustBeInteger, mustBeNonnegative} = 0
		LogConsoleOutput(1,1)		logical = false
		Debug(1,1)					logical = false
	end

	properties (Access = public, Transient)
		Logger(1,1)					log.logger = log.logger.Current
	end

	events (ListenAccess = public, NotifyAccess = private)
		QueueStateChanged
	end

	methods (Access = public, Static)
		function this = Current
			this = defaultQueue();
		end

		function setCurrent (this)
			arguments
				this(1,1)	async.queue
			end

			defaultQueue(this);
		end
	end

	methods
		function this = queue (arg)
			arguments
				arg.NumProcesses(1,1)	double {mustBeInteger, mustBeNonnegative} = 0
				arg.NumThreads(1,1)		double {mustBeInteger, mustBeNonnegative} = 0
				arg.AllowProcesses(1,1)	logical = true
				arg.AllowThreads(1,1)	logical = true
			end

			this.Logger = log.logger;
			this.RequestedNumProcesses = arg.NumProcesses;
			this.RequestedNumThreads = arg.NumThreads;
			this.AllowProcesses = arg.AllowProcesses;
			this.AllowThreads = arg.AllowThreads;
		end

		function wait (this)
			arguments
				this(1,1)		async.queue
			end

			while true
				s = [this.Tasks.State];
				s = s > async.state.Waiting & s < async.state.Finished;
				if ~any(s), return; end
				wait(this.Tasks(s));
			end
		end

		function str = logs (this)
			arguments
				this(1,1)		async.queue
			end

			str = logs(this.Tasks, Logger=this.Logger);
		end

		function log (this)
			arguments
				this(1,1)		async.queue
			end

			log(this.Tasks, Logger=this.Logger);
		end

		function savelog (this, fileName)
			arguments
				this(1,1)		async.queue
				fileName(1,1)	string
			end

			savelog(this.Tasks, fileName, Logger=this.Logger);
		end
	end

	methods (Access = ?async.core.task)
		function queueTask (this, task)
			addTask(this, task);
		end

		function pool = getPool (this, task)
			assert(any(task == this.Tasks));
			pool = async.pool.get(...
				Debug=this.Debug, ...
				AllowProcesses=task.AllowProcesses && this.AllowProcesses, ...
				AllowThreads=task.AllowThreads && this.AllowThreads, ...
				NumProcesses=this.RequestedNumProcesses, ...
				NumThreads=this.RequestedNumThreads);
			addTask(pool, task);
		end
	end

	methods (Access = protected)
		function taskStateChanged (this, task)
			changed = checkStateChanged(this);
			taskStateChanged@async.core.queue(this, task);
			if changed
				notify(this, 'QueueStateChanged', async.event('Queue', this, 'State', this.State));
			end
		end
	end

	methods (Access = private)
		function changed = checkStateChanged (this)
			s = [this.Tasks.State];
			if isempty(s) || all(s == async.state.Idle)
				s = async.state.Idle;
			elseif any(s > async.state.Waiting & s < async.state.Finished)
				s = async.state.Running;
			elseif any(s == async.state.Failed)
				s = async.state.Failed;
			elseif any(s == async.state.Cancelled)
				s = async.state.Cancelled;
			else
				s = async.state.Finished;
			end
			changed = s ~= this.State;
			this.State = s;
		end
	end
end

function out = defaultQueue (in)
	persistent currentQueue
	if nargin
		currentQueue = in;
	elseif isempty(currentQueue)
		currentQueue = async.queue;
	end
	out = currentQueue;
end