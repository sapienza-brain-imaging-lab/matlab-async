% MONITOR Lets other programs follow a queue through a file
%
%   async.monitor(queue, file) appends each event of the queue to the file, as a
%   line of JSON whose "type" is:
%   - "queue": new state of the queue
%   - "task": new state of a task, with its number and name
%   - "log": message of a task, with its level
%
%   The monitor lasts as long as the queue.
%
%   See also: ASYNC.QUEUE

classdef (Sealed) monitor < handle
	properties (Access = private, Transient)
		queue			async.queue
		file			double
		tasks			async.core.task
	end

	methods
		function this = monitor (queue, fileName)
			arguments
				queue(1,1)		async.queue
				fileName(1,1)	string {mustBeNonzeroLengthText}
			end

			[this.file, message] = fopen(fileName, 'a', 'n', 'UTF-8');
			assert(this.file > 0, "Cannot write %s: %s", fileName, message);
			this.queue = queue;

			addlistener(queue, 'State', 'PostSet', @(~,~)write(this, "queue", struct(state=string(this.queue.State))));
			addlistener(queue, 'TaskQueued', @(~,evt)tasksQueued(this, evt.Task));
			addlistener(queue, 'TaskStateChanged', @(~,evt)taskStateChanged(this, evt.Task));
			addlistener(queue.Logger, 'MessageReceived', @(~,evt)messageReceived(this, evt.Message));
			addlistener(queue, 'ObjectBeingDestroyed', @(~,~)delete(this));
		end

		function delete (this)
			if this.file > 0
				fclose(this.file);
			end
		end
	end

	methods (Access = private)
		function tasksQueued (this, tasks)
			this.tasks = [this.tasks, tasks];
			for i=1:length(tasks)
				taskStateChanged(this, tasks(i));
			end
		end

		function taskStateChanged (this, task)
			write(this, "task", struct( ...
				id = find(this.tasks == task), ...
				name = task.Name, ...
				state = string(task.State)));
		end

		function messageReceived (this, message)
			write(this, "log", struct( ...
				source = message.Source, ...
				level = string(message.Level), ...
				message = message.Message));
		end

		function write (this, type, data)
			time = string(datetime('now', TimeZone='UTC'), "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'");
			data.type = type;
			data.time = time;
			fprintf(this.file, '%s\n', jsonencode(data));
		end
	end
end
