classdef state < matlab.ui.componentcontainer.ComponentContainer & async.ui.internal.queue
	properties (Access = private, Transient, NonCopyable)
		stateText		matlab.ui.control.Label
		stateImage		async.ui.internal.state
		cancel			matlab.ui.control.Button
	end

	properties (Access = private, Transient, NonCopyable)
		grid		
	end

	methods (Access = protected)
		function setup (this)
			this.grid = uigridlayout(this, ...
				Padding=0, ColumnWidth={85,20,'1x',65}, RowHeight={'1x'});
			this.stateText = uilabel(this.grid, Text="");
			this.stateImage = async.ui.internal.state(this.grid);
			this.cancel = uibutton(this.grid, Text="Cancel", Enable=false);
			this.cancel.Layout.Column = 4;
			async.ui.internal.syncBackgroundColor([this, this.grid, this.stateText, this.stateImage]);
		end

		function update (this)
			this.grid.Visible = ~isempty(this.Queue);
		end

		function onQueueCleared (this, ~)
			this.stateText.Visible = false;
			this.stateImage.Visible = false;
			this.cancel.Visible = false;
		end

		function listeners = onQueueSet (this, queue)
			this.stateText.Visible = true;
			this.stateImage.Visible = true;
			this.cancel.Visible = true;
			this.cancel.ButtonPushedFcn = @(~,~)this.Queue.cancelAll;
			listeners = listener(queue, 'State', 'PostSet', @this.queueStateChanged);
			queueStateChanged(this);
		end
	end

	methods (Access = private)
		function queueStateChanged (this, ~, ~)
			s = this.Queue.State;
			this.stateText.Text = sprintf('State: %s', string(s));
			this.stateImage.State = s;
			this.cancel.Enable = s == async.state.Running;
		end
	end
end