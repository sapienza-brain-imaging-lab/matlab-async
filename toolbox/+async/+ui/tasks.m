classdef tasks < matlab.ui.componentcontainer.ComponentContainer
	properties (Access = public, Dependent)
		Tasks(:,1)		async.core.task
	end

	properties (Access = private, Transient, NonCopyable)
		taskList		async.ui.task.list
		taskPanel		async.ui.task
		listeners		event.listener
	end

	methods
		function tasks = get.Tasks (this)
			tasks = this.taskList.Tasks;
		end

		function set.Tasks (this, tasks)
			this.taskList.Tasks = tasks;
		end

		function addTasks (this, task)
			arguments
				this(1,1)	async.ui.tasks
				task(:,1)	async.core.task
			end

			addTasks(this.taskList, task);
		end

		function removeTasks (this, task)
			arguments
				this(1,1)	async.ui.tasks
				task(:,1)	async.core.task
			end

			removeTasks(this.taskList, task);
		end
	end

	methods (Access = protected)
		function setup (this)
			grid = uigridlayout(this, ...
				Padding=0, ColumnWidth={350, '1x'}, RowHeight={'1x'});
			this.taskList = async.ui.task.list(grid);
			this.taskPanel = async.ui.task(grid);
			async.ui.internal.syncBackgroundColor([this, grid]);
			addlistener(this.taskList, 'TaskSelected', @this.selectTask);
		end

		function update (~)
		end
	end

	methods (Access = private)
		function selectTask (this, ~, evt)
			this.taskPanel.Task = evt.Task;
		end
	end
end
