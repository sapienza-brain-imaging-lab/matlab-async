classdef queue < matlab.ui.componentcontainer.ComponentContainer & async.ui.internal.queue
	properties (Access = private, Transient, NonCopyable)
		state			async.ui.queue.state
		tasks			async.ui.queue.tasks
		task			async.ui.task
	end

	properties (Access = private, Transient, NonCopyable)
		grid		
	end

	methods (Access = protected)
		function setup (this)
			this.grid = uigridlayout(this, ...
				Padding=0, ColumnWidth={350,'1x'}, RowHeight={'1x'});
			subgrid = uigridlayout(this.grid, ...
				Padding=0, ColumnWidth={'1x'}, RowHeight={24, '1x'});
			this.state = async.ui.queue.state(subgrid);
			this.tasks = async.ui.queue.tasks(subgrid);
			this.task = async.ui.task(this.grid);
			async.ui.internal.syncBackgroundColor([this, this.grid, subgrid]);
			addlistener(this.tasks, 'TaskSelected', @this.selectTask);
		end

		function update (~)
		end

		function onQueueCleared (this, ~)
			this.state.Queue = async.queue.empty;
			this.tasks.Queue = async.queue.empty;
			this.task.Task = async.task.empty;
			this.grid.Visible = false;
		end

		function listeners = onQueueSet (this, queue)
			this.state.Queue = queue;
			this.tasks.Queue = queue;
			this.task.Task = async.task.empty;
			this.grid.Visible = true;
			listeners = event.listener.empty;
		end
	end

	methods (Access = private)
		function selectTask (this, ~, evt)
			this.task.Task = evt.Task;
		end
	end
end
