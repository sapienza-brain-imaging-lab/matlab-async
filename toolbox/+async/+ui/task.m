classdef task < matlab.ui.componentcontainer.ComponentContainer & async.ui.internal.task
	properties (Access = private, Transient, NonCopyable)
		grid			matlab.ui.container.GridLayout
		state			async.ui.task.state
		tabgroup		matlab.ui.container.TabGroup
		inputTab		matlab.ui.container.Tab
		outputTab		matlab.ui.container.Tab
		inputs			async.ui.task.params
		outputs			async.ui.task.params
		log				async.ui.task.log
	end

	methods (Access = protected)
		function setup (this)
			this.grid = uigridlayout(this, ...
				Padding=0, ColumnWidth={'1x'}, RowHeight={24,'1x'}, Visible=false);
			this.state = async.ui.task.state(this.grid);
			this.tabgroup = uitabgroup(this.grid);
			logTab = uitab(this.tabgroup, Title="Log");
			logTabGrid = uigridlayout(logTab, ColumnWidth={'1x'}, RowHeight={'1x'});
			this.log = async.ui.task.log(logTabGrid, ShowSource=false);
			async.ui.internal.syncBackgroundColor([this, this.grid, this.tabgroup, logTab, logTabGrid]);
		end

		function update (~)
		end

		function onTaskCleared (this, ~)
			this.state.Task = async.task.empty;
			this.log.Task = async.task.empty;
			this.grid.Visible = false;
		end

		function listeners = onTaskSet (this, task)
			this.state.Task = task;
			this.log.Task = task;
			this.grid.Visible = true;
			if isa(task, 'async.node')
				makeParamTabs(this);
				this.inputs.Task = task;
				this.outputs.Task = task;
			else
				removeParamTabs(this);
			end
			listeners = event.listener.empty;
		end
	end

	methods (Access = private)
		function makeParamTabs (this)
			if isempty(this.inputs)
				this.inputTab = uitab(this.tabgroup, Title="Inputs");
				inputTabGrid = uigridlayout(this.inputTab, ColumnWidth={'1x'}, RowHeight={'1x'});
				this.inputs = async.ui.task.params("input", inputTabGrid);
				this.outputTab = uitab(this.tabgroup, Title="Outputs");
				outputTabGrid = uigridlayout(this.outputTab, ColumnWidth={'1x'}, RowHeight={'1x'});
				this.outputs = async.ui.task.params("output", outputTabGrid);
				async.ui.internal.syncBackgroundColor([this.inputTab, inputTabGrid, this.outputTab, outputTabGrid]);
			end
		end

		function removeParamTabs (this)
			if ~isempty(this.inputs)
				delete(this.inputTab);
				delete(this.outputTab);
				this.inputs(:) = [];
				this.outputs(:) = [];
			end
		end
	end
end