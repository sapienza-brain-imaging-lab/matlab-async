%% TASK Asynchronous Task Class
% Represents an asynchronous operation with state tracking and result handling.
%
% Key Features:
% - Task state management
% - Result handling
% - Error handling
% - Cancellation support
% - Timeout support
%
% Properties:
%   State     - Current task state (Queued/Running/Completed/Failed/Cancelled)
%   Result    - Task execution result
%   Error     - Error information if task failed
%   Queue     - Associated task queue
%   StartTime - Task start timestamp
%   EndTime   - Task completion timestamp
%
% Methods:
%   task      - Constructor
%   submit    - Submit task to queue
%   cancel    - Cancel task execution
%   wait      - Wait for task completion
%   timeout   - Wait with timeout
%
% Example:
%   % Create and submit task
%   t = async.task(@myFunction, arg1, arg2);
%   submit(t, queue);
%
%   % Wait with timeout
%   if timeout(t, seconds(30))
%       results = t.Result;
%   end

classdef (Sealed) task < async.core.task
	properties (GetAccess = public, SetAccess = immutable)
		Function    function_handle  % Function to execute
		Arguments	cell
	end

	properties (GetAccess = public, SetAccess = private)
		Dependents(:,1)	async.core.task
		DependsOn(:,1)	async.core.task
	end

	methods
		function this = task (fcn, args, options)
			arguments
				fcn(1,1)	function_handle
			end

			arguments (Repeating)
				args
			end

			arguments
				options.AllowProcesses(1,1)	logical = true
				options.AllowThreads(1,1)		logical = false
			end

			options = namedargs2cell(options);
			this = this@async.core.task(options{:});
			this.Function = fcn;
			this.Arguments = args;
			this.taskFunction = fcn;
			this.taskArguments = args;
			enable(this);
		end
	end

	methods (Access = public, Sealed)
		function f = dependsOn (this, other)
			arguments
				this(1,:)	async.task
				other(:,1)	async.task
			end

			f = false(length(other), length(this));
			for i=1:length(this)
				for j=1:length(other)
					f(j,i) = taskDependsOn(this(i), other(j));
				end
			end
		end

		function chain (this, other)
			arguments
				this(1,:)	async.task
				other(1,:)	async.task
			end

			this = this([this.State] == async.state.Idle);
			for i=1:length(this)
				for j=1:length(other)
					if ~taskDependsOn(this(i), other(j)) && ~taskDependsOn(other(j), this(i))
						this(i).DependsOn(end+1) = other(j);
						other(j).Dependents(end+1) = this(i);
						disable(this(i));
					end
				end
			end
		end
	end

	methods (Access = private)
		function f = taskDependsOn (this, other)
			p = this.DependsOn;
			while ~isempty(p)
				if any(ismember(p, other))
					f = true;
					return;
				end
				p = cat(1, p.DependsOn);
			end
			f = false;
		end
	end

	methods (Access = protected)
		function promiseResolved (this)
			promiseResolved@async.core.task(this);
			dependents = this.Dependents([this.Dependents.State] == async.state.Waiting);
			for i=1:length(dependents)
				if all([dependents(i).DependsOn.State] == async.state.Finished)
					enable(dependents(i));
				end
			end
		end
	end
end
