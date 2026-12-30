classdef state < matlab.ui.componentcontainer.ComponentContainer & async.ui.internal.task
	properties (Access = private, Transient, NonCopyable)
		grid			matlab.ui.container.GridLayout
		name			matlab.ui.control.Label
		stateText		matlab.ui.control.Label
		stateImage		async.ui.internal.state
		cancel			matlab.ui.control.Button
	end

	methods (Access = protected)
		function setup (this)
			this.grid = uigridlayout(this, ...
				Padding=0, ColumnWidth={'1x',85,20,65}, RowHeight={'1x'});
			this.name = uilabel(this.grid, Text="");
			this.stateText = uilabel(this.grid, Text="");
			this.stateImage = async.ui.internal.state(this.grid);
			this.cancel = uibutton(this.grid, Text="Cancel", Enable=false);
			async.ui.internal.syncBackgroundColor([this, this.grid, ...
				this.name, this.stateText, this.stateImage]);
		end

		function update (~)
		end

		function onTaskCleared (this, ~)
			this.grid.Visible = false;
		end

		function listeners = onTaskSet (this, task)
			this.name.Text = "Task: " + task.Name;
			this.cancel.ButtonPushedFcn = @(~,~)this.Task.cancel;
			this.grid.Visible = true;
			listeners = listener(task, 'State', 'PostSet', @this.taskStateChanged);
			taskStateChanged(this);
		end
	end

	methods (Access = private)
		function taskStateChanged (this, ~, ~)
			s = this.Task.State;
			this.stateText.Text = sprintf('State: %s', string(s));
			this.stateImage.State = s;
			this.stateText.Visible = true;
			this.stateImage.Visible = true;
			this.cancel.Enable = s == async.state.Running;
		end
	end
end