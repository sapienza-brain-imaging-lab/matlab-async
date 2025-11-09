classdef log < log.ui.component & async.ui.internal.task
	methods (Access = protected)
		function setup (this)
			setup@log.ui.component(this);
			this.AllowClear = false;
		end

		function onTaskCleared (this, ~)
			clear(this);
		end

		function listeners = onTaskSet (this, task)
			clear(this);
			add(this, task.Log);
			listeners = listener(task, 'MessageReceived', @this.addMessage);
		end
	end

	methods (Access = private)
		function addMessage (this, ~, evt)
			add(this, evt.Message);
		end
	end
end
