classdef (Abstract) queue < handle
	properties (GetAccess = public, SetAccess = immutable, Transient)
		Name(1,1)			string = "Queue"
	end
	
	properties (GetAccess = public, SetAccess = protected, AbortSet, SetObservable, Transient)
		State(1,1)			async.state = async.state.Idle
	end

	properties (GetAccess = public, SetAccess = private, Transient)
		Tasks(1,:)			async.core.task
	end

	properties (Access = protected, Transient)
		fig					matlab.ui.Figure
	end

	events (ListenAccess = public, NotifyAccess = private)
		TaskQueued
		TaskRemoved
		TaskStateChanged
	end

	methods
		function this = queue (name)
			arguments
				name(1,1)	string = string(missing)
			end

			if strlength(name) > 0
				this.Name = name;
			end
		end

		function cancelAll (this)
			arguments
				this(1,1)	async.core.queue
			end

			cancel(this.Tasks(isvalid(this.Tasks)));
		end

		function delete (this)
			delete(this.Tasks);
		end

		function [varargout] = ui (this, arg)
			arguments
				this(1,1)		async.core.queue
				arg.Title(1,1)	string = this.Name
			end

			this.fig = async.ui.internal.makeFigure(this.fig, arg.Title, @(parent)async.ui.queue(parent, Queue=this));
			if nargout
				varargout{1} = this.fig;
			end
		end
	end

	methods (Access = protected)
		function addTask (this, task)
			this.Tasks = [this.Tasks, task];
			notify(this, 'TaskQueued', async.event('Task', task));
			for i=1:length(task)
				addlistener(task(i), 'State', 'PostSet', @this.onTaskState);
				addlistener(task(i), 'ObjectBeingDestroyed', @this.deleteTask);
			end
		end

		function taskStateChanged (this, task)
			notify(this, 'TaskStateChanged', async.event('Task', task, 'State', task.State));
		end

		function removeTask (this, task)
			this.Tasks(task == this.Tasks) = [];
			notify(this, 'TaskRemoved', async.event('Task', task));
		end
	end

	methods (Access = private)
		function onTaskState(this, ~, evt)
			taskStateChanged(this, evt.AffectedObject);
			checkStateChanged(this);
		end

		function deleteTask (this, task, ~)
			if isvalid(this)
				removeTask(this, task);
				checkStateChanged(this);
			end
		end

		function checkStateChanged (this)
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
			this.State = s;
		end
	end
end