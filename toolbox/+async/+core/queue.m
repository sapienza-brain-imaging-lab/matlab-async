classdef (Abstract) queue < handle
	properties (GetAccess = public, SetAccess = private, Transient)
		Tasks(1,:)			async.core.task
	end

	properties (Access = private, Transient)
		uiFig
	end

	events (ListenAccess = public, NotifyAccess = private)
		TaskQueued
		TaskRemoved
		TaskStateChanged
	end

	methods
		function cancelAll (this)
			arguments
				this(1,1)	async.core.queue
			end

			cancel(this.Tasks(isvalid(this.Tasks)));
		end

		function delete (this)
			delete(this.Tasks);
		end

		function fig = ui (this, arg)
			arguments
				this(1,1)		async.core.queue
				arg.Title(1,1)	string = "Tasks"
			end

			if ~isempty(this.uiFig) && isvalid(this.uiFig)
				fig = this.uiFig;
				return;
			end
			fig = uifigure(Name=arg.Title);
			this.uiFig = fig;
			grid = uigridlayout(fig, ColumnWidth={'1x'},RowHeight={'1x'});
			async.ui.queue(grid, Queue=this);
		end
	end

	methods (Access = protected)
		function addTask (this, task)
			this.Tasks = [this.Tasks, task];
			for i=1:length(task)
				notify(this, 'TaskQueued', async.event('Task', task(i)));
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
		end

		function deleteTask (this, task, ~)
			if isvalid(this)
				removeTask(this, task);
			end
		end
	end
end