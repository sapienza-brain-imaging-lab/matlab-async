classdef tasks < async.ui.internal.tasklist & async.ui.internal.queue
	methods (Access = protected)
		function onQueueCleared (this, ~)
			this.tasks = async.task.empty;
		end

		function listeners = onQueueSet (this, queue)
			this.tasks = queue.Tasks;
			listeners = listener(queue, 'TaskQueued', @this.taskQueued);
		end
	end

	methods (Access = private)
		function taskQueued (this, ~, evt)
			addTask(this, evt.Task);
		end
	end
end