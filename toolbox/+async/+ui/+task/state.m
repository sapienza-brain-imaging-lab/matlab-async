classdef state < matlab.ui.componentcontainer.ComponentContainer & async.ui.internal.task
	properties (Access = private, Transient, NonCopyable)
		name			matlab.ui.control.Label
		stateText		matlab.ui.control.Label
		stateImage		async.ui.internal.state
		cancel			matlab.ui.control.Button
	end

	methods (Access = protected)
		function setup (this)
			grid = uigridlayout(this, ...
				Padding=0, ColumnWidth={'1x',85,20,65}, RowHeight={'1x'});
			this.name = uilabel(grid, Text="");
			this.stateText = uilabel(grid, Text="");
			this.stateImage = async.ui.internal.state(grid);
			this.cancel = uibutton(grid, Text="Cancel", Enable=false);
			ui.util.syncBackgroundColor([this, grid, ...
				this.name, this.stateText, this.stateImage]);
		end

		function update (~)
		end

		function onTaskCleared (this, ~)
			this.name.Visible = false;
			this.stateText.Visible = false;
			this.stateImage.Visible = false;
			this.cancel.Visible = false;
		end

		function listeners = onTaskSet (this, task)
			this.name.Text = "Task: " + task.Name;
			this.name.Visible = true;
			this.stateText.Visible = true;
			this.stateImage.Visible = true;
			this.cancel.Visible = true;
			this.cancel.ButtonPushedFcn = @(~,~)this.Task.cancel;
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