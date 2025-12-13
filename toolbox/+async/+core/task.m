classdef task < async.core.future
	properties (Access = public)
		Name(1,1)       string
	end

	properties (GetAccess = public, SetAccess = private, Dependent)
		QueuedAt(1,1)	datetime
		StartedAt(1,1)	datetime
		FinishedAt(1,1)	datetime
		RunFor			duration
	end

	properties (GetAccess = public, SetAccess = immutable)
		AllowProcesses(1,1)	logical
		AllowThreads(1,1)	logical
	end

	properties (GetAccess = public, SetAccess = private, Transient)
		Queue			async.queue {mustBeScalarOrEmpty}
	end

	properties (GetAccess = public, SetAccess = protected)
		Log(:,1)		log.message
	end

	properties (Access = protected)
		taskFunction(1,1)	function_handle = @noop
		taskArguments(1,:)	cell = {}
	end

	properties (Access = private)
		canBeStarted(1,1)	logical = false
	end

	properties (Access = private, Transient)
		future
		receiveQueue		parallel.pool.DataQueue
		sendQueue			parallel.pool.PollableDataQueue
		dataListener		event.listener
	end

	events (ListenAccess = public, NotifyAccess = private)
		MessageReceived
		DataReceived
		TaskFinished
		TaskFailed
	end

	methods
		function this = task (options)
			arguments
				options.AllowProcesses(1,1)	logical = true
				options.AllowThreads(1,1)		logical = false
			end

			this.Name = "Task " + nextId();
			this.AllowProcesses = options.AllowProcesses;
			this.AllowThreads = options.AllowThreads;
		end

		function t = get.QueuedAt (this)
			if isempty(this.future) || isempty(this.future.CreateDateTime)
				t = NaT;
			else
				t = this.future.CreateDateTime;
			end
		end

		function t = get.StartedAt (this)
			if isempty(this.future) || isempty(this.future.StartDateTime)
				t = NaT;
			else
				t = this.future.StartDateTime;
			end
		end

		function t = get.FinishedAt (this)
			if isempty(this.future) || isempty(this.future.FinishDateTime)
				t = NaT;
			else
				t = this.future.FinishDateTime;
			end
		end

		function d = get.RunFor (this)
			d = this.FinishedAt - this.StartedAt;
		end
	end

	methods (Access = public, Sealed)
		function schedule (this, queue)
			arguments
				this(1,:)	async.core.task
				queue		async.queue {mustBeScalarOrEmpty} = async.queue.empty
			end

			this = this([this.State] == async.state.Idle);
			if ~isempty(this)
				if isempty(queue)
					queue = async.queue.Current;
				end
				[this.Queue] = deal(queue);
				queueTask(queue, this);
				for i=1:length(this)
					if this(i).canBeStarted
						startTask(this(i));
					else
						this(i).State = async.state.Waiting;
					end
				end
			end
		end

		function wait (this, timeout)
			F = [this.future];
			if ~isempty(F)
				if nargin > 1
					wait(F, timeout);
				else
					wait(F);
				end
			end
		end

		function send (this, data)
			arguments
				this(1,:)	async.core.task
				data
			end

			for i=1:length(this)
				if ~isempty(this(i).sendQueue)
					send(this(i).sendQueue, data);
				end
			end
		end

		function disp (this)
			if numel(this) < 2
				builtin('disp', this);
			else
				Name = [this.Name]'; %#ok<PROP>
				Type = [this.Type]';
				State = [this.State]';
				disp(table(Name, Type, State)); %#ok<PROP>
			end
		end

		function str = logs (this, arg)
			arguments
				this		async.core.task
				arg.Logger	log.logger {mustBeScalarOrEmpty} = log.logger.empty
			end

			if isempty(arg.Logger)
				if isempty(this)
					arg.Logger = log.logger;
				else
					j = find(~cellfun(@isempty, {this.Queue}), 1);
					if isempty(j)
						arg.Logger = log.logger;
					else
						arg.Logger = this(j).Queue.Logger;
					end
				end
			end
			str = string(arg.Logger, cat(1, this.Log));
		end

		function log (this, arg)
			arguments
				this		async.core.task
				arg.Logger	log.logger {mustBeScalarOrEmpty} = log.logger.empty
			end

			fprintf('%s\n', logs(this, Logger=arg.Logger));
		end

		function savelog (this, fileName, arg)
			arguments
				this			async.core.task
				fileName(1,1)	string
				arg.Logger		log.logger {mustBeScalarOrEmpty} = log.logger.empty
			end

			str = logs(this, Logger=arg.Logger);
			fid = fopen(fileName, 'wt');
			fprintf(fid, '%s\n', str);
			fclose(fid);
		end

		function save (T, fileName)
			arguments
				T(:,1)			async.core.task
				fileName(1,1)	string
			end

			[p,f] = fileparts(fileName);
			fileName = fullfile(p, f + ".tlog");
			save(fileName, 'T', '-mat');
		end

		function U = ui (this, arg)
			arguments
				this(:,1)		async.core.task
				arg.Parent		matlab.ui.container.Container {mustBeScalarOrEmpty} = matlab.ui.container.Container.empty
				arg.Title(1,1)	string = "Tasks"
			end

			if isempty(arg.Parent)
				fig = uifigure(Name=arg.Title);
				arg.Parent = uigridlayout(fig, ColumnWidth={'1x'},RowHeight={'1x'});
			end
			U = async.ui.tasks(arg.Parent, Tasks=this);
		end
	end

	methods (Access = protected, Sealed)
		function enable (this)
			for i=1:numel(this)
				if ~this(i).canBeStarted
					this(i).canBeStarted = true;
					if this(i).State == async.state.Waiting
						startTask(this(i));
					end
				end
			end
		end

		function disable (this)
			for i=1:numel(this)
				this(i).canBeStarted = false;
			end
		end
	end

	methods (Access = private)
		function startTask (this)
			pool = scheduleTask(this.Queue, this);
			this.receiveQueue = parallel.pool.DataQueue;
			this.dataListener = afterEach(this.receiveQueue, @this.onMessageReceived);
			this.State = async.state.Queued;
			this.future = parfeval(pool.poolHandle, @runTask, 2, this.taskFunction, this.Name, pool.Async, this.receiveQueue, this.taskArguments{:});
			afterEach(this.future, @this.taskCompleted, 0, 'PassFuture', true);
		end

		function onMessageReceived (this, data)
			if isempty(this.sendQueue)
				this.State = async.state.Running;
				this.sendQueue = data;
			elseif isa(data, 'log.message')
				logMessage(this, data);
			else
				notify(this, 'DataReceived', async.event('Data', data));
			end
		end

		function taskCompleted (this, ~)
			if isempty(this.future.Error)
				[results, err] = fetchOutputs(this.future);
			else
				results = [];
				err = this.future.Error;
			end
			if this.Queue.LogConsoleOutput && ~isempty(this.future.Diary)
				logMessage(this, log.message(...
					"Console output:\n%s", this.future.Diary, ...
					Source=this.Name, Level="Debug"));
			end

			if this.State == async.state.Cancelling
				cancelFuture(this);
			elseif isempty(err)
				resolveTask(this, results);
			elseif strcmp(err.identifier, 'parallel:fevalqueue:ExecutionCancelled')
				cancelFuture(this);
			else
				rejectFuture(this, err);
			end
		end

		function logMessage (this, data)
			this.Log(end+1) = data;
			log(this.Queue.Logger, data);
			notify(this, 'MessageReceived', async.event('Message', data));
		end
	end

	methods (Access = protected)
		function resolveTask (this, results)
			resolveFuture(this, results);
		end

		function cancelPromise (this)
			if isempty(this.future)
				cancelFuture(this);
			else
				this.State = async.state.Cancelling;
				cancel(this.future);
			end
		end

		function promiseResolved (this)
			notify(this, 'TaskFinished', async.event('Results', this.Results));
		end

		function promiseRejected (this)
			notify(this, 'TaskFailed', async.event('Error', this.Error));
		end
	end
end

function [results, error] = runTask (taskFcn, name, isAsync, receiveQueue, varargin)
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

function results = noop (varargin)
	results = [];
end

function id = nextId
	persistent pid
	if isempty(pid)
		pid = 0;
	end
	pid = pid + 1;
	id = pid;
end