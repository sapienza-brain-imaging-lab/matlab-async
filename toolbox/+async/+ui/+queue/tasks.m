classdef tasks < async.ui.internal.tasklist & async.ui.internal.queue
	% This component shows the list of tasks in a queue. It exposes a Queue
	% property and a SelectedTask property, and fires the TaskSelected event 
	% when a task is selected.

	methods (Access = protected)
		function onQueueCleared (this, ~)
			this.tasks = async.task.empty;
			setVisible(this, false);
		end

		function listeners = onQueueSet (this, queue)
			this.tasks = queue.Tasks;
			setVisible(this, true);
			listeners = [listener(queue, 'TaskQueued', @this.taskQueued);
				listener(queue, 'TaskRemoved', @this.taskRemoved)];
		end
	end

	methods (Access = private)
		function taskQueued (this, ~, evt)
			addTask(this, evt.Task);
		end

		function taskRemoved (this, ~, evt)
			removeTask(this, evt.Task);
		end
	end
end