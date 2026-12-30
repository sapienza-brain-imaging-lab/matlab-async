classdef (Abstract) tasklist < matlab.ui.componentcontainer.ComponentContainer
	% This component shows a list of tasks with their name and status and
	% fires the TaskSelected event when a task is selected.
	% The SelectedTask property allows to get/set the selected task.
	% The elements in the task list must be managed by subclasses by
	% accessing the tasks protected property and/or by calling the
	% addTask and removeTask protected methods.

	properties (Access = public, Dependent)
		SelectedTask	async.core.task {mustBeScalarOrEmpty}
	end

	properties (Access = protected, Dependent)
		tasks(:,1)		async.core.task = async.task.empty
	end

	properties (Access = private, Transient, NonCopyable)
		grid		
	end

	properties (Access = private, Transient, NonCopyable)
		taskTable		matlab.ui.control.Table
		taskList(:,1)	async.core.task = async.task.empty
		listeners(2,:)	event.listener
		selectedTask	async.core.task = async.task.empty
	end

	events (ListenAccess = public, NotifyAccess = private)
		TaskSelected
	end

	methods (Access = protected)
		function setup (this)
			this.grid = uigridlayout(this, ...
				Padding=0, ColumnWidth={'1x'}, RowHeight={'1x'});
			this.taskTable = uitable(this.grid, ...
				Data=table(string.empty, string.empty, VariableNames=["Task","State"]), ...
				ColumnWidth={'auto',85}, ...
				Multiselect="off", ...
				SelectionType="row", ...
				SelectionChangedFcn=@this.onTaskSelected);
			async.ui.internal.syncBackgroundColor([this, this.grid, this.taskTable]);
		end

		function update (~)
		end
	end

	methods (Access = protected, Sealed)
		function setVisible (this, flag)
			this.grid.Visible = flag;
		end
	end

	methods
		function tasks = get.tasks (this)
			tasks = this.taskList;
		end

		function set.tasks (this, tasks)
			selection = this.SelectedTask;
			internalRemoveTasks(this, this.taskList);
			internalAddTasks(this, tasks);
			this.SelectedTask = selection;
		end

		function task = get.SelectedTask (this)
			task = this.selectedTask;
		end

		function set.SelectedTask (this, task)
			if isempty(task)
				selectedRow = [];
			else
				selectedRow = find(task == this.taskList, 1);
			end
			if isempty(selectedRow)
				if ~isempty(this.selectedTask)
					this.selectedTask = async.task.empty;
					this.taskTable.Selection = [];
					notify(this, 'TaskSelected', async.event('Task', this.selectedTask));
				end
			else
				this.taskTable.Selection = selectedRow;
				if ~isequal(task, this.selectedTask)
					this.selectedTask = task;
					notify(this, 'TaskSelected', async.event('Task', this.selectedTask));
				end
			end
		end
	end

	methods (Access = protected, Sealed)
		function addTask (this, task)
			arguments
				this(1,1)	async.ui.internal.tasklist
				task(:,1)	async.core.task
			end

			if ~isempty(task)
				internalAddTasks(this, task);
				this.SelectedTask = task(end);
			end
		end

		function removeTask (this, task)
			arguments
				this(1,1)	async.ui.internal.tasklist
				task(:,1)	async.core.task
			end

			selection = this.SelectedTask;
			internalRemoveTasks(this, task);
			this.SelectedTask = selection;
		end
	end

	methods (Access = private)
		function internalAddTasks (this, task)
			n = length(this.taskList);
			this.taskTable.Data = [this.taskTable.Data;
				table(string([task.Name])', ...
				string([task.State])', ...
				VariableNames=["Task","State"])];
			this.taskList = [this.taskList; task];
			for i=1:length(task)
				this.listeners(:,end+1) = [ ...
					listener(task(i), 'State', 'PostSet', @this.onTaskState);
					listener(task(i), 'ObjectBeingDestroyed', @this.onTaskDelete);
					];
				addTaskState(this, n+i, task(i));
			end
		end

		function internalRemoveTasks (this, task)
			[ex, row] = ismember(task, this.taskList);
			row = row(ex);
			if isempty(row), return; end

			this.taskList(row) = [];
			this.listeners(:,row) = [];
			this.taskTable.Data(row,:) = [];
			removeStyle(this.taskTable);
			for i=1:length(this.taskList)
				addTaskState(this, i, this.taskList(i));
			end
		end

		function onTaskState(this, ~, evt)
			task = evt.AffectedObject;
			row = find(this.taskList == task, 1);
			this.taskTable.Data.State(row) = task.State;
			removeTaskState(this, row);
			addTaskState(this, row, task);
		end

		function onTaskDelete(this, task, ~)
			removeTask(this, task);
		end

		function onTaskSelected (this, ~, evt)
			if isempty(evt.Selection)
				this.SelectedTask = async.task.empty;
			else
				this.SelectedTask = this.taskList(evt.Selection);
			end
		end

		function addTaskState (this, row, task)
			addStyle(this.taskTable, uistyle(task.State), "cell", [row,2]);
		end

		function removeTaskState (this, taskRow)
			styleRow = cat(1, this.taskTable.StyleConfigurations.TargetIndex{:});
			styleRow = find(ismember(styleRow(:,1), taskRow));
			if ~isempty(styleRow)
				removeStyle(this.taskTable, styleRow);
			end
		end
	end
end
