classdef state < matlab.ui.componentcontainer.ComponentContainer & async.ui.internal.queue
	properties (Access = private, Transient, NonCopyable)
		stateText		matlab.ui.control.Label
		stateImage		async.ui.internal.state
		cancel			matlab.ui.control.Button
	end

	methods (Access = protected)
		function setup (this)
			grid = uigridlayout(this, ...
				Padding=0, ColumnWidth={85,20,'1x',65}, RowHeight={'1x'});
			this.stateText = uilabel(grid, Text="");
			this.stateImage = async.ui.internal.state(grid);
			this.cancel = uibutton(grid, Text="Cancel", Enable=false);
			this.cancel.Layout.Column = 4;
			ui.util.syncBackgroundColor([this, grid, this.stateText, this.stateImage]);
		end

		function update (~)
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
			if isa(this.Queue, 'async.queue')
				listeners = event.listener(queue, 'QueueStateChanged', @this.queueStateChanged);
			else
				listeners = event.listener.empty;
			end
			queueStateChanged(this);
		end
	end

	methods (Access = private)
		function queueStateChanged (this, ~, ~)
			if isa(this.Queue, 'async.queue')
				s = this.Queue.State;
			else
				s = async.state.Running;
			end
			this.stateText.Text = sprintf('State: %s', string(s));
			this.stateImage.State = s;
			this.cancel.Enable = s == async.state.Running;
		end
	end
end