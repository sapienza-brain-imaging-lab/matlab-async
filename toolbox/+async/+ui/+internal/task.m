classdef task < handle
	properties (Access = public, AbortSet, SetObservable, Dependent)
		Task		async.core.task {mustBeScalarOrEmpty}
	end

	properties (Access = private, Transient, NonCopyable)
		prTask		async.core.task = async.task.empty
		listeners	event.listener
	end

	methods
		function task = get.Task (this)
			task = this.prTask;
		end

		function set.Task (this, task)
			if ~isempty(task) && ~isvalid(task)
				task = async.task.empty;
			end
			if isempty(task) && ~isempty(this.prTask)
				this.listeners(:) = [];
				onTaskCleared(this, task);
			end
			this.prTask = task;
			if ~isempty(this.prTask)
				this.listeners = onTaskSet(this, task);
				this.listeners = [this.listeners(:);
					listener(task, 'ObjectBeingDestroyed', @this.onTaskDeleted)];
			end
		end
	end

	methods (Access = protected, Abstract)
		onTaskCleared (this, task)
		listener = onTaskSet (this, task)
	end

	methods (Access = private)
		function onTaskDeleted (this, ~, ~)
			this.Task = async.task.empty;
		end
	end
end
